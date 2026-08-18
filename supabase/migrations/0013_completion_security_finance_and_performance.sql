-- EduManage completion migration
--
-- Apply AFTER 0012.  It intentionally works with the deployed schema where
-- `sections` is the roster unit and result subject IDs are stored as text.

-- ── Login and roll-number security ─────────────────────────────────────────
-- This flag lives in the profile, not in Flutter memory, so an administrator
-- reset remains mandatory across logout, app restart and another device.
alter table profiles
  add column if not exists needs_password_change boolean not null default false;

-- A logged-in user may edit their public profile, but must never clear this
-- server-owned security flag directly. The deployed change-password Function
-- uses the service-role token and is permitted by this trigger.
create or replace function prevent_client_password_flag_change()
returns trigger language plpgsql as $$
begin
  if old.needs_password_change is distinct from new.needs_password_change
     and auth.role() <> 'service_role' then
    raise exception 'needs_password_change can only be changed by the server';
  end if;
  return new;
end $$;
drop trigger if exists profiles_protect_password_change_flag on profiles;
create trigger profiles_protect_password_change_flag
before update on profiles
for each row execute function prevent_client_password_flag_change();

create table if not exists student_roll_number_audit (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references students(id),
  school_id uuid not null references schools(id),
  class_id uuid,
  previous_roll_no integer not null,
  assigned_roll_no integer not null,
  reason text not null,
  created_at timestamptz not null default now()
);

-- A roll number is a school-wide student identifier, not just a screen label.
-- Existing duplicate rolls are reassigned deterministically and logged before
-- the school-wide uniqueness constraint is created.
with ranked as (
  select
    s.id,
    s.school_id,
    s.roll_no as previous_roll_no,
    row_number() over (
      partition by s.school_id, s.roll_no order by s.created_at, s.id
    ) as duplicate_rank,
    coalesce(max(s.roll_no) over (partition by s.school_id), 0)
      + row_number() over (partition by s.school_id order by s.created_at, s.id)
      as replacement_roll_no
  from students s
  where s.deleted_at is null and s.roll_no is not null
), repaired as (
  update students s
  set roll_no = r.replacement_roll_no
  from ranked r
  where s.id = r.id and r.duplicate_rank > 1
  returning s.id, s.school_id, r.previous_roll_no, s.roll_no as assigned_roll_no
)
insert into student_roll_number_audit
  (student_id, school_id, class_id, previous_roll_no, assigned_roll_no, reason)
select
  r.id, r.school_id, null, r.previous_roll_no, r.assigned_roll_no,
  'Duplicate school roll number repaired by 0013'
from repaired r;

create unique index if not exists students_unique_roll_per_school_idx
  on students (school_id, roll_no)
  where deleted_at is null and roll_no is not null;

-- The login email is derived from the unique roll, for example
-- 242823@student.com. Auth accounts themselves are created by the
-- provision-student-login Edge Function, never from the Flutter client.
alter table students add column if not exists login_email text;
alter table students add column if not exists profile_id uuid references profiles(id);
update students
set login_email = lower(roll_no::text || '@student.com')
where login_email is null and roll_no is not null;
create unique index if not exists students_unique_login_email_idx
  on students (login_email)
  where login_email is not null and deleted_at is null;

-- ── Safe, auditable challan editing ─────────────────────────────────────────
alter table fee_challans
  add column if not exists amount_paid numeric(12,2) not null default 0,
  add column if not exists arrears numeric(12,2) not null default 0,
  add column if not exists carried_to_challan_id uuid references fee_challans(id),
  add column if not exists installment_number integer,
  add column if not exists billing_period text,
  add column if not exists challan_no text;

alter table payments
  add column if not exists student_id uuid references students(id),
  add column if not exists proof_image_url text,
  add column if not exists verification_status text not null default 'pending',
  add column if not exists submitted_at timestamptz not null default now(),
  add column if not exists verified_by uuid references profiles(id),
  add column if not exists verified_at timestamptz,
  add column if not exists rejection_reason text,
  add column if not exists method text not null default 'online',
  add column if not exists paid_at timestamptz not null default now(),
  add column if not exists receipt_no text,
  add column if not exists note text,
  add column if not exists balance_after numeric(12,2);

update payments p
set student_id = c.student_id
from fee_challans c
where p.challan_id = c.id and p.student_id is null;

create unique index if not exists payments_receipt_no_idx
  on payments (school_id, receipt_no) where receipt_no is not null;
create index if not exists payments_pending_verification_idx
  on payments (school_id, verification_status, submitted_at desc);

alter table payments enable row level security;
drop policy if exists student_submit_payment_proof_v2 on payments;
create policy student_submit_payment_proof_v2 on payments for insert
  with check (
    school_id = auth_school_id()
    and student_id in (select id from students where profile_id = auth.uid())
  );
drop policy if exists student_read_own_payments_v2 on payments;
create policy student_read_own_payments_v2 on payments for select
  using (
    school_id = auth_school_id()
    and student_id in (select id from students where profile_id = auth.uid())
  );

-- Counter cash payments are verified immediately. Student-submitted online
-- payments remain pending and never affect a challan balance until an admin
-- verifies them.
create or replace function record_fee_payment(
  p_challan_id uuid,
  p_student_id uuid,
  p_school_id uuid,
  p_amount numeric,
  p_method text,
  p_note text default null,
  p_paid_date timestamptz default now(),
  p_proof_image_url text default null
)
returns jsonb language plpgsql security invoker as $$
declare
  challan fee_challans%rowtype;
  payment payments%rowtype;
  is_pending boolean := p_proof_image_url is not null;
  receipt text := 'RCP-' || to_char(now(), 'YYYYMMDDHH24MISSMS') || '-' || substr(gen_random_uuid()::text, 1, 6);
  new_paid numeric;
begin
  select * into challan from fee_challans
  where id = p_challan_id and school_id = p_school_id and deleted_at is null
  for update;
  if not found then raise exception 'Challan not found'; end if;
  if challan.student_id <> p_student_id then raise exception 'Challan/student mismatch'; end if;
  if p_amount <= 0 then raise exception 'Payment amount must be greater than zero'; end if;
  if p_amount > (challan.amount + challan.arrears - challan.amount_paid) then
    raise exception 'Payment exceeds the current outstanding balance';
  end if;

  new_paid := challan.amount_paid + case when is_pending then 0 else p_amount end;
  insert into payments (
    school_id, challan_id, student_id, amount, method, paid_at, submitted_at,
    receipt_no, note, proof_image_url, verification_status, balance_after
  ) values (
    p_school_id, p_challan_id, p_student_id, p_amount, p_method, p_paid_date,
    now(), receipt, p_note, p_proof_image_url,
    case when is_pending then 'pending' else 'verified' end,
    greatest(challan.amount + challan.arrears - new_paid, 0)
  ) returning * into payment;

  if not is_pending then
    update fee_challans set
      amount_paid = new_paid,
      status = case when new_paid >= amount + arrears then 'paid' else 'partial' end,
      paid_date = case when new_paid >= amount + arrears then p_paid_date else paid_date end,
      updated_at = now()
    where id = p_challan_id;
  end if;
  return to_jsonb(payment);
end $$;

create or replace function verify_fee_payment(
  p_payment_id uuid,
  p_approve boolean,
  p_rejection_reason text default null
)
returns jsonb language plpgsql security invoker as $$
declare
  payment payments%rowtype;
  challan fee_challans%rowtype;
  new_paid numeric;
begin
  if auth_role() <> 'admin' then raise exception 'Only an administrator can verify payments'; end if;
  select * into payment from payments where id = p_payment_id for update;
  if not found or payment.school_id <> auth_school_id() then raise exception 'Payment not found'; end if;
  if payment.verification_status <> 'pending' then raise exception 'This payment has already been reviewed'; end if;
  select * into challan from fee_challans where id = payment.challan_id for update;
  if not found then raise exception 'Challan not found'; end if;

  if p_approve then
    new_paid := challan.amount_paid + payment.amount;
    update fee_challans set
      amount_paid = new_paid,
      status = case when new_paid >= amount + arrears then 'paid' else 'partial' end,
      paid_date = case when new_paid >= amount + arrears then now() else paid_date end,
      updated_at = now()
    where id = challan.id;
    update payments set
      verification_status = 'verified', verified_by = auth.uid(), verified_at = now(),
      balance_after = greatest(challan.amount + challan.arrears - new_paid, 0)
    where id = payment.id returning * into payment;
  else
    update payments set
      verification_status = 'rejected', verified_by = auth.uid(), verified_at = now(),
      rejection_reason = coalesce(nullif(trim(p_rejection_reason), ''), 'Payment proof rejected')
    where id = payment.id returning * into payment;
  end if;
  return to_jsonb(payment);
end $$;

grant execute on function record_fee_payment(uuid, uuid, uuid, numeric, text, text, timestamptz, text) to authenticated;
grant execute on function verify_fee_payment(uuid, boolean, text) to authenticated;

create table if not exists fee_challan_revisions (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  challan_id uuid not null references fee_challans(id) on delete cascade,
  previous_amount numeric(12,2) not null,
  previous_due_date date not null,
  previous_title text not null,
  changed_by uuid references profiles(id),
  reason text,
  created_at timestamptz not null default now()
);

alter table fee_challan_revisions enable row level security;
drop policy if exists admin_read_fee_challan_revisions on fee_challan_revisions;
create policy admin_read_fee_challan_revisions on fee_challan_revisions for select
  using (school_id = auth_school_id() and auth_role() = 'admin');
drop policy if exists admin_write_fee_challan_revisions on fee_challan_revisions;
create policy admin_write_fee_challan_revisions on fee_challan_revisions for insert
  with check (school_id = auth_school_id() and auth_role() = 'admin');

create or replace function audit_fee_challan_revision()
returns trigger language plpgsql security invoker as $$
begin
  if old.amount is distinct from new.amount
     or old.due_date is distinct from new.due_date
     or old.title is distinct from new.title then
    insert into fee_challan_revisions (
      school_id, challan_id, previous_amount, previous_due_date,
      previous_title, changed_by
    ) values (
      old.school_id, old.id, old.amount, old.due_date, old.title, auth.uid()
    );
  end if;
  return new;
end $$;

drop trigger if exists fee_challans_audit_revision on fee_challans;
create trigger fee_challans_audit_revision
  before update on fee_challans
  for each row execute function audit_fee_challan_revision();

-- ── Private payment-proof storage ───────────────────────────────────────────
insert into storage.buckets (id, name, public)
values ('payment-proofs', 'payment-proofs', false)
on conflict (id) do nothing;

drop policy if exists payment_proof_student_upload on storage.objects;
create policy payment_proof_student_upload on storage.objects for insert to authenticated
  with check (
    bucket_id = 'payment-proofs'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
drop policy if exists payment_proof_student_read_or_admin on storage.objects;
create policy payment_proof_student_read_or_admin on storage.objects for select to authenticated
  using (
    bucket_id = 'payment-proofs'
    and ((storage.foldername(name))[1] = auth.uid()::text or auth_role() = 'admin')
  );

-- ── Monthly class-performance table source ──────────────────────────────────
-- The Flutter page pivots these secure, row-shaped records into one two-level
-- column pair (Mark/Grade) per subject, followed by average and attendance.
alter table results add column if not exists max_marks numeric(6,2) not null default 100;
create or replace function class_monthly_performance(
  p_section_id uuid,
  p_month date,
  p_term_name text default null
)
returns table (
  student_id uuid,
  roll_no integer,
  student_name text,
  curriculum_type text,
  subject_id text,
  subject_name text,
  marks_obtained numeric,
  max_marks numeric,
  monthly_absent_days integer,
  term_absent_days integer
)
language sql
security invoker
set search_path = public
as $$
  with bounds as (
    select
      date_trunc('month', p_month)::date as month_start,
      (date_trunc('month', p_month) + interval '1 month')::date as month_end,
      coalesce(
        (select t.start_date from terms t
          where p_term_name is not null and t.name = p_term_name
          order by t.start_date nulls last limit 1),
        date_trunc('month', p_month)::date
      ) as term_start,
      coalesce(
        (select t.end_date + 1 from terms t
          where p_term_name is not null and t.name = p_term_name
          order by t.end_date desc nulls last limit 1),
        (date_trunc('month', p_month) + interval '1 month')::date
      ) as term_end
  ), attendance_totals as (
    select
      a.student_id,
      count(*) filter (
        where a.status = 'absent'
          and a.attendance_date >= b.month_start
          and a.attendance_date < b.month_end
      )::integer as monthly_absent_days,
      count(*) filter (
        where a.status = 'absent'
          and a.attendance_date >= b.term_start
          and a.attendance_date < b.term_end
      )::integer as term_absent_days
    from attendance a cross join bounds b
    -- The deployed attendance table has no soft-delete column. Attendance
    -- records are retained, so filtering by section is sufficient here.
    where a.section_id = p_section_id
    group by a.student_id
  )
  select
    st.id as student_id,
    st.roll_no as roll_no,
    st.full_name as student_name,
    coalesce(sec.curriculum_type, 'middle') as curriculum_type,
    r.subject_id as subject_id,
    coalesce(sub.name, r.subject_id) as subject_name,
    r.marks_obtained as marks_obtained,
    coalesce(r.max_marks, 100) as max_marks,
    coalesce(at.monthly_absent_days, 0) as monthly_absent_days,
    coalesce(at.term_absent_days, 0) as term_absent_days
  from students st
  join sections sec on sec.id = st.section_id
  left join results r on r.student_id = st.id
    and r.deleted_at is null
    and (
      p_term_name is null or exists (
        select 1 from exams term_exam
        where term_exam.id = r.exam_id
          and term_exam.deleted_at is null
          and term_exam.term_name = p_term_name
      )
    )
  left join subjects sub on sub.id::text = r.subject_id and sub.deleted_at is null
  left join attendance_totals at on at.student_id = st.id
  where st.section_id = p_section_id
    and st.deleted_at is null
    and st.status = 'active'
  order by st.roll_no nulls last, st.full_name, coalesce(sub.name, r.subject_id);
$$;

revoke all on function class_monthly_performance(uuid, date, text) from public;
grant execute on function class_monthly_performance(uuid, date, text) to authenticated;

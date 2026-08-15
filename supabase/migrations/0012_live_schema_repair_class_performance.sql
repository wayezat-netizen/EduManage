-- Live-schema repair for the deployed project.  The project uses `sections`
-- (not `class_sections`) as the concrete class/section table.

-- A roll number is unique inside the student's active class/section.  Existing
-- empty rolls receive the next number. For a duplicate manual roll, the oldest
-- student keeps it; the other rows receive new numbers and are audit-logged.
with class_max as (
  select school_id, coalesce(class_id, section_id) as class_key, coalesce(max(roll_no), 0) as max_roll
  from students where deleted_at is null group by school_id, coalesce(class_id, section_id)
), next_rolls as (
  select s.id, cm.max_roll + row_number() over (
    partition by s.school_id, coalesce(s.class_id, s.section_id) order by s.created_at, s.id
  ) as generated_roll
  from students s
  join class_max cm on cm.school_id = s.school_id
    and cm.class_key = coalesce(s.class_id, s.section_id)
  where s.roll_no is null and s.deleted_at is null
)
update students s set roll_no = n.generated_roll from next_rolls n where s.id = n.id;

create table if not exists student_roll_number_audit (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references students(id),
  school_id uuid not null references schools(id),
  class_id uuid,
  previous_roll_no integer not null,
  assigned_roll_no integer not null,
  reason text not null default 'Duplicate class roll number repaired',
  created_at timestamptz not null default now()
);

with class_max as (
  select school_id, coalesce(class_id, section_id) as class_key, coalesce(max(roll_no), 0) as max_roll
  from students where deleted_at is null group by school_id, coalesce(class_id, section_id)
), duplicate_rows as (
  select s.*, row_number() over (
    partition by s.school_id, coalesce(s.class_id, s.section_id), s.roll_no order by s.created_at, s.id
  ) as duplicate_rank
  from students s where s.deleted_at is null and s.roll_no is not null
), replacements as (
  select d.id, d.school_id, coalesce(d.class_id, d.section_id) as class_key,
    d.roll_no as previous_roll_no,
    cm.max_roll + row_number() over (
      partition by d.school_id, coalesce(d.class_id, d.section_id) order by d.roll_no, d.created_at, d.id
    ) as assigned_roll_no
  from duplicate_rows d join class_max cm on cm.school_id = d.school_id
    and cm.class_key = coalesce(d.class_id, d.section_id)
  where d.duplicate_rank > 1
), repaired as (
  update students s set roll_no = r.assigned_roll_no
  from replacements r where s.id = r.id
  returning s.id, s.school_id, coalesce(s.class_id, s.section_id) as class_id,
    r.previous_roll_no, s.roll_no as assigned_roll_no
)
insert into student_roll_number_audit (student_id, school_id, class_id, previous_roll_no, assigned_roll_no)
select id, school_id, class_id, previous_roll_no, assigned_roll_no from repaired;

create unique index if not exists students_unique_roll_per_class_idx
  on students (school_id, (coalesce(class_id, section_id)), roll_no)
  where deleted_at is null and roll_no is not null;

create or replace function assign_student_roll_no()
returns trigger language plpgsql as $$
declare next_roll integer;
begin
  if new.roll_no is null then
    perform pg_advisory_xact_lock(hashtext(new.school_id::text || coalesce(new.class_id, new.section_id)::text));
    select coalesce(max(roll_no), 0) + 1 into next_roll
      from students
      where school_id = new.school_id
        and coalesce(class_id, section_id) = coalesce(new.class_id, new.section_id)
        and deleted_at is null;
    new.roll_no := next_roll;
  end if;
  return new;
end $$;

drop trigger if exists students_assign_roll_no on students;
create trigger students_assign_roll_no before insert on students
for each row execute function assign_student_roll_no();

-- Terms/exams were absent from the deployed schema. assessment_items.term_id is
-- legacy text, so term ids are deliberately text-compatible.
create table if not exists terms (
  id text primary key,
  school_id uuid not null references schools(id),
  name text not null,
  start_date date,
  end_date date,
  created_at timestamptz not null default now(),
  unique (school_id, name)
);

create table if not exists exams (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  curriculum_type text not null,
  class_id uuid not null references sections(id),
  class_name text not null,
  term_id text references terms(id),
  term_name text not null,
  name text not null,
  subjects jsonb not null default '[]'::jsonb,
  locked boolean not null default false,
  board_group_id text,
  exam_type text,
  exam_date date,
  created_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- Existing projects can already have the app's exam table without a stable
-- term id. Keep its term_name and add the id used by the consolidated report.
alter table exams add column if not exists term_id text references terms(id);

alter table attendance add column if not exists term_id text references terms(id);

create table if not exists teacher_remarks (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  student_id uuid not null references students(id),
  teacher_id uuid references profiles(id),
  section_id uuid references sections(id),
  term_id text references terms(id),
  period_name text not null default 'Monthly Report',
  remarks text not null,
  academic_progress text default 'Good',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique(student_id, period_name)
);

alter table results add column if not exists max_marks numeric(6,2) not null default 100;
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'results_marks_in_range'
  ) then
    alter table results add constraint results_marks_in_range
      check (marks_obtained >= 0 and marks_obtained <= max_marks) not valid;
  end if;
end $$;

-- Institute-wide weightages. Teachers can create any number of quizzes and
-- assignments, but only the principal/admin changes their combined final
-- result contribution.
create table if not exists assessment_weightages (
  school_id uuid not null references schools(id),
  quizzes_weight numeric(5,2) not null default 20 check (quizzes_weight between 0 and 100),
  assignments_weight numeric(5,2) not null default 10 check (assignments_weight between 0 and 100),
  terms_weight numeric(5,2) not null default 70 check (terms_weight between 0 and 100),
  updated_at timestamptz not null default now(),
  check (quizzes_weight + assignments_weight + terms_weight = 100),
  primary key (school_id)
);

create table if not exists assessment_scores (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  assessment_id uuid not null references assessment_items(id) on delete cascade,
  student_id uuid not null references students(id),
  marks_obtained numeric(6,2) not null check (marks_obtained >= 0),
  entered_by uuid not null references profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (assessment_id, student_id)
);

-- The missing payment-verification store. Images themselves belong in private
-- Storage; this table keeps only the object path/URL and its audit trail.
create table if not exists payments (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  challan_id uuid not null references fee_challans(id),
  student_id uuid not null references students(id),
  amount numeric(12,2) not null check (amount > 0),
  proof_image_url text,
  verification_status text not null default 'pending' check (verification_status in ('pending','verified','rejected')),
  submitted_at timestamptz not null default now(),
  verified_by uuid references profiles(id),
  verified_at timestamptz,
  rejection_reason text,
  created_at timestamptz not null default now(),
  check ((verification_status <> 'verified') or (verified_by is not null and verified_at is not null))
);

create index if not exists payments_pending_verification_idx on payments (school_id, verification_status, submitted_at desc);
create index if not exists assessment_scores_student_idx on assessment_scores (school_id, student_id);

alter table terms enable row level security;
alter table exams enable row level security;
alter table teacher_remarks enable row level security;
drop policy if exists terms_school_read on terms;
create policy terms_school_read on terms for select using (school_id = auth_school_id());
drop policy if exists terms_admin_write on terms;
create policy terms_admin_write on terms for all
using (school_id = auth_school_id() and auth_role() = 'admin')
with check (school_id = auth_school_id() and auth_role() = 'admin');
drop policy if exists exams_school_read on exams;
create policy exams_school_read on exams for select using (school_id = auth_school_id());
drop policy if exists exams_staff_write on exams;
create policy exams_staff_write on exams for all
using (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'))
with check (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'));
drop policy if exists teacher_remarks_read on teacher_remarks;
create policy teacher_remarks_read on teacher_remarks for select
using (school_id = auth_school_id() and (auth_role() in ('admin', 'teacher') or student_id in (select student_id from profiles where id = auth.uid())));
drop policy if exists staff_manage_teacher_remarks on teacher_remarks;
create policy staff_manage_teacher_remarks on teacher_remarks for all
using (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'))
with check (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'));

-- Security: teachers own their drafts/scores; admin reviews and reads all.
alter table assessment_weightages enable row level security;
alter table assessment_scores enable row level security;
alter table payments enable row level security;

drop policy if exists assessment_weightages_read on assessment_weightages;
create policy assessment_weightages_read on assessment_weightages for select
using (school_id = auth_school_id());
drop policy if exists teacher_manage_own_weightages on assessment_weightages;
drop policy if exists admin_manage_weightages on assessment_weightages;
create policy admin_manage_weightages on assessment_weightages for all
using (school_id = auth_school_id() and auth_role() = 'admin')
with check (school_id = auth_school_id() and auth_role() = 'admin');

drop policy if exists staff_manage_assessment_scores on assessment_scores;
create policy staff_manage_assessment_scores on assessment_scores for all
using (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'))
with check (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'));
drop policy if exists student_read_own_assessment_scores on assessment_scores;
create policy student_read_own_assessment_scores on assessment_scores for select
using (school_id = auth_school_id() and student_id in (select student_id from profiles where id = auth.uid()));

drop policy if exists payment_owner_or_admin_read on payments;
create policy payment_owner_or_admin_read on payments for select
using (school_id = auth_school_id() and (auth_role() = 'admin' or student_id in (select student_id from profiles where id = auth.uid())));
drop policy if exists student_submit_payment_proof on payments;
create policy student_submit_payment_proof on payments for insert
with check (school_id = auth_school_id() and student_id in (select student_id from profiles where id = auth.uid()));
drop policy if exists admin_manage_payment_verification on payments;
create policy admin_manage_payment_verification on payments for all
using (school_id = auth_school_id() and auth_role() = 'admin')
with check (school_id = auth_school_id() and auth_role() = 'admin');

create or replace view class_term_performance_report with (security_invoker = true) as
select
  s.school_id, coalesce(s.class_id, s.section_id) as section_id, s.roll_no,
  s.id as student_id, s.full_name as student_name, e.term_name, r.subject_id,
  r.marks_obtained, 100::numeric as max_marks,
  round(r.marks_obtained, 2) as percentage,
  coalesce(a.absent_days, 0) as absent_days
from students s
join results r on r.student_id = s.id and r.deleted_at is null
join exams e on e.id = r.exam_id and e.deleted_at is null
left join lateral (
  select count(*) filter (where status = 'absent')::integer as absent_days
  from attendance at
  where at.student_id = s.id and at.section_id = e.class_id
) a on true
where s.deleted_at is null;

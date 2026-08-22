-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0020: repair record_fee_payment against the live schema
--
-- The deployed `record_fee_payment` (from 0013) opens with
--     select * into challan from fee_challans
--     where id = ... and school_id = ... and deleted_at is null
-- but the live `fee_challans` table has no `deleted_at` column, so EVERY call
-- failed with 42703 `column "deleted_at" does not exist`. That took down both
-- "Receive Payment" at the counter and the student portal's "Pay Online /
-- Upload Proof" — no payment could ever be recorded against the real database.
--
-- Verified against project zxjyjnucjkemyxrwhwgb over PostgREST:
--   fee_challans.deleted_at  -> 42703 (absent)
--   payments.deleted_at      -> 42703 (absent)
--   payments.{proof_image_url, verification_status, verified_by, verified_at,
--             rejection_reason, receipt_no, balance_after, paid_at, student_id}
--                            -> present
--
-- Soft deletion is not used by any query in the app, so the predicate is
-- dropped rather than the column added. Everything else is byte-for-byte the
-- 0013 body: same signature, same pending/verified rule, same balance maths.
-- ─────────────────────────────────────────────────────────────────────────────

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
  where id = p_challan_id and school_id = p_school_id
  for update;
  if not found then raise exception 'Challan not found'; end if;
  if challan.student_id <> p_student_id then raise exception 'Challan/student mismatch'; end if;
  if p_amount <= 0 then raise exception 'Payment amount must be greater than zero'; end if;
  if p_amount > (challan.amount + coalesce(challan.arrears, 0) - coalesce(challan.amount_paid, 0)) then
    raise exception 'Payment exceeds the current outstanding balance';
  end if;

  new_paid := coalesce(challan.amount_paid, 0) + case when is_pending then 0 else p_amount end;
  insert into payments (
    school_id, challan_id, student_id, amount, method, paid_at, submitted_at,
    receipt_no, note, proof_image_url, verification_status, balance_after
  ) values (
    p_school_id, p_challan_id, p_student_id, p_amount, p_method, p_paid_date,
    now(), receipt, p_note, p_proof_image_url,
    case when is_pending then 'pending' else 'verified' end,
    greatest(challan.amount + coalesce(challan.arrears, 0) - new_paid, 0)
  ) returning * into payment;

  if not is_pending then
    update fee_challans set
      amount_paid = new_paid,
      status = case when new_paid >= amount + coalesce(arrears, 0) then 'paid' else 'partial' end,
      paid_date = case when new_paid >= amount + coalesce(arrears, 0) then p_paid_date else paid_date end,
      updated_at = now()
    where id = p_challan_id;
  end if;
  return to_jsonb(payment);
end $$;

grant execute on function record_fee_payment(uuid, uuid, uuid, numeric, text, text, timestamptz, text) to authenticated;

-- A student uploads their own proof and submits the payment row through this
-- function; the 0013 policy only covered a direct insert. `security invoker`
-- means the function runs as the student, so the insert policy still applies.
drop policy if exists student_submit_payment_proof_v2 on payments;
create policy student_submit_payment_proof_v2 on payments for insert
  with check (
    school_id = auth_school_id()
    and student_id in (select id from students where profile_id = auth.uid())
  );

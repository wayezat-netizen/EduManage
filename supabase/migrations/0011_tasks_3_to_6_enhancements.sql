-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0011: Tasks 3 to 6 Enhancements
-- Features: Teacher Remarks, Terms & Attendance enhancements, Payment verification fields
-- ─────────────────────────────────────────────────────────────────────────────

-- ── 1. Teacher Remarks table (Task 3) ─────────────────────────────────────────
create table if not exists teacher_remarks (
  id                uuid primary key default gen_random_uuid(),
  school_id         uuid not null references schools(id),
  student_id        uuid not null references students(id),
  teacher_id        uuid references profiles(id),
  class_id          uuid references class_sections(id),
  term_id           uuid references terms(id),
  period_name       text not null default 'Monthly Report',
  remarks           text not null,
  academic_progress text default 'Good',
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  deleted_at        timestamptz,
  unique(student_id, period_name)
);

create index if not exists teacher_remarks_student_idx on teacher_remarks (school_id, student_id);

alter table teacher_remarks enable row level security;

create policy staff_read_teacher_remarks on teacher_remarks for select
  using (school_id = auth_school_id() and auth_role() in ('admin','teacher','student','finance'));

create policy teacher_write_teacher_remarks on teacher_remarks for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','teacher'))
  with check (school_id = auth_school_id() and auth_role() in ('admin','teacher'));

-- ── 2. Add Payment Verification Fields (Task 5) ──────────────────────────────
alter table payments
  add column if not exists proof_image_url text,
  add column if not exists verification_status text not null default 'pending', -- pending | verified | rejected
  add column if not exists verified_by uuid references profiles(id),
  add column if not exists verified_at timestamptz,
  add column if not exists rejection_reason text;

create index if not exists payments_verification_idx on payments (school_id, verification_status);

-- ── 3. Terms & Academic Structure refinement (Task 4) ─────────────────────────
-- Ensure attendance table supports term tagging optional column if needed
alter table attendance
  add column if not exists term_id uuid references terms(id);

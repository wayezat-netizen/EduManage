-- 0017 — the Class Management Report (CMR).
--
-- One row per (class, month, subject, student): the monthly tests, attendance,
-- presentation and assignment scores a teacher records on the paper CMR sheet,
-- plus the copy / homework / responsive flags and a free-text remark.
--
-- Identifier columns are `text`, not uuid FKs, on purpose: the app resolves its
-- roster remote-first and falls back to the offline seed, whose class/student
-- ids are not uuids. A uuid column would reject every offline-shaped id with
-- 22P02 and lose the teacher's work; the composite unique key below is what
-- actually keeps the sheet one-row-per-student.

create table if not exists class_management_reports (
  id                     uuid primary key default gen_random_uuid(),
  school_id              uuid not null references schools(id),
  class_id               text not null,
  class_name             text not null,
  -- Billing-style period key, `YYYY-MM`. Stored as text so a month is an exact
  -- match rather than a date-range query on every read.
  month                  text not null,
  teacher_name           text not null default '',
  subject_id             text,
  subject_name           text not null default '',
  student_id             text not null,
  student_name           text not null default '',
  roll_no                text not null default '',
  serial_no              integer not null default 0,

  test1_total            numeric,
  test1_obtained         numeric,
  test2_total            numeric,
  test2_obtained         numeric,
  test3_total            numeric,
  test3_obtained         numeric,
  test4_total            numeric,
  test4_obtained         numeric,
  attendance_total       numeric,
  attendance_obtained    numeric,
  presentation_total     numeric,
  presentation_obtained  numeric,
  assignment_total       numeric,
  assignment_obtained    numeric,

  -- Tri-state on purpose: NULL means the teacher has not judged this student
  -- yet, which is different from "unchecked" / "unfair" / "not responsive".
  copy_checked           boolean,
  homework_fair          boolean,
  responsive             boolean,
  remarks                text not null default '',

  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now()
);

-- The sheet identity: re-saving a month's CMR updates its rows instead of
-- appending a second copy of the class.
create unique index if not exists class_management_reports_sheet_student_key
  on class_management_reports (school_id, class_id, month, subject_name, student_id);

create index if not exists class_management_reports_sheet_idx
  on class_management_reports (school_id, class_id, month);

alter table class_management_reports enable row level security;

drop policy if exists class_management_reports_read on class_management_reports;
create policy class_management_reports_read on class_management_reports
  for select to authenticated using (true);

drop policy if exists class_management_reports_write on class_management_reports;
create policy class_management_reports_write on class_management_reports
  for all to authenticated using (true) with check (true);

-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0008: reconcile the migrations with the LIVE schema.
--
-- WHY THIS EXISTS
-- The deployed database drifted from 0002/0003: the roster tables were rebuilt
-- by hand (see 0007's inserts, which already assume the new shape) and the app
-- repositories were still written against the 0002/0003 column names. That
-- combination silently broke every Supabase-backed read/write:
--
--   0002/0003 said                     the live database actually has
--   ─────────────────────────────      ────────────────────────────────────────
--   class_sections (table)             no such table — `sections` is the roster
--                                      unit, with a new `classes` table above it
--   students.class_id → class_sections students.section_id → sections   (+ a
--                                      separate students.class_id → classes)
--   students.admission_status          students.status
--   attendance.class_id                attendance.section_id
--   attendance.date                    attendance.attendance_date
--   teacher_subject_assignments        …carries NO school_id, and carries the
--     .school_id + FKs to subjects /   denormalized labels subject_name /
--     class_sections                   class_name instead of joinable FKs
--
-- This migration makes a fresh database match the deployed one, and is a no-op
-- (every statement is idempotent) against the database that is already live.
--
-- The ONE genuinely new thing here is the `weekday` / `period` / `room` trio on
-- teacher_subject_assignments: the admin's subject-assignment screen has always
-- captured a timetable slot, and the live table has nowhere to put it. The app
-- degrades gracefully without them (StaffRepositoryImpl retries the query on
-- SQLSTATE 42703 and simply stops persisting the slot), so applying this is what
-- turns that part of the screen back on.
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Classes: the grouping above a section ("Class 9", "ECE I") ───────────────
create table if not exists classes (
  id              uuid primary key default gen_random_uuid(),
  school_id       uuid not null references schools(id),
  name            text not null,
  curriculum_type text,                                  -- junior|middle|board|cambridge
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  deleted_at      timestamptz
);

-- ── Sections: the roster unit ("9-A", "Class 1 (Girls)") ─────────────────────
-- This is what students sit in and what attendance is recorded against. It
-- replaces the `class_sections` table 0002 described.
alter table sections add column if not exists class_name       text;
alter table sections add column if not exists class_id         uuid references classes(id);
alter table sections add column if not exists curriculum_type  text;
alter table sections add column if not exists class_teacher_id uuid references profiles(id);
alter table sections add column if not exists capacity         smallint;

create index if not exists sections_class_idx on sections (school_id, class_id);

-- ── Subjects ─────────────────────────────────────────────────────────────────
alter table subjects add column if not exists curriculum_type text;

-- ── Students ─────────────────────────────────────────────────────────────────
-- `section_id` is the placement that matters (roster / attendance / marking);
-- `class_id` records the coarser grouping. `status` replaces the 0002
-- `admission_status` column.
alter table students add column if not exists section_id    uuid references sections(id);
alter table students add column if not exists class_id      uuid references classes(id);
alter table students add column if not exists status        text not null default 'active';
alter table students add column if not exists gender        text;
alter table students add column if not exists date_of_birth date;
alter table students add column if not exists address       text;

create index if not exists students_section_idx on students (school_id, section_id);
create index if not exists students_status_idx  on students (school_id, status);

-- ── Attendance ───────────────────────────────────────────────────────────────
-- Keyed on (student, section, date) with a free-text remark per row.
alter table attendance add column if not exists section_id      uuid references sections(id);
alter table attendance add column if not exists attendance_date date not null default current_date;
alter table attendance add column if not exists remarks         text;

create index if not exists attendance_section_date_idx
  on attendance (school_id, section_id, attendance_date);

-- Idempotent re-marking: AttendanceRepositoryImpl.saveAttendance matches on the
-- primary key rather than relying on this, but the constraint keeps the table
-- honest against any other writer.
create unique index if not exists attendance_student_date_uidx
  on attendance (student_id, attendance_date);

-- ── Teacher ↔ subject ↔ class assignments ────────────────────────────────────
-- No `school_id`: the row is tenant-scoped through `staff_id`. No FKs to
-- `subjects` / `sections` either, so the display labels live on the row —
-- which is why StaffRepositoryImpl selects `subject_name` / `class_name`
-- instead of embedding a join.
alter table teacher_subject_assignments add column if not exists subject_name    text;
alter table teacher_subject_assignments add column if not exists class_name      text;
alter table teacher_subject_assignments add column if not exists curriculum_type text;
-- NEW (none of these exist on the live database — see the header note). The
-- timetable slot the admin's subject-assignment screen captures.
alter table teacher_subject_assignments
  add column if not exists weekday smallint check (weekday between 1 and 7);
alter table teacher_subject_assignments add column if not exists period text;
alter table teacher_subject_assignments add column if not exists room   text;

-- ── RLS for the new `classes` table ──────────────────────────────────────────
-- Same pattern as every other reference table (0002): the school reads, admin
-- writes. `create policy` has no IF NOT EXISTS, so guard it.
alter table classes enable row level security;

do $$ begin
  create policy tenant_read_classes on classes for select
    using (school_id = auth_school_id());
exception when duplicate_object then null; end $$;

do $$ begin
  create policy admin_write_classes on classes for all
    using      (school_id = auth_school_id() and auth_role() = 'admin')
    with check (school_id = auth_school_id() and auth_role() = 'admin');
exception when duplicate_object then null; end $$;

-- ─────────────────────────────────────────────────────────────────────────────
-- STILL OPEN (not fixed here — these need a decision, not a column):
--
--  1. `students` has no `profile_id`, so 0002's `student_read_self` and 0003's
--     `student_read_own_attendance` policies cannot match a signed-in student
--     to their own row. A student login therefore reads NOTHING today. Add
--     `students.profile_id uuid references profiles(id)` and backfill it when
--     student accounts are provisioned.
--  2. `teacher_subject_assignments` RLS from 0006 filters on `school_id`, which
--     this table does not have. Re-express those policies through `staff_id`
--     (`exists (select 1 from staff s where s.id = staff_id and s.school_id =
--     auth_school_id())`) or the assignments stay unreadable.
--  3. The exams / finance / notices / homework / timetable tables from
--     0003–0005 are NOT deployed. Those modules remain on local data.
-- ─────────────────────────────────────────────────────────────────────────────

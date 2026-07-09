-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0003: attendance, holidays, timetable. Owner: Saba
-- (build_plan §5).
--
-- Reuses the RLS foundation from 0001 (auth_school_id(), auth_role(), the
-- tenant_read + role-scoped policy pattern). Depends on 0002 (students,
-- class_sections, subjects) — apply migrations in order.
--
-- ⚠️  RLS REVIEW: per build_plan §5 Ayesha owns the single security surface.
--     These follow the 0001 pattern; the "teacher = assigned classes" refinement
--     needs the teacher↔class mapping defined in 0002 (e.g. class_sections
--     .class_teacher_id or a teacher_subjects table) — marked TODO below for
--     Ayesha to tighten. Rule of thumb applied:
--       teacher/admin → write   ·   student → read own rows
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Attendance ───────────────────────────────────────────────────────────────
-- One row per (student, date). FK contract (build_plan §5):
--   attendance.student_id → students.id
create table if not exists attendance (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  student_id  uuid not null references students(id),
  class_id    uuid not null references class_sections(id),
  date        date not null default current_date,
  status      text not null default 'present',       -- present | absent | leave
  marked_by   uuid references profiles(id),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz,
  -- Idempotent bulk save re-marks the same (student, date): see
  -- AttendanceRepositoryImpl.saveAttendance upsert(onConflict: student_id,date).
  unique (student_id, date)
);

create index if not exists attendance_class_date_idx
  on attendance (school_id, class_id, date);

-- ── Holidays ─────────────────────────────────────────────────────────────────
create table if not exists holidays (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  date        date not null,
  title       text not null,
  created_at  timestamptz not null default now(),
  deleted_at  timestamptz,
  unique (school_id, date)
);

-- ── Timetable slots ──────────────────────────────────────────────────────────
-- A recurring period for a class (+ subject/teacher) on a weekday.
create table if not exists timetable_slots (
  id           uuid primary key default gen_random_uuid(),
  school_id    uuid not null references schools(id),
  class_id     uuid not null references class_sections(id),
  subject_id   uuid references subjects(id),
  teacher_id   uuid references profiles(id),
  weekday      smallint not null check (weekday between 1 and 7),  -- 1=Mon
  start_time   time not null,
  end_time     time not null,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  deleted_at   timestamptz
);

create index if not exists timetable_class_idx
  on timetable_slots (school_id, class_id, weekday);

-- ── RLS ──────────────────────────────────────────────────────────────────────
alter table attendance      enable row level security;
alter table holidays        enable row level security;
alter table timetable_slots enable row level security;

-- Teachers + admin write attendance within their school.
-- TODO(Ayesha, RLS owner): narrow the teacher branch to assigned classes once
-- the teacher↔class mapping exists in 0002.
create policy staff_write_attendance on attendance for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','teacher'))
  with check (school_id = auth_school_id() and auth_role() in ('admin','teacher'));

-- Students read only their OWN attendance (drives /student/attendance).
-- `students.profile_id` links a student row to its auth user (defined in 0002).
create policy student_read_own_attendance on attendance for select
  using (
    school_id = auth_school_id()
    and student_id in (select id from students where profile_id = auth.uid())
  );

-- Holidays + timetable: everyone in the school reads; admin writes.
create policy tenant_read_holidays on holidays for select
  using (school_id = auth_school_id());
create policy admin_write_holidays on holidays for all
  using      (school_id = auth_school_id() and auth_role() = 'admin')
  with check (school_id = auth_school_id() and auth_role() = 'admin');

create policy tenant_read_timetable on timetable_slots for select
  using (school_id = auth_school_id());
create policy admin_write_timetable on timetable_slots for all
  using      (school_id = auth_school_id() and auth_role() = 'admin')
  with check (school_id = auth_school_id() and auth_role() = 'admin');

-- ─────────────────────────────────────────────────────────────────────────────
-- pgTAP RLS tests REQUIRED before done (build_plan §9 / CLAUDE.md): prove a
-- student cannot read another student's attendance, and a student cannot write
-- attendance at all.
-- ─────────────────────────────────────────────────────────────────────────────

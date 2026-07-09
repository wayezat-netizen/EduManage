-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0002: academic structure + the role reconciliation.
-- Owner: Ayesha (foundation lead, build_plan §5).
--
-- Reuses the RLS foundation from 0001 (auth_school_id(), auth_role(), the
-- tenant_read + role-scoped policy pattern). This is the base every later
-- migration (0003 attendance, 0004 exams, 0005 finance) references via its
-- FK contracts (build_plan §5).
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Role reconciliation (build_plan §1.1) ────────────────────────────────────
-- The app moved to the 4-role model (admin, teacher, student, finance). Add the
-- new `finance` value to the enum from 0001. The dormant `vice_principal` /
-- `parent` values are left in place — Postgres cannot easily drop enum values,
-- and they are simply unused by the app.
alter type user_role add value if not exists 'finance';

-- ── Academic years + terms ───────────────────────────────────────────────────
create table if not exists academic_years (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  name        text not null,                         -- e.g. "2026-2027"
  start_date  date,
  end_date    date,
  is_current  boolean not null default false,
  created_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

create table if not exists terms (
  id                uuid primary key default gen_random_uuid(),
  school_id         uuid not null references schools(id),
  academic_year_id  uuid not null references academic_years(id),
  name              text not null,                   -- e.g. "Term 1"
  start_date        date,
  end_date          date,
  created_at        timestamptz not null default now(),
  deleted_at        timestamptz
);

-- ── Sections + classes + subjects ────────────────────────────────────────────
create table if not exists sections (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  name        text not null,                         -- e.g. "A", "Blue"
  created_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- A concrete class-section (e.g. "Grade 6 - A"). Carries the class teacher so
-- later RLS can narrow teacher writes to their assigned classes (0003/0004).
create table if not exists class_sections (
  id                uuid primary key default gen_random_uuid(),
  school_id         uuid not null references schools(id),
  name              text not null,
  grade_level       smallint,
  section_id        uuid references sections(id),
  class_teacher_id  uuid references profiles(id),
  academic_year_id  uuid references academic_years(id),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  deleted_at        timestamptz
);

create table if not exists subjects (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  name        text not null,
  code        text,
  created_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- ── Students ─────────────────────────────────────────────────────────────────
-- `profile_id` links a student row to its auth user — used by every "student
-- reads own rows" RLS policy in 0003/0004/0005. FK contract (build_plan §5):
--   students.class_id → class_sections.id
create table if not exists students (
  id                uuid primary key default gen_random_uuid(),
  school_id         uuid not null references schools(id),
  profile_id        uuid references profiles(id),
  class_id          uuid references class_sections(id),
  roll_no           text,
  full_name         text not null,
  guardian_name     text,
  guardian_phone    text,
  admission_status  text not null default 'approved', -- see AdmissionStatus
  admission_date    date default current_date,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  deleted_at        timestamptz
);

create index if not exists students_class_idx   on students (school_id, class_id);
create index if not exists students_profile_idx on students (profile_id);

-- ── Enrollments (student ↔ class over time) ──────────────────────────────────
create table if not exists enrollments (
  id                uuid primary key default gen_random_uuid(),
  school_id         uuid not null references schools(id),
  student_id        uuid not null references students(id),
  class_id          uuid not null references class_sections(id),
  academic_year_id  uuid references academic_years(id),
  status            text not null default 'active',
  created_at        timestamptz not null default now(),
  deleted_at        timestamptz
);

-- ── RLS ──────────────────────────────────────────────────────────────────────
-- Reference-data tables (years, terms, sections, classes, subjects): everyone
-- in the school reads; admin writes.
do $$
declare tbl text;
begin
  foreach tbl in array array[
    'academic_years','terms','sections','class_sections','subjects'
  ] loop
    execute format('alter table %I enable row level security;', tbl);
    execute format(
      'create policy tenant_read_%1$s on %1$s for select using (school_id = auth_school_id());',
      tbl);
    execute format(
      'create policy admin_write_%1$s on %1$s for all '
      'using (school_id = auth_school_id() and auth_role() = ''admin'') '
      'with check (school_id = auth_school_id() and auth_role() = ''admin'');',
      tbl);
  end loop;
end $$;

alter table students    enable row level security;
alter table enrollments enable row level security;

-- Staff (admin/teacher/finance) read all students in the school; admin writes.
create policy staff_read_students on students for select
  using (school_id = auth_school_id()
         and auth_role() in ('admin','teacher','finance'));
create policy admin_write_students on students for all
  using      (school_id = auth_school_id() and auth_role() = 'admin')
  with check (school_id = auth_school_id() and auth_role() = 'admin');

-- A student reads only their OWN student row.
create policy student_read_self on students for select
  using (school_id = auth_school_id() and profile_id = auth.uid());

create policy staff_read_enrollments on enrollments for select
  using (school_id = auth_school_id()
         and auth_role() in ('admin','teacher','finance'));
create policy admin_write_enrollments on enrollments for all
  using      (school_id = auth_school_id() and auth_role() = 'admin')
  with check (school_id = auth_school_id() and auth_role() = 'admin');

-- ─────────────────────────────────────────────────────────────────────────────
-- pgTAP RLS tests REQUIRED before done (build_plan §9 / CLAUDE.md): prove a
-- student can read only their own `students` row, and cannot read another
-- student's; and that a teacher cannot write `students`.
-- ─────────────────────────────────────────────────────────────────────────────

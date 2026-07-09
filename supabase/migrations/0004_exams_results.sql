-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0004: exams, results, report cards, assignments,
-- homework. Owner: Saba (build_plan §5).
--
-- Reuses the RLS foundation from 0001. Depends on 0002 (students,
-- class_sections, subjects) — apply migrations in order.
--
-- ⚠️  RLS REVIEW: per build_plan §5 Ayesha owns the single security surface.
--     "teacher = assigned classes" refinement depends on the teacher↔class
--     mapping in 0002 (marked TODO). Rule of thumb:
--       teacher/admin → write   ·   student → read own results/report cards
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Exams ────────────────────────────────────────────────────────────────────
create table if not exists exams (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  class_id    uuid not null references class_sections(id),
  title       text not null,                          -- e.g. "Mid Term"
  term        text,
  exam_date   date,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- ── Results ──────────────────────────────────────────────────────────────────
-- One mark per (student, exam, subject). FK contract (build_plan §5):
--   results.student_id → students.id   ·   results.exam_id → exams.id
create table if not exists results (
  id            uuid primary key default gen_random_uuid(),
  school_id     uuid not null references schools(id),
  student_id    uuid not null references students(id),
  exam_id       uuid not null references exams(id),
  subject_id    uuid not null references subjects(id),
  marks         numeric(6,2) not null check (marks >= 0),
  total_marks   numeric(6,2) not null check (total_marks > 0),
  grade         text,
  entered_by    uuid references profiles(id),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  deleted_at    timestamptz,
  check (marks <= total_marks),
  unique (student_id, exam_id, subject_id)
);

create index if not exists results_student_idx on results (student_id);
create index if not exists results_exam_idx     on results (school_id, exam_id);

-- ── Report cards ─────────────────────────────────────────────────────────────
-- Generated PDFs (Edge Function, build_plan §4.3). Row holds the storage path.
create table if not exists report_cards (
  id           uuid primary key default gen_random_uuid(),
  school_id    uuid not null references schools(id),
  student_id   uuid not null references students(id),
  exam_id      uuid references exams(id),
  pdf_url      text,
  generated_at timestamptz,
  created_at   timestamptz not null default now(),
  deleted_at   timestamptz
);

-- ── Assignments + homework ───────────────────────────────────────────────────
create table if not exists assignments (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  class_id    uuid not null references class_sections(id),
  subject_id  uuid references subjects(id),
  teacher_id  uuid references profiles(id),
  title       text not null,
  description text,
  due_date    date,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

create table if not exists homework (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  class_id    uuid not null references class_sections(id),
  subject_id  uuid references subjects(id),
  teacher_id  uuid references profiles(id),
  title       text not null,
  details     text,
  assigned_on date not null default current_date,
  due_date    date,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- ── RLS ──────────────────────────────────────────────────────────────────────
alter table exams        enable row level security;
alter table results      enable row level security;
alter table report_cards enable row level security;
alter table assignments  enable row level security;
alter table homework     enable row level security;

-- Exams / assignments / homework: whole-school read; staff (teacher/admin) write.
-- TODO(Ayesha, RLS owner): narrow write to the teacher's assigned classes.
do $$
declare tbl text;
begin
  foreach tbl in array array['exams','assignments','homework'] loop
    execute format(
      'create policy tenant_read_%1$s on %1$s for select using (school_id = auth_school_id());',
      tbl);
    execute format(
      'create policy staff_write_%1$s on %1$s for all '
      'using (school_id = auth_school_id() and auth_role() in (''admin'',''teacher'')) '
      'with check (school_id = auth_school_id() and auth_role() in (''admin'',''teacher''));',
      tbl);
  end loop;
end $$;

-- Results: staff write; students read only their OWN.
create policy staff_write_results on results for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','teacher'))
  with check (school_id = auth_school_id() and auth_role() in ('admin','teacher'));
create policy student_read_own_results on results for select
  using (
    school_id = auth_school_id()
    and student_id in (select id from students where profile_id = auth.uid())
  );

-- Report cards: staff write; students read only their OWN.
create policy staff_write_report_cards on report_cards for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','teacher'))
  with check (school_id = auth_school_id() and auth_role() in ('admin','teacher'));
create policy student_read_own_report_cards on report_cards for select
  using (
    school_id = auth_school_id()
    and student_id in (select id from students where profile_id = auth.uid())
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- pgTAP RLS tests REQUIRED before done (build_plan §9 / CLAUDE.md): prove a
-- student cannot read another student's results/report card, and cannot write
-- any results.
-- ─────────────────────────────────────────────────────────────────────────────

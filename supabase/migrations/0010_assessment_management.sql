-- Flexible quiz/assignment management and school-level result weightages.
-- Assessment rows are unbounded: there are no quiz/assignment slots or count
-- columns to cap what a teacher may create.

create table if not exists assessment_items (
  id           uuid primary key default gen_random_uuid(),
  school_id    uuid not null references schools(id),
  teacher_id   uuid not null references profiles(id),
  class_id     uuid not null references sections(id),
  class_name   text not null,
  subject_name text not null,
  term_id      uuid not null references terms(id),
  term_name    text not null,
  kind         text not null check (kind in ('quiz', 'assignment')),
  title        text not null check (length(trim(title)) > 0),
  description  text,
  max_marks    numeric(6,2) not null check (max_marks > 0),
  due_date     date,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  deleted_at   timestamptz
);

create index if not exists assessment_items_teacher_idx
  on assessment_items (school_id, teacher_id, created_at desc)
  where deleted_at is null;

alter table assessment_items enable row level security;

create policy assessment_items_read on assessment_items for select
  using (school_id = auth_school_id());

create policy assessment_items_teacher_write on assessment_items for all
  using (
    school_id = auth_school_id()
    and (
      auth_role() = 'admin'
      or (auth_role() = 'teacher' and teacher_id = auth.uid())
    )
  )
  with check (
    school_id = auth_school_id()
    and (
      auth_role() = 'admin'
      or (auth_role() = 'teacher' and teacher_id = auth.uid())
    )
  );

-- One editable configuration per school. The CHECK makes invalid final-result
-- formulas impossible even if a client bypasses the Flutter form.
create table if not exists assessment_weightages (
  school_id          uuid primary key references schools(id),
  quizzes_weight     numeric(5,2) not null default 20 check (quizzes_weight >= 0 and quizzes_weight <= 100),
  assignments_weight numeric(5,2) not null default 10 check (assignments_weight >= 0 and assignments_weight <= 100),
  terms_weight       numeric(5,2) not null default 70 check (terms_weight >= 0 and terms_weight <= 100),
  updated_at         timestamptz not null default now(),
  updated_by         uuid references profiles(id),
  check (quizzes_weight + assignments_weight + terms_weight = 100)
);

alter table assessment_weightages enable row level security;

create policy assessment_weightages_read on assessment_weightages for select
  using (school_id = auth_school_id());

create policy assessment_weightages_admin_write on assessment_weightages for all
  using (school_id = auth_school_id() and auth_role() = 'admin')
  with check (school_id = auth_school_id() and auth_role() = 'admin');

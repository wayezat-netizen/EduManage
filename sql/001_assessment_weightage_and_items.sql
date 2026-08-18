-- ============================================================================
-- Assessment components: Principal-controlled weightage (per curriculum) +
-- teacher-created unlimited Quiz/Assignment/Class Performance items.
-- Run this in Supabase SQL editor.
-- ============================================================================

-- 1) WEIGHTAGE — one row per (school, curriculum). Principal/Admin edits this.
create table if not exists assessment_weightage (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  curriculum_type text not null,
  quiz_pct numeric not null default 20,
  assignment_pct numeric not null default 20,
  class_performance_pct numeric not null default 10,
  final_pct numeric not null default 50,
  updated_at timestamptz not null default now(),
  updated_by uuid,
  unique (school_id, curriculum_type)
);

-- 2) ASSESSMENT ITEMS — one row per quiz / assignment / class-performance
--    entry a teacher creates. Unlimited — teacher picks how many they need.
create table if not exists assessment_items (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  curriculum_type text not null,
  class_id uuid not null,
  class_name text not null,
  subject_id text,
  subject_name text not null,
  teacher_id uuid,
  component_type text not null check (component_type in ('quiz','assignment','class_performance')),
  title text not null,
  max_marks numeric not null default 10,
  term_name text,
  created_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index if not exists idx_assessment_items_class_subject
  on assessment_items (class_id, subject_id, component_type)
  where deleted_at is null;

-- 3) ASSESSMENT MARKS — one row per student per assessment item.
create table if not exists assessment_marks (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  assessment_item_id uuid not null references assessment_items(id),
  student_id uuid not null,
  student_name text,
  marks_obtained numeric,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (assessment_item_id, student_id)
);

create index if not exists idx_assessment_marks_item
  on assessment_marks (assessment_item_id)
  where deleted_at is null;

-- ============================================================================
-- RLS — adjust to match your existing tables' policies (e.g. results, exams).
-- These are permissive same-school policies as a starting point; tighten as
-- needed (e.g. only class_teacher / subject teacher can write).
-- ============================================================================
alter table assessment_weightage enable row level security;
alter table assessment_items enable row level security;
alter table assessment_marks enable row level security;

create policy "same_school_read_weightage" on assessment_weightage
  for select using (
    school_id in (select school_id from profiles where id = auth.uid())
  );
create policy "same_school_write_weightage" on assessment_weightage
  for all using (
    school_id in (select school_id from profiles where id = auth.uid())
  ) with check (
    school_id in (select school_id from profiles where id = auth.uid())
  );

create policy "same_school_read_items" on assessment_items
  for select using (
    school_id in (select school_id from profiles where id = auth.uid())
  );
create policy "same_school_write_items" on assessment_items
  for all using (
    school_id in (select school_id from profiles where id = auth.uid())
  ) with check (
    school_id in (select school_id from profiles where id = auth.uid())
  );

create policy "same_school_read_marks" on assessment_marks
  for select using (
    school_id in (select school_id from profiles where id = auth.uid())
  );
create policy "same_school_write_marks" on assessment_marks
  for all using (
    school_id in (select school_id from profiles where id = auth.uid())
  ) with check (
    school_id in (select school_id from profiles where id = auth.uid())
  );


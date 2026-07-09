-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0005: finance (fee plans, challans, scholarships,
-- payments). Owner: Wayez (build_plan §5).
--
-- Reuses the RLS foundation from 0001 (auth_school_id(), auth_role(), the
-- tenant_read + role-scoped policy pattern). Depends on 0002 (students,
-- class_sections, academic_years) — apply migrations in order.
--
-- ⚠️  RLS REVIEW: per build_plan §5 Ayesha owns the single security surface.
--     These policies follow the 0001 pattern; Ayesha to review before this is
--     considered done. Rule of thumb applied here:
--       finance/admin → whole school   ·   student → own rows (read-only)
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Fee plans ────────────────────────────────────────────────────────────────
-- A named, recurring fee for a class (or a single student when student_id set).
create table if not exists fee_plans (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  class_id    uuid references class_sections(id),   -- class-scoped plan
  student_id  uuid references students(id),          -- or student-scoped plan
  title       text not null,
  amount      numeric(12,2) not null check (amount >= 0),
  frequency   text not null default 'monthly',       -- monthly | term | annual | one_off
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- ── Fee challans ─────────────────────────────────────────────────────────────
-- A single payable invoice issued to a student. FK contract (build_plan §5):
--   fee_challans.student_id   → students.id
--   fee_challans.fee_plan_id  → fee_plans.id
create table if not exists fee_challans (
  id           uuid primary key default gen_random_uuid(),
  school_id    uuid not null references schools(id),
  student_id   uuid not null references students(id),
  fee_plan_id  uuid references fee_plans(id),
  title        text not null,
  amount       numeric(12,2) not null check (amount >= 0),
  issue_date   date not null default current_date,
  due_date     date not null,
  status       text not null default 'pending',      -- pending | paid | overdue
  paid_date    timestamptz,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  deleted_at   timestamptz
);

create index if not exists fee_challans_student_idx on fee_challans (student_id);
create index if not exists fee_challans_status_idx  on fee_challans (school_id, status);

-- ── Scholarships ─────────────────────────────────────────────────────────────
-- A discount granted to a student — percentage OR fixed amount off challans.
create table if not exists scholarships (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  student_id  uuid not null references students(id),
  title       text not null,
  percentage  numeric(5,2) check (percentage between 0 and 100),
  amount      numeric(12,2) check (amount >= 0),
  granted_on  date not null default current_date,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz,
  -- exactly one of percentage / amount must be set
  check ((percentage is not null) <> (amount is not null))
);

-- ── Payments ─────────────────────────────────────────────────────────────────
-- A payment recorded against a challan (supports partial payments).
create table if not exists payments (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  challan_id  uuid not null references fee_challans(id),
  amount      numeric(12,2) not null check (amount > 0),
  method      text not null default 'cash',          -- cash | bank | online
  paid_at     timestamptz not null default now(),
  created_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

create index if not exists payments_challan_idx on payments (challan_id);

-- ── RLS ──────────────────────────────────────────────────────────────────────
alter table fee_plans    enable row level security;
alter table fee_challans enable row level security;
alter table scholarships enable row level security;
alter table payments     enable row level security;

-- Finance + admin: full read/write within their own school.
-- Applied uniformly to all four finance tables.
create policy finance_all_fee_plans on fee_plans for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','finance'))
  with check (school_id = auth_school_id() and auth_role() in ('admin','finance'));

create policy finance_all_fee_challans on fee_challans for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','finance'))
  with check (school_id = auth_school_id() and auth_role() in ('admin','finance'));

create policy finance_all_scholarships on scholarships for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','finance'))
  with check (school_id = auth_school_id() and auth_role() in ('admin','finance'));

create policy finance_all_payments on payments for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','finance'))
  with check (school_id = auth_school_id() and auth_role() in ('admin','finance'));

-- Student: read-only access to their OWN challans (drives /student/fees).
-- `students.profile_id` links a student row to its auth user (defined in 0002).
create policy student_read_own_challans on fee_challans for select
  using (
    school_id = auth_school_id()
    and student_id in (
      select id from students where profile_id = auth.uid()
    )
  );

-- Student: read-only access to their own scholarships.
create policy student_read_own_scholarships on scholarships for select
  using (
    school_id = auth_school_id()
    and student_id in (
      select id from students where profile_id = auth.uid()
    )
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- pgTAP RLS tests for these policies are REQUIRED before this migration is
-- considered done (build_plan §9 / CLAUDE.md): prove a student cannot read
-- another student's challan, and a teacher/student cannot write finance rows.
-- ─────────────────────────────────────────────────────────────────────────────

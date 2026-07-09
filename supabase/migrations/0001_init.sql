-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0001: tenants, identity, and the RLS foundation.
--
-- This is the SECURITY BEDROCK of the multi-tenant model. Every later migration
-- adds tables that carry `school_id` and reuse the helper functions + policy
-- pattern established here. Never hand-edit the production schema — add a new
-- numbered migration instead. See EduManage_Implementation_Plan.md §3–§4.
-- ─────────────────────────────────────────────────────────────────────────────

-- Tenants ----------------------------------------------------------------------
create table if not exists schools (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  code       text unique not null,          -- subdomain / short code
  logo_url   text,
  status     text not null default 'active',
  created_at timestamptz not null default now()
);

-- Roles ------------------------------------------------------------------------
do $$ begin
  create type user_role as enum
    ('admin','vice_principal','teacher','parent','student');
exception when duplicate_object then null; end $$;

-- Profiles: the bridge between Supabase Auth and the domain -------------------
create table if not exists profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  school_id  uuid not null references schools(id),
  full_name  text not null,
  email      text not null,
  phone      text,
  role       user_role not null,
  avatar_url text,
  preferences jsonb not null default '{}'::jsonb,  -- e.g. { "theme": "clean-blue" }
  is_active  boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- ── RLS helper functions (defined ONCE, reused by every policy) ───────────────
create or replace function auth_school_id() returns uuid
  language sql stable as $$ select (auth.jwt() ->> 'school_id')::uuid $$;

create or replace function auth_role() returns text
  language sql stable as $$ select auth.jwt() ->> 'role' $$;

-- ── Enable RLS + baseline policies on profiles ───────────────────────────────
alter table schools  enable row level security;
alter table profiles enable row level security;

-- Everyone reads only rows within their own school (tenant isolation).
create policy tenant_read_profiles on profiles for select
  using (school_id = auth_school_id());

-- Admin & Vice Principal may write within their school.
create policy admin_write_profiles on profiles for all
  using      (school_id = auth_school_id() and auth_role() in ('admin','vice_principal'))
  with check (school_id = auth_school_id());

-- A user can always read/update their own profile row.
create policy self_read_profile   on profiles for select using (id = auth.uid());
create policy self_update_profile on profiles for update using (id = auth.uid());

-- Schools: a user can read only their own tenant row.
create policy read_own_school on schools for select
  using (id = auth_school_id());

-- ─────────────────────────────────────────────────────────────────────────────
-- NEXT MIGRATIONS (see plan §3):
--   0002_academic_structure.sql  → sections, class_sections, subjects, students,
--                                    enrollments
--   0003_attendance_exams.sql    → attendance, exams, results, report_cards
--   0004_finance_transport.sql   → fee_plans, fee_challans, scholarships,
--                                    transport_routes
--   0005_engagement.sql          → notices, messages, homework, timetable_slots,
--                                    documents, audit_log
-- Each business table: add `school_id`, enable RLS, and apply the tenant_read +
-- role-scoped policy pattern above.
-- ─────────────────────────────────────────────────────────────────────────────

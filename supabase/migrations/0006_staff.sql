-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0006: Staff + teacher↔subject↔class assignments.
-- Phase 1 (Teachers/Staff) of docs/edumanage_implementation_plan.md.
--
-- Reuses the RLS foundation from 0001 (auth_school_id(), auth_role(), the
-- tenant_read + admin-write pattern). Depends on 0002 (subjects, class_sections).
--
-- Decisions locked in from the audit (plan §2, §3):
--   • `Staff` is the base entity with an EXTENSIBLE `post` (Teacher, Principal,
--     Coordinator, HOD, Librarian, Cook, …) — NOT hardcoded to 4 role types.
--   • `privilege` is separate from `post`: admin-level portal access is a
--     distinct axis from the staff member's job title (the reference site's one
--     genuinely sound pattern here).
--   • A staff LOGIN account (auth.users + profiles row) is provisioned only via
--     an Edge Function using the service-role key — never here, and staff
--     passwords are NEVER stored in this table (plan §1: hash all credentials).
--     `profile_id` stays null until an account is provisioned.
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Staff ────────────────────────────────────────────────────────────────────
create table if not exists staff (
  id                uuid primary key default gen_random_uuid(),
  school_id         uuid not null references schools(id),
  profile_id        uuid references profiles(id),      -- login account (Edge-Fn provisioned)
  full_name         text not null,
  post              text not null default 'Teacher',   -- extensible job title
  privilege         text not null default 'none',      -- none | admin
  email             text,
  phone             text,
  gender            text,
  qualification     text,
  experience_years  smallint,
  joining_date      date default current_date,
  status            text not null default 'active',    -- active | left
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  deleted_at        timestamptz
);

create index if not exists staff_school_status_idx on staff (school_id, status);
create index if not exists staff_profile_idx        on staff (profile_id);

-- ── Teacher ↔ Subject ↔ Class assignment junction ────────────────────────────
-- Linkage happens here, not via a teacher FK on subjects (plan §3): one row per
-- (teacher, subject, class), optionally scoped to a curriculum track.
create table if not exists teacher_subject_assignments (
  id              uuid primary key default gen_random_uuid(),
  school_id       uuid not null references schools(id),
  staff_id        uuid not null references staff(id) on delete cascade,
  subject_id      uuid not null references subjects(id),
  class_id        uuid not null references class_sections(id),
  curriculum_type text,                                 -- junior|middle|board|cambridge
  created_at      timestamptz not null default now(),
  deleted_at      timestamptz,
  unique (staff_id, subject_id, class_id)
);

create index if not exists tsa_staff_idx on teacher_subject_assignments (school_id, staff_id);

-- ── RLS ──────────────────────────────────────────────────────────────────────
-- Staff-facing roles read within their school; only admin writes (state-changing
-- actions — add/edit/transfer/set-status — are admin-scoped UPDATEs, the
-- server-side guard behind the client confirmation step, plan §1).
alter table staff                       enable row level security;
alter table teacher_subject_assignments enable row level security;

create policy staff_read_staff on staff for select
  using (school_id = auth_school_id()
         and auth_role() in ('admin','teacher','finance'));
create policy admin_write_staff on staff for all
  using      (school_id = auth_school_id() and auth_role() = 'admin')
  with check (school_id = auth_school_id() and auth_role() = 'admin');

-- A staff member can always read their own row (drives their profile view).
create policy staff_read_self on staff for select
  using (school_id = auth_school_id() and profile_id = auth.uid());

create policy staff_read_assignments on teacher_subject_assignments for select
  using (school_id = auth_school_id()
         and auth_role() in ('admin','teacher','finance'));
create policy admin_write_assignments on teacher_subject_assignments for all
  using      (school_id = auth_school_id() and auth_role() = 'admin')
  with check (school_id = auth_school_id() and auth_role() = 'admin');

-- ─────────────────────────────────────────────────────────────────────────────
-- pgTAP RLS tests REQUIRED before done (build_plan §9 / CLAUDE.md): prove a
-- teacher can READ staff but cannot WRITE staff, and that cross-school reads
-- return zero rows.
-- ─────────────────────────────────────────────────────────────────────────────

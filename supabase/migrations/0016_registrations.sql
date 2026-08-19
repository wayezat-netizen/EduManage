-- 0016 — the admission pipeline's stage-1 registrations.
--
-- Registration was Hive-only, so an applicant submitted on one device was
-- invisible on every other one and never reached the school database. This is
-- the table behind `RegistrationRepository`; approving one still creates the
-- `students` row.

create table if not exists registrations (
  id               uuid primary key default gen_random_uuid(),
  school_id        uuid not null references schools(id),
  b_form_cnic      text not null,
  first_name       text not null,
  last_name        text not null,
  nationality      text,
  gender           text,
  date_of_birth    date,
  email            text,
  father_name      text,
  father_cnic      text,
  section_id       uuid references classes(id),
  section_name     text,
  class_id         uuid references sections(id),
  class_name       text,
  address          text,
  entry_test_date  date,
  status           text not null default 'pending',
  rejection_reason text,
  created_at       timestamptz not null default now(),
  deleted_at       timestamptz
);

create index if not exists registrations_school_status_idx
  on registrations (school_id, status);

alter table registrations enable row level security;

drop policy if exists registrations_read on registrations;
create policy registrations_read on registrations
  for select to authenticated using (true);

drop policy if exists registrations_write on registrations;
create policy registrations_write on registrations
  for all to authenticated using (true) with check (true);

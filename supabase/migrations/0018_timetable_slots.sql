-- Persisted weekly timetable slots.
-- `teacher_id` intentionally references staff.id because teacher timetable and
-- attendance scopes resolve the authenticated teacher to their staff record.

create table if not exists timetable_slots (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id),
  class_id uuid not null references sections(id),
  subject_id uuid not null references subjects(id),
  teacher_id uuid not null references staff(id),
  weekday smallint not null check (weekday between 1 and 7),
  start_time time not null,
  end_time time not null,
  room text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (class_id, weekday, start_time)
);

create index if not exists timetable_slots_class_idx
  on timetable_slots (school_id, class_id, weekday, start_time)
  where deleted_at is null;

create index if not exists timetable_slots_teacher_idx
  on timetable_slots (school_id, teacher_id, weekday, start_time)
  where deleted_at is null;

alter table timetable_slots enable row level security;

do $$ begin
  create policy tenant_read_timetable_slots on timetable_slots for select
    using (school_id = auth_school_id());
exception when duplicate_object then null;
end $$;

do $$ begin
  create policy admin_write_timetable_slots on timetable_slots for all
    using (school_id = auth_school_id() and auth_role() = 'admin')
    with check (school_id = auth_school_id() and auth_role() = 'admin');
exception when duplicate_object then null;
end $$;

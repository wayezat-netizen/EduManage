-- ─────────────────────────────────────────────────────────────────────────────
-- EduManage — Migration 0009: exams, results, homework, messaging, notices
--
-- Reuses the RLS foundation from 0001. Depends on 0002 and 0008.
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Exams ────────────────────────────────────────────────────────────────────
-- RLS helpers ---------------------------------------------------------------
-- Some live projects have had feature migrations pasted into the SQL Editor
-- without the full 0001 foundation. Keep these definitions here too so this
-- migration can run safely after a partial/manual setup.
create or replace function auth_school_id() returns uuid
  language sql stable
  security definer
  set search_path = public
  as $$
    select coalesce(
      nullif(auth.jwt() ->> 'school_id', '')::uuid,
      (select p.school_id from profiles p where p.id = auth.uid())
    )
  $$;

create or replace function auth_role() returns text
  language sql stable
  security definer
  set search_path = public
  as $$
    select coalesce(
      nullif(auth.jwt() ->> 'role', ''),
      (select p.role::text from profiles p where p.id = auth.uid())
    )
  $$;

create table if not exists exams (
  id              uuid primary key default gen_random_uuid(),
  school_id       uuid not null references schools(id),
  curriculum_type text not null,                         -- junior|middle|board|cambridge
  class_id        uuid not null references sections(id), -- sections IS the Unit in live DB
  class_name      text not null,                         -- cached class section name
  term_name       text not null,                         -- e.g. "First Term"
  name            text not null,                         -- e.g. "Mid Term Examination"
  subjects        jsonb not null default '[]'::jsonb,    -- Array of ExamSubject DTOs
  locked          boolean not null default false,
  board_group_id  uuid,
  exam_type       text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  deleted_at      timestamptz
);

alter table exams enable row level security;

drop policy if exists tenant_read_exams on exams;
create policy tenant_read_exams on exams for select
  using (school_id = auth_school_id());

drop policy if exists staff_write_exams on exams;
create policy staff_write_exams on exams for all
  using (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'))
  with check (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'));


-- ── Results ──────────────────────────────────────────────────────────────────
create table if not exists results (
  id             uuid primary key default gen_random_uuid(),
  school_id      uuid not null references schools(id),
  exam_id        uuid not null references exams(id) on delete cascade,
  student_id     uuid not null references students(id) on delete cascade,
  student_name   text not null,
  subject_id     text not null,
  marks_obtained numeric(6,2),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  deleted_at     timestamptz,
  unique (exam_id, student_id, subject_id)
);

alter table results enable row level security;

drop policy if exists tenant_read_results on results;
create policy tenant_read_results on results for select
  using (school_id = auth_school_id());

drop policy if exists staff_write_results on results;
create policy staff_write_results on results for all
  using (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'))
  with check (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'));


-- ── Homework ─────────────────────────────────────────────────────────────────
create table if not exists homework (
  id              uuid primary key default gen_random_uuid(),
  school_id       uuid not null references schools(id),
  teacher_id      uuid not null references profiles(id),
  class_id        uuid not null references sections(id),
  class_name      text not null,
  subject_name    text not null,
  title           text not null,
  description     text not null,
  due_date        timestamptz not null,
  assigned_at     timestamptz not null default now(),
  attachment_name text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  deleted_at      timestamptz
);

alter table homework enable row level security;

drop policy if exists tenant_read_homework on homework;
create policy tenant_read_homework on homework for select
  using (school_id = auth_school_id());

drop policy if exists staff_write_homework on homework;
create policy staff_write_homework on homework for all
  using (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'))
  with check (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'));


-- ── Homework Submissions ─────────────────────────────────────────────────────
create table if not exists homework_submissions (
  id           uuid primary key default gen_random_uuid(),
  school_id    uuid not null references schools(id),
  homework_id  uuid not null references homework(id) on delete cascade,
  student_id   uuid not null references students(id) on delete cascade,
  student_name text not null,
  file_name    text not null,
  submitted_at timestamptz not null default now(),
  due_date     timestamptz not null,
  created_at   timestamptz not null default now(),
  deleted_at   timestamptz,
  unique (homework_id, student_id)
);

alter table homework_submissions enable row level security;

drop policy if exists tenant_read_submissions on homework_submissions;
create policy tenant_read_submissions on homework_submissions for select
  using (school_id = auth_school_id());

drop policy if exists student_write_submissions on homework_submissions;
create policy student_write_submissions on homework_submissions for all
  using (school_id = auth_school_id() and auth_role() = 'student')
  with check (school_id = auth_school_id() and auth_role() = 'student');


-- ── Message Threads ──────────────────────────────────────────────────────────
create table if not exists message_threads (
  id                   uuid primary key default gen_random_uuid(),
  school_id            uuid not null references schools(id),
  party_a_id           uuid not null,
  party_a_name         text not null,
  party_a_role         text not null,
  party_b_id           uuid not null,
  party_b_name         text not null,
  party_b_role         text not null,
  last_message_preview text,
  last_message_at      timestamptz,
  unread_for_a         integer not null default 0,
  unread_for_b         integer not null default 0,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  deleted_at           timestamptz
);

alter table message_threads enable row level security;

drop policy if exists read_own_threads on message_threads;
create policy read_own_threads on message_threads for select
  using (school_id = auth_school_id() and (party_a_id = auth.uid() or party_b_id = auth.uid()));

drop policy if exists write_own_threads on message_threads;
create policy write_own_threads on message_threads for all
  using (school_id = auth_school_id() and (party_a_id = auth.uid() or party_b_id = auth.uid()))
  with check (school_id = auth_school_id() and (party_a_id = auth.uid() or party_b_id = auth.uid()));


-- ── Messages ─────────────────────────────────────────────────────────────────
create table if not exists messages (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references schools(id),
  thread_id   uuid not null references message_threads(id) on delete cascade,
  sender_id   uuid not null,
  sender_name text not null,
  sender_role text not null,
  body        text not null,
  sent_at     timestamptz not null default now(),
  is_read     boolean not null default false,
  created_at  timestamptz not null default now()
);

alter table messages enable row level security;

drop policy if exists read_own_messages on messages;
create policy read_own_messages on messages for select
  using (
    school_id = auth_school_id() 
    and exists (
      select 1 from message_threads t 
      where t.id = thread_id and (t.party_a_id = auth.uid() or t.party_b_id = auth.uid())
    )
  );

drop policy if exists write_own_messages on messages;
create policy write_own_messages on messages for insert
  with check (
    school_id = auth_school_id()
    and sender_id = auth.uid()
    and exists (
      select 1 from message_threads t 
      where t.id = thread_id and (t.party_a_id = auth.uid() or t.party_b_id = auth.uid())
    )
  );

-- Read receipts are written by either participant after opening a thread.
drop policy if exists update_own_message_read_state on messages;
create policy update_own_message_read_state on messages for update
  using (
    school_id = auth_school_id()
    and exists (
      select 1 from message_threads t
      where t.id = thread_id and (t.party_a_id = auth.uid() or t.party_b_id = auth.uid())
    )
  )
  with check (
    school_id = auth_school_id()
    and exists (
      select 1 from message_threads t
      where t.id = thread_id and (t.party_a_id = auth.uid() or t.party_b_id = auth.uid())
    )
  );


-- ── Notices ──────────────────────────────────────────────────────────────────
create table if not exists notices (
  id                uuid primary key default gen_random_uuid(),
  school_id         uuid not null references schools(id),
  title             text not null,
  body              text not null,
  published_at      timestamptz not null default now(),
  pinned            boolean not null default false,
  audience          text not null default 'all',         -- all|students|teachers
  saved             boolean not null default false,      -- global default
  scheduled_for     timestamptz,
  target_class      text,
  notice_type       text not null default 'notice',      -- notice|homework|assignment|test
  category          text,
  priority          text not null default 'normal',
  expires_at        timestamptz,
  attachment_name   text,
  created_by        text,
  created_by_role   text not null default 'admin',
  target_section    text,
  target_student_id text,
  target_teacher_id text,
  subject           text,
  due_date          timestamptz,
  read_by           text[] not null default '{}'::text[], -- array of user ids who read it
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  deleted_at        timestamptz
);

alter table notices enable row level security;

drop policy if exists tenant_read_notices on notices;
create policy tenant_read_notices on notices for select
  using (school_id = auth_school_id());

drop policy if exists staff_write_notices on notices;
create policy staff_write_notices on notices for all
  using (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'))
  with check (school_id = auth_school_id() and auth_role() in ('admin', 'teacher'));

-- Any signed-in member may append their id to read_by. Column-level UPDATE
-- privileges keep title/body/audience and other notice fields immutable here.
grant update (read_by) on notices to authenticated;
drop policy if exists member_mark_notice_read on notices;
create policy member_mark_notice_read on notices for update
  using (school_id = auth_school_id())
  with check (school_id = auth_school_id());

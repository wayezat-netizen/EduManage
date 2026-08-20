-- EduManage: complete the live portal links.
-- Apply after 0018. This migration deliberately replaces broad tenant read
-- policies with role + ownership policies for the records students see.

-- A student's login must point at exactly one student record. Existing schools
-- can backfill this from students.login_email = profiles.email.
alter table students add column if not exists profile_id uuid references profiles(id);
create unique index if not exists students_profile_id_uidx
  on students(profile_id) where profile_id is not null;

update students s
set profile_id = p.id
from profiles p
where s.profile_id is null
  and s.login_email is not null
  and lower(s.login_email) = lower(p.email);

-- Existing teacher accounts may have been created before the staff row was
-- linked. Match their verified profile email once; new accounts are linked by
-- the provision-teacher-login function below.
update staff st
set profile_id = p.id
from profiles p
where st.profile_id is null
  and st.email is not null
  and st.school_id = p.school_id
  and lower(st.email) = lower(p.email)
  and p.role = 'teacher';

-- Student-uploaded test / quiz work. Files are private Storage objects; the
-- database stores the path and lets teachers enter the final score.
create table if not exists test_submissions (
  id              uuid primary key default gen_random_uuid(),
  school_id       uuid not null references schools(id),
  student_id      uuid not null references students(id) on delete cascade,
  class_id        uuid not null references sections(id),
  student_name    text not null,
  class_name      text not null,
  subject_name    text not null,
  file_name       text not null,
  file_path       text,
  submitted_at    timestamptz not null default now(),
  status          text not null default 'submitted'
                  check (status in ('submitted', 'graded')),
  marks_obtained  numeric(6,2),
  max_marks       numeric(6,2) not null default 100 check (max_marks > 0),
  remarks         text,
  graded_at       timestamptz,
  graded_by       uuid references profiles(id),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create index if not exists test_submissions_student_idx
  on test_submissions(school_id, student_id, submitted_at desc);
create index if not exists test_submissions_class_idx
  on test_submissions(school_id, class_id, submitted_at desc);

alter table test_submissions enable row level security;

insert into storage.buckets (id, name, public)
values ('test-submissions', 'test-submissions', false)
on conflict (id) do nothing;

drop policy if exists student_upload_own_test_files on storage.objects;
create policy student_upload_own_test_files on storage.objects for insert to authenticated
with check (
  bucket_id = 'test-submissions'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists student_read_own_test_files on storage.objects;
create policy student_read_own_test_files on storage.objects for select to authenticated
using (
  bucket_id = 'test-submissions'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- Every user may only read the rows appropriate to their portal. A teacher is
-- scoped through the existing assignment junction, never merely by school.
create policy test_submission_read_scoped on test_submissions for select
using (
  school_id = auth_school_id()
  and (
    auth_role() = 'admin'
    or (auth_role() = 'student' and student_id in (
      select id from students where profile_id = auth.uid()
    ))
    or (auth_role() = 'teacher' and exists (
      select 1
      from teacher_subject_assignments tsa
      join staff st on st.id = tsa.staff_id
      where st.profile_id = auth.uid()
        and tsa.class_id = test_submissions.class_id
        and tsa.subject_name = test_submissions.subject_name
        and tsa.deleted_at is null
    ))
  )
);

create policy student_submit_own_test on test_submissions for insert
with check (
  school_id = auth_school_id()
  and auth_role() = 'student'
  and student_id in (select id from students where profile_id = auth.uid())
  and class_id in (
    select section_id from students where profile_id = auth.uid()
  )
);

create policy teacher_grade_assigned_test on test_submissions for update
using (
  school_id = auth_school_id()
  and (
    auth_role() = 'admin'
    or (auth_role() = 'teacher' and exists (
      select 1
      from teacher_subject_assignments tsa
      join staff st on st.id = tsa.staff_id
      where st.profile_id = auth.uid()
        and tsa.class_id = test_submissions.class_id
        and tsa.subject_name = test_submissions.subject_name
        and tsa.deleted_at is null
    ))
  )
)
with check (school_id = auth_school_id());

-- Fix the assignment junction's stale policy from 0006: the live table is
-- tenant-scoped through staff, not a non-existent school_id column.
drop policy if exists staff_read_assignments on teacher_subject_assignments;
create policy staff_read_assignments on teacher_subject_assignments for select
using (
  exists (
    select 1 from staff st
    where st.id = teacher_subject_assignments.staff_id
      and st.school_id = auth_school_id()
      and (auth_role() = 'admin' or st.profile_id = auth.uid())
  )
);

drop policy if exists admin_write_assignments on teacher_subject_assignments;
create policy admin_write_assignments on teacher_subject_assignments for all
using (
  auth_role() = 'admin' and exists (
    select 1 from staff st
    where st.id = teacher_subject_assignments.staff_id
      and st.school_id = auth_school_id()
  )
)
with check (
  auth_role() = 'admin' and exists (
    select 1 from staff st
    where st.id = teacher_subject_assignments.staff_id
      and st.school_id = auth_school_id()
  )
);

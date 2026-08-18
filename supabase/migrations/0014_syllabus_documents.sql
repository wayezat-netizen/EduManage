-- 0014 — syllabus documents.
--
-- The Syllabus screen stores an uploaded PDF per class. The file itself lives
-- in the `documents` storage bucket; this table holds the reference to it.

create table if not exists syllabus_documents (
  id           uuid primary key default gen_random_uuid(),
  school_id    uuid not null references schools(id),
  class_id     uuid references sections(id),
  class_name   text not null,
  title        text not null,
  subject_name text,
  file_name    text not null,
  file_path    text not null,
  uploaded_at  timestamptz not null default now(),
  deleted_at   timestamptz
);

create index if not exists syllabus_documents_school_idx
  on syllabus_documents (school_id, class_id);

alter table syllabus_documents enable row level security;

drop policy if exists syllabus_documents_read on syllabus_documents;
create policy syllabus_documents_read on syllabus_documents
  for select to authenticated using (true);

drop policy if exists syllabus_documents_write on syllabus_documents;
create policy syllabus_documents_write on syllabus_documents
  for all to authenticated using (true) with check (true);

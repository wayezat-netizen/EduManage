-- Campus roster import: the school supplied separate Boys and Girls campus
-- enrolment files.  Campus belongs to the roster section (not a client-side
-- filter), so every downstream reader — attendance, finance and reports —
-- receives the same placement through students.section_id.

alter table sections add column if not exists campus text;
alter table sections add column if not exists section_code text;
alter table students add column if not exists import_key text;

drop index if exists sections_unique_campus_roster_idx;
create unique index if not exists sections_unique_campus_roster_idx
  on sections (school_id, class_id, campus, coalesce(section_code, ''))
  where deleted_at is null and campus is not null;

-- NULL is allowed for manually admitted students. Imported rows carry a stable
-- key, making an accidental second upload safe and auditable.
create unique index if not exists students_unique_import_key_idx
  on students (school_id, import_key)
  where deleted_at is null and import_key is not null;

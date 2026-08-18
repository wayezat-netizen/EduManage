-- 0012 — the school's full class catalogue.
--
-- The Students landing page lists whatever `classes` → `sections` holds, and
-- the live database only carried Grade 6–10. This seeds the rest of the real
-- catalogue (ECE 1–3, Grade 1–5, Grade 11–12) so every class the school runs
-- shows up, each with an "A" section to hold its roster.
--
-- Idempotent: a class/section is only inserted when no row of that name exists,
-- so re-running it (or running it after Grade 6–10 already exist) is a no-op.

do $$
declare
  v_school uuid;
  v_class  uuid;
  rec      record;
begin
  select id into v_school from schools where deleted_at is null
    order by created_at limit 1;
  if v_school is null then
    raise notice 'no school row — nothing seeded';
    return;
  end if;

  for rec in
    select * from (values
      ('ECE 1',    'ECE 1-A',  'junior'),
      ('ECE 2',    'ECE 2-A',  'junior'),
      ('ECE 3',    'ECE 3-A',  'junior'),
      ('Grade 1',  '1-A',      'junior'),
      ('Grade 2',  '2-A',      'junior'),
      ('Grade 3',  '3-A',      'junior'),
      ('Grade 4',  '4-A',      'junior'),
      ('Grade 5',  '5-A',      'junior'),
      ('Grade 6',  '6-A',      'middle'),
      ('Grade 7',  '7-A',      'middle'),
      ('Grade 8',  '8-A',      'middle'),
      ('Grade 9',  '9-A',      'board'),
      ('Grade 10', '10-A',     'board'),
      ('Grade 11', '11-A',     'board'),
      ('Grade 12', '12-A',     'board')
    ) as t(class_name, section_name, curriculum)
  loop
    select id into v_class from classes
      where school_id = v_school and lower(name) = lower(rec.class_name)
        and deleted_at is null
      limit 1;

    if v_class is null then
      insert into classes (school_id, name, curriculum_type)
      values (v_school, rec.class_name, rec.curriculum)
      returning id into v_class;
    end if;

    -- Only seed the "A" section; classes that already run more sections
    -- (Grade 6–10 carry A and B) keep them untouched.
    if not exists (
      select 1 from sections
        where school_id = v_school and class_id = v_class and deleted_at is null
    ) then
      insert into sections (school_id, name, class_id, class_name, curriculum_type)
      values (v_school, rec.section_name, v_class, rec.class_name, rec.curriculum);
    end if;
  end loop;
end $$;

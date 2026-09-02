-- Align the initial importer label (`Grade 6`) with the existing admin
-- catalogue (`Class 6`) without losing imported pupils or their campus/section.

do $$
declare
  v_old_class record;
  v_old_section record;
  v_target_class_id uuid;
  v_target_section_id uuid;
  v_class_name text;
begin
  for v_old_class in
    select id, school_id, name
    from classes
    where name ~ '^Grade ([1-9]|1[0-2])$' and deleted_at is null
  loop
    v_class_name := regexp_replace(v_old_class.name, '^Grade ', 'Class ');
    select id into v_target_class_id
    from classes
    where school_id = v_old_class.school_id
      and name = v_class_name
      and deleted_at is null
    limit 1;

    if v_target_class_id is null then
      update classes set name = v_class_name where id = v_old_class.id;
      update sections
      set class_name = v_class_name,
          name = replace(name, v_old_class.name, v_class_name)
      where class_id = v_old_class.id and deleted_at is null;
      continue;
    end if;

    for v_old_section in
      select id, campus, section_code
      from sections
      where class_id = v_old_class.id and deleted_at is null
    loop
      select id into v_target_section_id
      from sections
      where school_id = v_old_class.school_id
        and class_id = v_target_class_id
        and campus is not distinct from v_old_section.campus
        and section_code is not distinct from v_old_section.section_code
        and deleted_at is null
      limit 1;

      if v_target_section_id is null then
        update sections
        set class_id = v_target_class_id,
            class_name = v_class_name,
            name = replace(name, v_old_class.name, v_class_name)
        where id = v_old_section.id;
      else
        update students
        set class_id = v_target_class_id, section_id = v_target_section_id
        where section_id = v_old_section.id and deleted_at is null;
        update sections set deleted_at = now() where id = v_old_section.id;
      end if;
    end loop;

    update students
    set class_id = v_target_class_id
    where class_id = v_old_class.id and deleted_at is null;
    update classes set deleted_at = now() where id = v_old_class.id;
  end loop;

  update students
  set import_key = regexp_replace(import_key, '\|Grade ([0-9]+)\|', '|Class \1|')
  where import_key ~ '\|Grade ([0-9]+)\|'
    and deleted_at is null;
end $$;

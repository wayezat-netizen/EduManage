-- Admin-only CSV roster import. Run this file in the Supabase SQL Editor after
-- 0022_campus_enrolment_import.sql. It replaces the need for an Edge Function.

create or replace function import_enrolment_roster(
  p_campus text,
  p_rows jsonb
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_school_id uuid;
  v_row jsonb;
  v_grade text;
  v_section_code text;
  v_full_name text;
  v_father_name text;
  v_class_id uuid;
  v_section_id uuid;
  v_import_key text;
  v_next_roll integer;
  v_inserted integer := 0;
  v_skipped integer := 0;
  v_sections jsonb := '[]'::jsonb;
  v_curriculum text;
begin
  select school_id into v_school_id
  from profiles
  where id = auth.uid() and role = 'admin';
  if auth.uid() is null or v_school_id is null then
    raise exception 'Only a signed-in administrator can import enrolment.';
  end if;
  if p_campus not in ('Boys Campus', 'Girls Campus') then
    raise exception 'Campus must be Boys Campus or Girls Campus.';
  end if;
  if jsonb_typeof(p_rows) <> 'array'
     or jsonb_array_length(p_rows) = 0
     or jsonb_array_length(p_rows) > 2000 then
    raise exception 'Provide between 1 and 2,000 student rows.';
  end if;

  select coalesce(max(roll_no), 0) + 1 into v_next_roll
  from students
  where school_id = v_school_id and deleted_at is null;

  for v_row in select value from jsonb_array_elements(p_rows)
  loop
    v_grade := btrim(v_row ->> 'classLabel');
    v_section_code := nullif(upper(btrim(v_row ->> 'sectionLabel')), '');
    v_full_name := regexp_replace(btrim(v_row ->> 'fullName'), '\s+', ' ', 'g');
    v_father_name := regexp_replace(btrim(coalesce(v_row ->> 'fatherName', '')), '\s+', ' ', 'g');

    if v_grade !~ '^Class ([1-9]|1[0-2])$' or v_full_name = '' then
      raise exception 'Every row needs a Class 1–12 and student name.';
    end if;
    if v_section_code is not null and v_section_code !~ '^[A-Z0-9 -]{1,20}$' then
      raise exception 'A section label may contain only letters, numbers, spaces or hyphens.';
    end if;

    v_import_key := concat_ws('|', 'v1', p_campus, v_grade,
      coalesce(v_section_code, ''), lower(v_full_name), lower(v_father_name));
    if exists (
      select 1 from students
      where school_id = v_school_id and import_key = v_import_key and deleted_at is null
    ) then
      v_skipped := v_skipped + 1;
      continue;
    end if;

    select id into v_class_id
    from classes
    where school_id = v_school_id and name = v_grade and deleted_at is null
    limit 1;
    v_curriculum := case
      when (substring(v_grade from '[0-9]+$'))::integer <= 5 then 'junior'
      when (substring(v_grade from '[0-9]+$'))::integer <= 8 then 'middle'
      else 'board'
    end;
    if v_class_id is null then
      insert into classes (school_id, name, curriculum_type)
      values (v_school_id, v_grade, v_curriculum)
      returning id into v_class_id;
    end if;

    select id into v_section_id
    from sections
    where school_id = v_school_id and class_id = v_class_id
      and campus = p_campus
      and section_code is not distinct from v_section_code
      and deleted_at is null
    limit 1;
    if v_section_id is null then
      insert into sections (
        school_id, class_id, class_name, name, campus, section_code, curriculum_type
      ) values (
        v_school_id, v_class_id, v_grade,
        concat(v_grade, case when v_section_code is null then '' else ' ' || v_section_code end,
          ' — ', p_campus),
        p_campus, v_section_code, v_curriculum
      ) returning id into v_section_id;
      v_sections := v_sections || jsonb_build_array(v_section_id::text);
    elsif not (v_sections ? v_section_id::text) then
      v_sections := v_sections || jsonb_build_array(v_section_id::text);
    end if;

    insert into students (
      school_id, class_id, section_id, roll_no, full_name, guardian_name,
      gender, status, admission_date, import_key
    ) values (
      v_school_id, v_class_id, v_section_id, v_next_roll, v_full_name,
      nullif(v_father_name, ''),
      case when p_campus = 'Boys Campus' then 'Male' else 'Female' end,
      'active', current_date, v_import_key
    );
    v_next_roll := v_next_roll + 1;
    v_inserted := v_inserted + 1;
  end loop;

  return jsonb_build_object(
    'inserted', v_inserted,
    'skipped', v_skipped,
    'sectionCount', jsonb_array_length(v_sections)
  );
end;
$$;

revoke all on function import_enrolment_roster(text, jsonb) from public;
grant execute on function import_enrolment_roster(text, jsonb) to authenticated;

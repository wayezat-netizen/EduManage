-- Keep the live demo coherent: every roster unit shown in the application has
-- at least ten active students. This is idempotent and never changes, removes,
-- or reassigns existing admissions.
--
-- Hierarchy: schools → classes → sections → students. A section is the unit
-- used by attendance, teacher-subject assignments, exams and report cards.

do $$
declare
  v_section record;
  v_missing integer;
  v_next_roll integer;
begin
  for v_section in
    select
      sec.id,
      sec.school_id,
      sec.class_id,
      sec.name,
      coalesce(sec.class_name, sec.name) as class_name,
      coalesce(sec.curriculum_type, 'junior') as curriculum_type,
      count(st.id)::integer as active_students
    from sections sec
    left join students st
      on st.section_id = sec.id
      and st.deleted_at is null
      and st.status = 'active'
    where sec.deleted_at is null
      -- Campus/container records are not teaching sections.
      and lower(sec.name) not in ('girls campus', 'boys campus')
      -- A section with either a parent class or a curriculum is a real roster
      -- unit in the reconciled live schema.
      and (sec.class_id is not null or sec.curriculum_type is not null)
    group by sec.id, sec.school_id, sec.class_id, sec.name,
      sec.class_name, sec.curriculum_type
  loop
    v_missing := greatest(10 - v_section.active_students, 0);
    if v_missing = 0 then
      continue;
    end if;

    select coalesce(max(roll_no), 0) + 1
      into v_next_roll
      from students
      where school_id = v_section.school_id
        and deleted_at is null;

    insert into students (
      school_id,
      section_id,
      class_id,
      roll_no,
      full_name,
      gender,
      status,
      guardian_name,
      guardian_phone,
      admission_date
    )
    select
      v_section.school_id,
      v_section.id,
      v_section.class_id,
      v_next_roll + number - 1,
      (case when number % 2 = 0 then 'Areeba' else 'Ahmed' end)
        || ' Demo ' || lpad(number::text, 2, '0')
        || ' — ' || v_section.name,
      case when number % 2 = 0 then 'Female' else 'Male' end,
      'active',
      'Guardian ' || lpad(number::text, 2, '0'),
      '0300-000' || lpad(number::text, 4, '0'),
      current_date
    from generate_series(1, v_missing) as number;
  end loop;
end $$;

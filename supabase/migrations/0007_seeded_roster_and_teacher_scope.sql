-- EduManage: Correct seed based on actual school structure
-- Girls Campus: ECE I-III, Class 1-12, 9th A/B, 10th A/B
-- Boys Campus: Class 6-9

do $$
declare
  v_school_id uuid := '1bddca0f-6793-4e44-bbf7-158151bafc0e';
  v_girls_id  uuid;
  v_boys_id   uuid;
  v_sec       record;
  
  -- Girls Campus section IDs
  v_ece1 uuid; v_ece2 uuid; v_ece3 uuid;
  v_g1 uuid; v_g2 uuid; v_g3 uuid; v_g4 uuid; v_g5 uuid;
  v_g6 uuid; v_g7 uuid; v_g8 uuid;
  v_g9a uuid; v_g9b uuid; v_g10a uuid; v_g10b uuid;
  v_g11 uuid; v_g12 uuid;

  -- Boys Campus section IDs
  v_b6 uuid; v_b7 uuid; v_b8 uuid; v_b9 uuid;

begin

  -- ── GIRLS CAMPUS (parent) ──────────────────────────────────────────────
  insert into sections (school_id, name, class_name)
  values (v_school_id, 'Girls Campus', 'Girls Campus')
  on conflict do nothing;
  select id into v_girls_id from sections
    where school_id = v_school_id and name = 'Girls Campus' and deleted_at is null limit 1;

  -- ECE
  insert into sections (school_id, name, class_name) values (v_school_id, 'ECE I',   'ECE') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'ECE II',  'ECE') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'ECE III', 'ECE') on conflict do nothing;
  select id into v_ece1 from sections where school_id = v_school_id and name = 'ECE I'   and deleted_at is null limit 1;
  select id into v_ece2 from sections where school_id = v_school_id and name = 'ECE II'  and deleted_at is null limit 1;
  select id into v_ece3 from sections where school_id = v_school_id and name = 'ECE III' and deleted_at is null limit 1;

  -- Class 1 to 5
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 1 (Girls)', 'Class 1') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 2 (Girls)', 'Class 2') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 3 (Girls)', 'Class 3') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 4 (Girls)', 'Class 4') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 5 (Girls)', 'Class 5') on conflict do nothing;
  select id into v_g1 from sections where school_id = v_school_id and name = 'Class 1 (Girls)' and deleted_at is null limit 1;
  select id into v_g2 from sections where school_id = v_school_id and name = 'Class 2 (Girls)' and deleted_at is null limit 1;
  select id into v_g3 from sections where school_id = v_school_id and name = 'Class 3 (Girls)' and deleted_at is null limit 1;
  select id into v_g4 from sections where school_id = v_school_id and name = 'Class 4 (Girls)' and deleted_at is null limit 1;
  select id into v_g5 from sections where school_id = v_school_id and name = 'Class 5 (Girls)' and deleted_at is null limit 1;

  -- Class 6 to 8
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 6 (Girls)', 'Class 6') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 7 (Girls)', 'Class 7') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 8 (Girls)', 'Class 8') on conflict do nothing;
  select id into v_g6 from sections where school_id = v_school_id and name = 'Class 6 (Girls)' and deleted_at is null limit 1;
  select id into v_g7 from sections where school_id = v_school_id and name = 'Class 7 (Girls)' and deleted_at is null limit 1;
  select id into v_g8 from sections where school_id = v_school_id and name = 'Class 8 (Girls)' and deleted_at is null limit 1;

  -- 9th A/B (already exist — just get IDs)
  select id into v_g9a from sections where school_id = v_school_id and name = '9-A' and deleted_at is null limit 1;
  select id into v_g9b from sections where school_id = v_school_id and name = '9-B' and deleted_at is null limit 1;

  -- 10th A/B (already exist — just get IDs)
  select id into v_g10a from sections where school_id = v_school_id and name = '10-A' and deleted_at is null limit 1;
  select id into v_g10b from sections where school_id = v_school_id and name = '10-B' and deleted_at is null limit 1;

  -- Class 11 & 12
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 11 (Girls)', 'Class 11') on conflict do nothing;
  insert into sections (school_id, name, class_name) values (v_school_id, 'Class 12 (Girls)', 'Class 12') on conflict do nothing;
  select id into v_g11 from sections where school_id = v_school_id and name = 'Class 11 (Girls)' and deleted_at is null limit 1;
  select id into v_g12 from sections where school_id = v_school_id and name = 'Class 12 (Girls)' and deleted_at is null limit 1;

  -- ── BOYS CAMPUS (parent) ───────────────────────────────────────────────
  insert into sections (school_id, name, class_name)
  values (v_school_id, 'Boys Campus', 'Boys Campus')
  on conflict do nothing;
  select id into v_boys_id from sections
    where school_id = v_school_id and name = 'Boys Campus' and deleted_at is null limit 1;

  -- Boys Class 6 to 9 (already exist — just get IDs)
  select id into v_b6 from sections where school_id = v_school_id and name = '6-A' and deleted_at is null limit 1;
  select id into v_b7 from sections where school_id = v_school_id and name = '7-A' and deleted_at is null limit 1;
  select id into v_b8 from sections where school_id = v_school_id and name = '8-A' and deleted_at is null limit 1;
  select id into v_b9 from sections where school_id = v_school_id and name = '9-A' and deleted_at is null limit 1;

  -- ── SUBJECTS ───────────────────────────────────────────────────────────
  -- ECE subjects
  insert into subjects (school_id, name) values (v_school_id, 'English')          on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Sindhi')            on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Mathematics')       on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'General Knowledge') on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Art')               on conflict do nothing;
  -- Class 1-2 extra
  insert into subjects (school_id, name) values (v_school_id, 'Science')           on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Social Studies')    on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Urdu')              on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Islamiat')          on conflict do nothing;
  -- Class 3-5 extra
  insert into subjects (school_id, name) values (v_school_id, 'Computer Science')  on conflict do nothing;
  -- Class 6-8 extra
  insert into subjects (school_id, name) values (v_school_id, 'H.Q (Holy Quran)') on conflict do nothing;
  -- Class 9-10 extra
  insert into subjects (school_id, name) values (v_school_id, 'Biology')           on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Chemistry')         on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Physics')           on conflict do nothing;
  insert into subjects (school_id, name) values (v_school_id, 'Pakistan Studies')  on conflict do nothing;
  -- Class 11-12 extra
  insert into subjects (school_id, name) values (v_school_id, 'Punjabi')           on conflict do nothing;

  -- ── STUDENTS: 20 per Girls class (Female names) ────────────────────────
  for v_sec in
    select id, name from (values
      (v_ece1,'ECE I'), (v_ece2,'ECE II'), (v_ece3,'ECE III'),
      (v_g1,'Class 1 (Girls)'),(v_g2,'Class 2 (Girls)'),(v_g3,'Class 3 (Girls)'),
      (v_g4,'Class 4 (Girls)'),(v_g5,'Class 5 (Girls)'),
      (v_g6,'Class 6 (Girls)'),(v_g7,'Class 7 (Girls)'),(v_g8,'Class 8 (Girls)'),
      (v_g11,'Class 11 (Girls)'),(v_g12,'Class 12 (Girls)')
    ) as t(id, name)
    where t.id is not null
  loop
    insert into students (school_id, section_id, roll_no, full_name, guardian_name, status, gender)
    select
      v_school_id, v_sec.id, n,
      (array['Areeba','Ayesha','Fatima','Hania','Maryam','Zainab',
             'Mahnoor','Iqra','Sana','Hafsa','Laiba','Anaya',
             'Noor','Sadia','Rabia','Amna','Kiran','Saima',
             'Fiza','Rida'])[(n-1)%20+1]
      || ' ' ||
      (array['Khan','Ali','Raza','Ahmed','Malik','Sheikh',
             'Tariq','Javed','Iqbal','Hussain','Soomro','Channa',
             'Memon','Shaikh','Pathan','Qureshi','Ansari','Siddiqui',
             'Mirza','Baig'])[(n-1)%20+1],
      'Guardian ' || n, 'active', 'Female'
    from generate_series(1,20) as n
    where not exists (
      select 1 from students s2
      where s2.school_id = v_school_id and s2.section_id = v_sec.id and s2.roll_no = n
    );
  end loop;

  -- 9th A/B, 10th A/B already have students — skip if already seeded
  for v_sec in
    select id, name from (values
      (v_g9a,'9-A'),(v_g9b,'9-B'),(v_g10a,'10-A'),(v_g10b,'10-B')
    ) as t(id, name)
    where t.id is not null
  loop
    insert into students (school_id, section_id, roll_no, full_name, guardian_name, status, gender)
    select
      v_school_id, v_sec.id, n,
      (array['Areeba','Ayesha','Fatima','Hania','Maryam','Zainab',
             'Mahnoor','Iqra','Sana','Hafsa','Laiba','Anaya',
             'Noor','Sadia','Rabia','Amna','Kiran','Saima',
             'Fiza','Rida'])[(n-1)%20+1]
      || ' ' ||
      (array['Khan','Ali','Raza','Ahmed','Malik','Sheikh',
             'Tariq','Javed','Iqbal','Hussain','Soomro','Channa',
             'Memon','Shaikh','Pathan','Qureshi','Ansari','Siddiqui',
             'Mirza','Baig'])[(n-1)%20+1],
      'Guardian ' || n, 'active', 'Female'
    from generate_series(1,20) as n
    where not exists (
      select 1 from students s2
      where s2.school_id = v_school_id and s2.section_id = v_sec.id and s2.roll_no = n
    );
  end loop;

  -- ── STUDENTS: 20 per Boys class (Male names) ───────────────────────────
  for v_sec in
    select id, name from (values
      (v_b6,'6-A'),(v_b7,'7-A'),(v_b8,'8-A'),(v_b9,'9-A')
    ) as t(id, name)
    where t.id is not null
  loop
    insert into students (school_id, section_id, roll_no, full_name, guardian_name, status, gender)
    select
      v_school_id, v_sec.id, n,
      (array['Ahmed','Ali','Ayaan','Bilal','Hamza','Hassan',
             'Ibrahim','Muhammad','Owais','Usman','Zain','Saad',
             'Faisal','Kamran','Imran','Tariq','Junaid','Shahid',
             'Waseem','Asad'])[(n-1)%20+1]
      || ' ' ||
      (array['Khan','Ali','Raza','Ahmed','Malik','Sheikh',
             'Tariq','Javed','Iqbal','Hussain','Soomro','Channa',
             'Memon','Shaikh','Pathan','Qureshi','Ansari','Siddiqui',
             'Mirza','Baig'])[(n-1)%20+1],
      'Guardian ' || n, 'active', 'Male'
    from generate_series(1,20) as n
    where not exists (
      select 1 from students s2
      where s2.school_id = v_school_id and s2.section_id = v_sec.id and s2.roll_no = n
    );
  end loop;

end;
$$;
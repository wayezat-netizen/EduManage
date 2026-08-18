-- Canonicalise legacy exam curriculum labels. The Flutter app filters using
-- lowercase ids (`junior`, `middle`, `board`, `cambridge`); title-cased rows
-- were therefore invisible in Report Card and Promotion despite existing.
update exams
set curriculum_type = lower(trim(curriculum_type))
where curriculum_type is not null
  and curriculum_type <> lower(trim(curriculum_type));

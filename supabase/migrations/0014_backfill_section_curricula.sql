-- Backfill curriculum metadata for the original seeded sections.
--
-- The first roster seed predates `sections.curriculum_type`.  Exam creation
-- filters sections by that field, so those otherwise-valid classes could not
-- receive an exam and the Report Card / Promotion exam pickers were empty.
-- Prefer the authoritative linked class value, then cover legacy sections
-- which were created without a `class_id`.

update sections s
set curriculum_type = c.curriculum_type
from classes c
where s.class_id = c.id
  and s.curriculum_type is null
  and c.curriculum_type is not null;

update sections
set curriculum_type = case
  when coalesce(class_name, name) ~* '(ece|class [1-5]\\b)' then 'junior'
  when coalesce(class_name, name) ~* '(class [6-8]\\b|^[6-8]-)' then 'middle'
  when coalesce(class_name, name) ~* '(class (9|10|11|12)\\b|^(9|10|11|12)-)' then 'board'
  else curriculum_type
end
where curriculum_type is null
  and deleted_at is null;

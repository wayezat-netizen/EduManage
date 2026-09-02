-- The live database carried an older `sections_campus_check` constraint that
-- rejected the campus labels shown by the Admin import UI. Keep the labels
-- consistent across the UI, roster and reports.

alter table sections drop constraint if exists sections_campus_check;

alter table sections
  add constraint sections_campus_check
  check (campus is null or campus in ('Boys Campus', 'Girls Campus')) not valid;

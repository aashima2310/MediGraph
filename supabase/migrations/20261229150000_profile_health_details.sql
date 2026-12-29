-- Add basic health profile details to medigraph.profile_details.
alter table medigraph.profile_details
  add column if not exists age integer check (age is null or (age >= 0 and age <= 130)),
  add column if not exists gender text not null default '',
  add column if not exists height_cm double precision check (height_cm is null or (height_cm > 0 and height_cm <= 300)),
  add column if not exists weight_kg double precision check (weight_kg is null or (weight_kg > 0 and weight_kg <= 500)),
  add column if not exists blood_group text not null default '',
  add column if not exists allergies text not null default '',
  add column if not exists conditions text not null default '';

notify pgrst, 'reload schema';

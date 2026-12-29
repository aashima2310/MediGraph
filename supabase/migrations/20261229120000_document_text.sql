alter table medigraph.documents add column if not exists parsed_text text;
notify pgrst, 'reload schema';

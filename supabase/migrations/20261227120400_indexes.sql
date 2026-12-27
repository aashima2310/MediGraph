create index profiles_workspace_idx on medigraph.profiles(workspace_id);
create index documents_profile_date_idx
  on medigraph.documents(profile_id, document_date desc);
create index facts_profile_date_idx
  on medigraph.medical_facts(profile_id, fact_date desc);
create index facts_document_idx on medigraph.medical_facts(profile_id, document_id);
create index reminders_profile_date_idx
  on medigraph.reminders(profile_id, reminder_date);
create index claims_profile_idx on medigraph.claims(profile_id);
create index claim_items_claim_idx on medigraph.claim_items(profile_id, claim_id);
create index claim_documents_document_idx
  on medigraph.claim_documents(profile_id, document_id);

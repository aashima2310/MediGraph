create table medigraph.claims (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references medigraph.profiles(id) on delete cascade,
  title text not null default 'Claim checklist',
  created_at timestamptz not null default now(),
  unique (profile_id, id)
);

create table medigraph.claim_items (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null,
  claim_id uuid not null,
  label text not null check (length(trim(label)) > 0),
  checked boolean not null default false,
  foreign key (profile_id, claim_id)
    references medigraph.claims(profile_id, id) on delete cascade
);

create table medigraph.claim_documents (
  profile_id uuid not null,
  claim_id uuid not null,
  document_id uuid not null,
  primary key (claim_id, document_id),
  foreign key (profile_id, claim_id)
    references medigraph.claims(profile_id, id) on delete cascade,
  foreign key (profile_id, document_id)
    references medigraph.documents(profile_id, id) on delete cascade
);

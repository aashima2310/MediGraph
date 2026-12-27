create table medigraph.documents (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references medigraph.profiles(id) on delete cascade,
  title text not null check (length(trim(title)) > 0),
  document_date date not null,
  status text not null default 'pending',
  filename text,
  storage_bucket text,
  storage_path text,
  created_at timestamptz not null default now(),
  unique (profile_id, id),
  check ((storage_bucket is null) = (storage_path is null))
);

create table medigraph.medical_facts (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references medigraph.profiles(id) on delete cascade,
  document_id uuid not null,
  fact_type text not null,
  name text not null check (length(trim(name)) > 0),
  value text not null default '',
  unit text not null default '',
  reference_range text not null default '',
  fact_date date not null,
  page integer not null check (page >= 1),
  -- Normalized left, top, right, bottom coordinates, when available.
  box double precision[],
  confidence double precision check (confidence between 0 and 1),
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  foreign key (profile_id, document_id)
    references medigraph.documents(profile_id, id) on delete cascade,
  check (box is null or coalesce((
    array_ndims(box) = 1 and array_lower(box, 1) = 1 and array_length(box, 1) = 4
    and box[1] is not null and box[2] is not null
    and box[3] is not null and box[4] is not null
    and box[1] between 0 and 1 and box[2] between 0 and 1
    and box[3] between 0 and 1 and box[4] between 0 and 1
    and box[3] > box[1] and box[4] > box[2]
  ), false))
);

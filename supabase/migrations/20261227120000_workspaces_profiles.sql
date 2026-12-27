-- MediGraph domain data. Original document files are represented by storage
-- references; extracted values and their page coordinates are stored separately.
create schema if not exists medigraph;

create table medigraph.workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  language_code text not null default 'en',
  created_at timestamptz not null default now()
);

create table medigraph.profiles (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references medigraph.workspaces(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  relationship text not null default '',
  created_at timestamptz not null default now()
);

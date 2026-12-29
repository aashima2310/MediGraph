create table if not exists medigraph.chat_messages (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references medigraph.profiles(id) on delete cascade,
  question text not null,
  answer text not null,
  intent text,
  sources jsonb not null default '[]',
  created_at timestamptz not null default now()
);
create index if not exists chat_messages_profile_idx
  on medigraph.chat_messages(profile_id, created_at);
-- Only the API (service role) reads and writes chat; it checks ownership itself.
alter table medigraph.chat_messages enable row level security;
grant all on medigraph.chat_messages to service_role;
notify pgrst, 'reload schema';

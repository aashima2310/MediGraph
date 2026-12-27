create table medigraph.reminders (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references medigraph.profiles(id) on delete cascade,
  title text not null check (length(trim(title)) > 0),
  description text not null default '',
  reminder_date date not null,
  confirmed boolean not null default false,
  completed boolean not null default false,
  created_at timestamptz not null default now(),
  check (not completed or confirmed)
);

create table medigraph.profile_details (
  profile_id uuid primary key references medigraph.profiles(id) on delete cascade,
  insurance_provider text not null default '',
  insurance_id text not null default '',
  emergency_contact text not null default '',
  emergency_phone text not null default '',
  notes text not null default ''
);

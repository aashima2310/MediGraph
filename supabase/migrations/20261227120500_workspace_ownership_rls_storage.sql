-- Bind each family workspace to one signed-in Supabase account.
alter table medigraph.workspaces
  add column if not exists owner_id uuid references auth.users(id) on delete cascade;

create index if not exists workspaces_owner_idx on medigraph.workspaces(owner_id);
alter table medigraph.workspaces
  drop constraint if exists workspaces_owner_matches_id;
alter table medigraph.workspaces
  add constraint workspaces_owner_matches_id
  check (owner_id is null or id = owner_id);

grant usage on schema medigraph to authenticated;
grant select, insert, update, delete on all tables in schema medigraph to authenticated;

alter table medigraph.workspaces enable row level security;
alter table medigraph.profiles enable row level security;
alter table medigraph.documents enable row level security;
alter table medigraph.medical_facts enable row level security;
alter table medigraph.reminders enable row level security;
alter table medigraph.profile_details enable row level security;
alter table medigraph.claims enable row level security;
alter table medigraph.claim_items enable row level security;
alter table medigraph.claim_documents enable row level security;

create policy workspaces_owner_all on medigraph.workspaces
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()) and id = (select auth.uid()));

create policy profiles_workspace_owner_all on medigraph.profiles
  for all to authenticated
  using (exists (
    select 1 from medigraph.workspaces w
    where w.id = workspace_id and w.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from medigraph.workspaces w
    where w.id = workspace_id and w.owner_id = (select auth.uid())
  ));

create policy documents_workspace_owner_all on medigraph.documents
  for all to authenticated
  using (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ));

create policy facts_workspace_owner_all on medigraph.medical_facts
  for all to authenticated
  using (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ));

create policy reminders_workspace_owner_all on medigraph.reminders
  for all to authenticated
  using (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ));

create policy profile_details_workspace_owner_all on medigraph.profile_details
  for all to authenticated
  using (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ));

create policy claims_workspace_owner_all on medigraph.claims
  for all to authenticated
  using (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from medigraph.profiles p
    join medigraph.workspaces w on w.id = p.workspace_id
    where p.id = profile_id and w.owner_id = (select auth.uid())
  ));

create policy claim_items_workspace_owner_all on medigraph.claim_items
  for all to authenticated
  using (exists (
    select 1 from medigraph.claims c
    join medigraph.profiles p on p.id = c.profile_id
    join medigraph.workspaces w on w.id = p.workspace_id
    where c.id = claim_items.claim_id and c.profile_id = claim_items.profile_id
      and w.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from medigraph.claims c
    join medigraph.profiles p on p.id = c.profile_id
    join medigraph.workspaces w on w.id = p.workspace_id
    where c.id = claim_items.claim_id and c.profile_id = claim_items.profile_id
      and w.owner_id = (select auth.uid())
  ));

create policy claim_documents_workspace_owner_all on medigraph.claim_documents
  for all to authenticated
  using (exists (
    select 1 from medigraph.claims c
    join medigraph.profiles p on p.id = c.profile_id
    join medigraph.workspaces w on w.id = p.workspace_id
    where c.id = claim_documents.claim_id and c.profile_id = claim_documents.profile_id
      and w.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from medigraph.claims c
    join medigraph.profiles p on p.id = c.profile_id
    join medigraph.workspaces w on w.id = p.workspace_id
    where c.id = claim_documents.claim_id and c.profile_id = claim_documents.profile_id
      and w.owner_id = (select auth.uid())
  ));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('medigraph-documents', 'medigraph-documents', false, 26214400,
        array['application/pdf', 'image/jpeg', 'image/png'])
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy medigraph_files_select on storage.objects
  for select to authenticated
  using (bucket_id = 'medigraph-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy medigraph_files_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'medigraph-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy medigraph_files_update on storage.objects
  for update to authenticated
  using (bucket_id = 'medigraph-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'medigraph-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy medigraph_files_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'medigraph-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Run against a disposable PostgreSQL database after the initial migration.
-- All fixtures are fictional and the transaction is rolled back.
begin;

do $$
declare
  workspace uuid;
  profile_a uuid;
  profile_b uuid;
  document_a uuid;
  claim_b uuid;
begin
  insert into medigraph.workspaces(name) values ('Demo workspace')
    returning id into workspace;
  insert into medigraph.profiles(workspace_id, name) values (workspace, 'Demo A')
    returning id into profile_a;
  insert into medigraph.profiles(workspace_id, name) values (workspace, 'Demo B')
    returning id into profile_b;
  insert into medigraph.documents(profile_id, title, document_date)
    values (profile_a, 'Demo report', date '2026-12-18')
    returning id into document_a;
  insert into medigraph.medical_facts(
    profile_id, document_id, fact_type, name, value, fact_date, page, box, confidence
  ) values (
    profile_a, document_a, 'lab', 'Example value', '12', date '2026-12-18',
    1, array[0.1, 0.2, 0.8, 0.3]::double precision[], 0.9
  );

  begin
    insert into medigraph.medical_facts(
      profile_id, document_id, fact_type, name, fact_date, page
    ) values (profile_b, document_a, 'lab', 'Wrong profile', current_date, 1);
    raise exception 'Expected a document/profile mismatch to be rejected';
  exception when foreign_key_violation then
    null;
  end;

  begin
    insert into medigraph.medical_facts(
      profile_id, document_id, fact_type, name, fact_date, page, box
    ) values (
      profile_a, document_a, 'lab', 'Invalid box', current_date, 1,
      array[]::double precision[]
    );
    raise exception 'Expected an empty box to be rejected';
  exception when check_violation then
    null;
  end;

  insert into medigraph.claims(profile_id) values (profile_b) returning id into claim_b;
  begin
    insert into medigraph.claim_documents(profile_id, claim_id, document_id)
      values (profile_b, claim_b, document_a);
    raise exception 'Expected a claim/document profile mismatch to be rejected';
  exception when foreign_key_violation then
    null;
  end;

  delete from medigraph.documents where id = document_a;
  if exists (select 1 from medigraph.medical_facts where document_id = document_a) then
    raise exception 'Expected document facts to be removed with the document';
  end if;
end $$;

rollback;

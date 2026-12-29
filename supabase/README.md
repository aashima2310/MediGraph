# MediGraph data model

The migrations define the relational model for a Supabase PostgreSQL project.
They have not been applied to a hosted project.

## Migration order

| Migration | Purpose |
| --- | --- |
| `20261227120000_workspaces_profiles.sql` | Workspace and family profiles |
| `20261227120100_documents_facts.sql` | Documents and extracted values |
| `20261227120200_followups_details.sql` | Follow-ups and profile details |
| `20261227120300_claims.sql` | Claim checklists and document selections |
| `20261227120400_indexes.sql` | Query indexes |
| `20261227120500_workspace_ownership_rls_storage.sql` | Workspace ownership, RLS policies, and private storage bucket |
| `20261229120000_document_text.sql` | Adds `parsed_text` column on `documents` for full-text RAG |
| `20261229130000_chat_messages.sql` | Persistent `chat_messages` table (service role only) |
| `20261229150000_profile_health_details.sql` | Adds `age`, `gender`, `height_cm`, `weight_kg`, `blood_group`, `allergies`, `conditions` to `profile_details` |

`seed.sql` contains fictional development rows and can be run repeatedly.
It contains no original medical files.

## Tables

| Table | Purpose |
| --- | --- |
| `workspaces` | Groups profiles and stores the preferred language |
| `profiles` | Family members in a workspace |
| `documents` | Document metadata and optional original-file references |
| `medical_facts` | Extracted values, dates, source pages and normalized boxes |
| `reminders` | Follow-up approval and completion |
| `profile_details` | Insurance and emergency contact information |
| `claims`, `claim_items`, `claim_documents` | Claim checklists and selected documents |

Document and claim relationships include the profile ID so references cannot
accidentally point to another profile's records. File contents are not included
in this migration.

## Validation

After applying the migrations in filename order to a disposable local PostgreSQL database, run
`tests/data_model.sql` against that database. The test inserts fictional rows,
checks relationships and constraints, and rolls back its transaction.

## Integration status

Flutter includes a record adapter in `medigraph/lib/data/supabase_records.dart`.
It maps profiles, document metadata and extracted values to the existing Dart
models. An application with an existing Supabase client can provide a
`DatabaseMedicalRepository` through `databaseRepositoryProvider`.
The default remains the demo repository.

Document processing, original-file storage, question answering, and persistent
workspace settings and claims are not connected to this adapter. The hosted
project has not been changed.

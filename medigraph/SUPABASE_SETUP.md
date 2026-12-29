# Supabase connection

The app uses Supabase Auth and Postgres directly. Files are private in the
`medigraph-documents` Storage bucket. The `medigraph` schema contains profiles,
documents, facts, reminders, insurance/emergency details, and claim checklists.
Each signed-in account owns one workspace; RLS policies check ownership through
that workspace for every table and file operation.

## Run against the linked project

The app includes this project's public URL and publishable key as its default,
so a normal Flutter or IDE launch connects to Supabase. `supabase.runtime.json`
is an optional local override. Copy `supabase.runtime.example.json` to that
filename and replace the placeholder key if you need a different project.
Start the app from this directory with:

On Windows, the app registers the `medigraph://` callback for the current user
at startup and forwards OAuth callbacks to the running window.

```powershell
.\run-supabase.ps1
```

To select a device or emulator, pass Flutter arguments, for example:

```powershell
.\run-supabase.ps1 -DeviceId emulator-5554
```

Do not put a Supabase secret/service-role key in the Flutter app. The publishable
key is intended for clients; row-level policies are the access boundary.

## Google sign-in setup

The app button starts Supabase's Google OAuth flow and returns to
`medigraph://login-callback/`. Configure the provider once in the Supabase
Dashboard:

1. Open **Authentication → Sign In / Providers → Google** and enable Google.
2. Create a Google OAuth **Web application** client in Google Cloud and copy
   its client ID and client secret into Supabase's Google provider settings.
3. Add this Supabase callback under the Google client's **Authorized redirect
   URIs**:
   `https://uaippbpvukclpyoycopl.supabase.co/auth/v1/callback`
4. In Supabase **Authentication → URL Configuration**, add
   `medigraph://login-callback/` to **Additional Redirect URLs**.
   When running the Flutter Web app locally in Edge or Chrome, also allow
   `http://localhost:*/**` (and `http://127.0.0.1:*/**` if you use that host).
   The app redirects web sign-ins back to the current web origin, even when the
   runtime config contains the native `medigraph://` callback. Add the exact
   production web origin to the allow list before deploying the web app.
5. Save and try **Continue with Google** in the app.

The app scheme is registered in the Android and iOS projects. Google provider
credentials belong in the Supabase Dashboard, not this repository. Google sign-in
will report a provider configuration error until the Web client ID and secret
are entered there.

## Data flow and boundaries

- Email sign-up, email/password sign-in, password reset, OAuth session refresh,
  and sign-out use Supabase Auth.
- Profile and workspace rows are created for a signed-in account. Records,
  reminder state, profile details, claim checklists, and claim document links are
  stored in the `medigraph` schema.
- Uploads store the original PDF/JPG/PNG in the private bucket; deleting a
  document removes its storage object and relational record.
- OCR extraction and question answering are not supplied by Supabase. The app
  labels a successfully uploaded document as stored and does not invent facts.
  Graph operations remain the FastAPI/Neo4j service's responsibility.
- To inspect the schema and policies locally, run `npx supabase start` then use
  `npx supabase db query --local "select schemaname, tablename, rowsecurity from pg_tables where schemaname = 'medigraph' order by tablename"`.

## Google OAuth references

- [Supabase Google sign-in](https://supabase.com/docs/guides/auth/social-sign-in/auth-google)
- [Supabase mobile deep links](https://supabase.com/docs/guides/auth/native-mobile-deep-linking)

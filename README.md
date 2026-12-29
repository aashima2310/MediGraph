<div align="center">

<img src="docs/medigraph-readme-banner.svg" alt="MediGraph — organize records, ask questions, see the source" width="100%" />

<br />
<br />

![Flutter](https://img.shields.io/badge/Flutter-cross--platform-5B3DF5?logo=flutter&logoColor=white)
![Supabase](https://img.shields.io/badge/Auth%20%26%20Data-Supabase-3FCF8E?logo=supabase&logoColor=white)
![FastAPI](https://img.shields.io/badge/API-FastAPI-009688?logo=fastapi&logoColor=white)
![AI](https://img.shields.io/badge/Document%20AI-Sarvam-FF6B8A)
![Graph](https://img.shields.io/badge/Knowledge%20Graph-Neo4j-008CC1?logo=neo4j&logoColor=white)

</div>

<div align="center">

[✨ Features](#-features) · [🔄 How it works](#-how-it-works) · [🚀 Run locally](#-run-locally) · [🔐 Privacy](#-privacy-and-safe-use)

</div>

> **MediGraph is a medical-record organization and information tool. It does not diagnose, prescribe, or replace advice from a qualified clinician.**

<div align="center">

## ✨ Sarvam AI powers the assistant

MediGraph uses Sarvam AI APIs for **medical-document extraction** and its **voice assistant**—then connects those capabilities to family records, reviewable results, and source pages.

| Sarvam AI capability | What it does in MediGraph |
| --- | --- |
| **Document AI** | Classifies and extracts supported medical documents into fields for human review |
| **Saaras v4** | Transcribes recorded questions |
| **Sarvam Prism** | Routes requests and applies the assistant’s safety checks |
| **Sarvam 105B** | Helps answer record-grounded questions and interpret navigation requests |
| **Mayura v1** | Translates supported answers |
| **Bulbul v4 Flash** | Speaks supported answers aloud |

</div>

## ✨ What is MediGraph?

Medical reports can be scattered across folders, email, and family members’ phones. MediGraph gives a family one place to upload reports, organize records by person, review extracted results, and prepare for doctor visits. Ask about saved records in text or by voice, then follow the answer back to its report and page.

<table>
  <tr>
    <td width="50%"><h3>📄 Read reports with a review step</h3>Upload a supported report and review, correct, and confirm extracted values before saving.</td>
    <td width="50%"><h3>🔎 Keep the source close</h3>Open the original document and cited page from a result or answer. Source highlights appear when extraction supplies usable coordinates.</td>
  </tr>
  <tr>
    <td width="50%"><h3>👨‍👩‍👧 Organize family records</h3>Keep profiles and their medical records together in one workspace.</td>
    <td width="50%"><h3>🎙️ Ask about saved records</h3>Type a question or record one, then get record-grounded answers with report and page citations when matches are available.</td>
  </tr>
  <tr>
    <td width="50%"><h3>🧭 Find nearby care</h3>Ask for a doctor, pharmacy, lab, or hospital and open live Google Maps search results.</td>
    <td width="50%"><h3>📅 Turn a request into a reminder</h3>Ask to book an appointment by chat or voice, review the drafted details, and confirm the reminder.</td>
  </tr>
</table>

## 💜 Features

### 📚 Records you can follow

- Upload **PDF, PNG, and JPEG** medical documents.
- Classify and extract information from lab reports, prescriptions, discharge summaries, and bills through the FastAPI + Sarvam AI pipeline.
- Use Sarvam Document AI as the extraction engine; returned fields are presented for review rather than treated as unquestioned medical truth.
- Review extracted values, correct errors, and confirm before saving.
- Browse a date-ordered medical timeline; filter records and review possible conflicts.
- Compare the history of a recorded test.
- Open source documents and pages from results and citations.

### 🗣️ Ask MediGraph

- Ask about records for the selected family profile by typing or voice recording.
- Get answers grounded in available records, with source pages when a match is found.
- Play supported spoken answers.
- Use Sarvam speech recognition, language routing, answer, translation, and voice-generation services in the backend pipeline.
- Medical diagnosis and medication advice are out of scope; consult a qualified clinician for those.

### 👪 Family, visits, and follow-ups

- Create and switch between family profiles.
- Manage documents, insurance details, and emergency contacts.
- Review suggested follow-up reminders before confirming them.
- Prepare records and questions for a doctor visit.
- Organize supporting paperwork with a claims checklist.
- Save optional health details such as age, gender, height, weight, blood group, allergies, and conditions to a profile.
- View a calculated BMI when height and weight are available. BMI is informational and is not a diagnosis.

### 🧭 Care navigation and appointment reminders

- Ask for nearby care in chat, such as a pharmacy, diagnostic lab, hospital, or specialist.
- Open live Google Maps search links; MediGraph does not claim to verify clinic availability or book with a provider.
- Request an appointment reminder in chat or by voice. Review the drafted provider/date/time details and confirm before saving.

### 👓 Readability options for older adults

Settings include controls to make the interface easier to read:

| Option | What it changes |
| --- | --- |
| Larger text | Standard, large, or extra-large text |
| Bold text | Makes interface text heavier |
| High contrast | Increases contrast across text and controls |
| Senior-Friendly Mode | Turns on extra-large text, bold text, and high contrast together |

### 🌐 Language support

The app’s language selector currently offers **English and Hindi**. The backend has language mappings for English, Hindi, Marathi, Tamil, Telugu, Bengali, Gujarati, Kannada, Malayalam, and Punjabi for voice/answer processing. This does **not** mean every language can currently be selected in the app. Recognition and translation can vary with the recording and content.

### 🌙 Make the interface yours

- Switch between light and dark themes.
- Combine dark mode with larger text, bold text, high contrast, or Senior-Friendly Mode.
- Get contextual feature hints through the app’s help cards and hover/tap guidance.

## 🔄 How it works

<div align="center">

<img src="docs/medigraph-workflow.svg" alt="MediGraph workflow: add a report, Sarvam AI reads it, you review, records are saved securely, and answers cite sources" width="100%" />

</div>

```mermaid
flowchart LR
    U[You and your family] --> F[Flutter app]
    F --> S[Supabase Auth, database, private storage]
    F --> A[FastAPI]
    A --> AI[Sarvam document and voice AI]
    A --> S
    A -. optional graph sync .-> N[Neo4j]
    AI --> R[Review extracted values]
    R --> F
    F --> M[Google Maps search links]
```

1. Upload a document from the app to the configured FastAPI service.
2. FastAPI sends it to Sarvam AI for supported classification and extraction.
3. The app presents extracted values so you can review and correct them.
4. Confirmed results can be saved, browsed in the timeline, compared, and cited in answers.
5. The assistant can return live Google Maps search links for nearby care, or draft an appointment reminder for user review and confirmation.
6. An optional Neo4j service can organize profile, document, result, and test relationships.

> **Important:** `API_BASE_URL` must be configured for extraction. Without it, a signed-in app can upload a document directly to Supabase storage, but that storage-only path does not run OCR or create extracted test results.

## 🧰 Built with

| Part | Technology | Role |
| --- | --- | --- |
| App | Flutter / Dart | Mobile, web, and desktop interface, including dark mode and accessibility controls |
| Identity and records | Supabase | Auth, Postgres, Row Level Security, private file storage |
| API | FastAPI / Python | Upload, extraction, Q&A, and record workflows |
| AI services | Sarvam AI APIs | Document AI, Saaras v4, Prism, Sarvam 105B, Mayura v1, and Bulbul v4 Flash |
| Optional graph | Neo4j | Medical-record relationship graph |

## 🚀 Run locally

### 1. Requirements

- Flutter SDK and Dart
- Python 3.12, or a version supported by the pinned dependencies
- Supabase project credentials
- Sarvam API key for extraction and AI voice/question features
- Neo4j only if you want the optional graph service

### 2. Configure FastAPI

From the repository root, create a private local environment file:

```powershell
Copy-Item .env.example .env
```

Add your server configuration to `.env`:

```dotenv
SARVAM_API_KEY=your_sarvam_api_key
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your_server_only_service_role_key
```

> Keep `.env` private. The Supabase **service-role key belongs only on the backend**—never put it in Flutter, commit it, or paste it into screenshots or chat. Apply the SQL migrations in `supabase/migrations/` to your Supabase project.

Install dependencies and start the API:

```powershell
python -m pip install -r requirements.txt
python -m uvicorn src.api:app --reload --host 127.0.0.1 --port 8000
```

Health check: <http://127.0.0.1:8000/health>

### 3. Start Flutter

Open a second terminal at the repo root:

```powershell
cd medigraph
flutter pub get
flutter run -d edge --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Use `-d chrome` instead of `-d edge` for Chrome. Android emulators commonly need `http://10.0.2.2:8000` in place of `127.0.0.1`.

For the fictional local demo experience without live extraction:

```powershell
flutter run --dart-define=USE_MOCK=true
```

### Connect a different Supabase project

Pass the project URL and **publishable** key to Flutter. Never pass the service-role key to the app:

```powershell
flutter run -d edge `
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your_publishable_key `
  --dart-define=USE_MOCK=false `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

## 🕸️ Optional Neo4j graph

See [the graph service guide](graph_service/README.md) for Aura or Docker setup. Set `NEO4J_URI`, `NEO4J_USERNAME`, `NEO4J_PASSWORD`, and `NEO4J_DATABASE` in the backend `.env`. Start the service from `graph_service/`:

```powershell
python -m pip install -r requirements.txt
python -m uvicorn medigraph_graph.main:app --host 127.0.0.1 --port 8001
```

Then launch Flutter with `--dart-define=GRAPH_API_BASE_URL=http://127.0.0.1:8001` to use it.

## 🧪 Checks

From the repository root:

```powershell
python -m unittest discover -s tests -v
```

From `medigraph/`:

```powershell
dart format .
flutter analyze
flutter test
```

## 🗂️ Project map

```text
medigraph/        Flutter app
src/              Main FastAPI service and AI/data pipeline
graph_service/    Optional Neo4j graph API
supabase/         SQL migrations and setup notes
scripts/          Data synchronization utilities
tests/            Backend tests
```

## 🔐 Privacy and safe use

- Medical records are sensitive personal information. Only use accounts and storage configured for your project.
- Keep secrets in local environment files or your hosting provider’s secret store.
- AI extraction can miss or misread text. Review every result before confirming it.
- Check Supabase Row Level Security and storage policies before deployment.
- MediGraph is not an emergency service, diagnostic tool, or prescription source.

## ☁️ Deployment notes

A deployed app needs a Flutter build, reachable FastAPI backend, configured Supabase project, and Sarvam API key. Set the production `API_BASE_URL`, use the production frontend origin in `CORS_ORIGINS`, and configure OAuth redirect URLs in Supabase and Google Cloud. Store backend keys in the hosting provider’s secret manager. Neo4j is separate and optional. The repository includes a web workflow at [`.github/workflows/deploy-web.yml`](.github/workflows/deploy-web.yml); review its secrets and hosting settings before enabling deployment.

## ⚠️ Current boundaries

- Live extraction and AI voice features require a running FastAPI service and valid Sarvam configuration.
- The app language selector currently offers English and Hindi; other backend language mappings are not all selectable in the UI.
- Nearby care opens Google Maps search results; it does not confirm provider availability or complete an external clinic booking.
- Appointment reminders are drafted for review and require confirmation in the app.
- AI-extracted information needs human review and is not a clinical interpretation.
- The Neo4j graph service is optional.

<div align="center">

### Keep the records together. Keep the source in view.

</div>

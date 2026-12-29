<div align="center">

<img src="docs/medigraph-readme-banner.svg" alt="MediGraph — one place for your family's health story, powered by Sarvam AI" width="100%" />

<br />

![Flutter](https://img.shields.io/badge/Flutter-Mobile%20%7C%20Web%20%7C%20Desktop-5B3DF5?logo=flutter&logoColor=white)
![Supabase](https://img.shields.io/badge/Data-Supabase-3FCF8E?logo=supabase&logoColor=white)
![FastAPI](https://img.shields.io/badge/API-FastAPI-009688?logo=fastapi&logoColor=white)
![Sarvam AI](https://img.shields.io/badge/AI-Sarvam%20AI-FF6B8A)
![Neo4j](https://img.shields.io/badge/Graph-Neo4j-008CC1?logo=neo4j&logoColor=white)

<br />

[Explore features](#-what-you-can-do) &nbsp;·&nbsp; [See the workflow](#-from-report-to-answer) &nbsp;·&nbsp; [Run locally](#-get-started) &nbsp;·&nbsp; [Privacy](#-privacy--safe-use)

</div>

<br />

> **MediGraph helps families organize medical records and understand what is written in them. It does not diagnose, prescribe, or replace a qualified clinician.**

## A clearer picture of family health

Reports are easy to lose across folders, inboxes, and family phones. MediGraph brings them into one profile-based workspace, helps extract useful details, and keeps the original page close so people can check the source.

<table>
<tr>
<td width="33%" align="center"><h3>📄 Upload &amp; review</h3>AI-extracted details are shown for people to check and correct before confirming.</td>
<td width="34%" align="center"><h3>🔎 Follow the source</h3>Open the original report and cited page from a result or answer.</td>
<td width="33%" align="center"><h3>🎙️ Ask naturally</h3>Ask about saved records by text or voice and get citations when a match is found.</td>
</tr>
</table>

## ✨ What you can do

### 🗂️ Keep records connected

- Upload PDF, PNG, and JPEG reports.
- Extract information from supported lab reports, prescriptions, discharge summaries, and bills using **Sarvam Document AI**.
- Review, correct, and confirm extracted values before saving.
- Browse a date-ordered timeline, filter records, review possible conflicts, and compare test history.
- Open the original document at a cited page. Source regions can be highlighted when extraction returns valid coordinates.

### 💬 Ask MediGraph, by text or voice

- Ask about records belonging to the selected family profile.
- Get answers grounded in available records, with document and page citations when a match is found.
- Record a question and play supported spoken answers.
- Request nearby doctors, pharmacies, labs, or hospitals and open live Google Maps search links.
- Ask for an appointment reminder, review the drafted details, and confirm it in the app.

### 👪 Care for the whole family

- Create and switch between family profiles.
- Keep documents, insurance details, and emergency contacts organized by person.
- Review follow-up reminders before confirming them.
- Prepare records and questions for a doctor visit.
- Organize supporting paperwork with a claims checklist.
- Save optional health details such as age, height, weight, blood group, allergies, and conditions. BMI is shown when height and weight are available; it is informational, not a diagnosis.

### 👓 Make the app easier to read

| Setting | Benefit |
| --- | --- |
| Text size | Choose standard, large, or extra-large text |
| Bold text | Make interface text easier to distinguish |
| High contrast | Strengthen contrast across text and controls |
| Senior-Friendly Mode | Apply extra-large text, bold text, and high contrast together |
| Dark mode | Use a darker color theme |

### 🌏 Language support

The app interface currently lets users choose **English or Hindi**. The backend has voice and answer language mappings for English, Hindi, Marathi, Tamil, Telugu, Bengali, Gujarati, Kannada, Malayalam, and Punjabi, but those additional languages are not all selectable in the current app. Recognition and translation quality can vary.

## 🧠 Sarvam AI inside MediGraph

Sarvam AI powers document understanding and the voice assistant pipeline:

| Sarvam service | Role |
| --- | --- |
| **Document AI** | Classifies supported documents and extracts fields for review |
| **Saaras v4** | Transcribes recorded questions |
| **Sarvam Prism** | Routes requests and applies assistant safety checks |
| **Sarvam 105B** | Helps answer record-based questions and interpret care-navigation requests |
| **Mayura v1** | Translates supported answers |
| **Bulbul v4 Flash** | Speaks supported answers aloud |

## 🔄 From report to answer

<div align="center">
<img src="docs/medigraph-workflow.svg" alt="Add a report, Sarvam AI extracts details, you review, data is saved securely, then ask with source citations" width="100%" />
</div>

1. The app sends an uploaded report to the configured FastAPI service.
2. FastAPI asks Sarvam AI to classify and extract supported fields.
3. You review and correct the extracted values.
4. Confirmed records are saved through the configured Supabase-backed flow.
5. Ask questions, compare results, or open the source report page.
6. An optional Neo4j service can organize profile, document, result, and test relationships.

> **Extraction needs the backend.** `API_BASE_URL` must point to FastAPI. A direct upload to Supabase storage without the API stores the file but does not run OCR or create extracted test results.

## 🧩 Technology

| Layer | Tools |
| --- | --- |
| App | Flutter and Dart |
| Auth, database, and private files | Supabase |
| API and orchestration | FastAPI and Python |
| Document and voice AI | Sarvam AI APIs |
| Optional knowledge graph | Neo4j |

## 🚀 Get started

### Requirements

- Flutter SDK and Dart
- Python 3.12 or a version supported by the pinned dependencies
- A Supabase project
- A Sarvam API key for document extraction and AI voice/question features
- Neo4j only if using the optional graph service

### 1. Configure the backend

From the repository root, make a local environment file:

```powershell
Copy-Item .env.example .env
```

Add the server-side settings to `.env`:

```dotenv
SARVAM_API_KEY=your_sarvam_api_key
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your_server_only_service_role_key
```

Install and run FastAPI:

```powershell
python -m pip install -r requirements.txt
python -m uvicorn src.api:app --reload --host 127.0.0.1 --port 8000
```

Check `http://127.0.0.1:8000/health` to confirm the API is running.

### 2. Run the Flutter app

Open another terminal from the repository root:

```powershell
cd medigraph
flutter pub get
flutter run -d edge --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Use `-d chrome` for Chrome. Android emulators commonly reach the host at `http://10.0.2.2:8000`.

<details>
<summary><strong>Run the fictional local demo</strong></summary>

```powershell
cd medigraph
flutter run --dart-define=USE_MOCK=true
```

Demo records are fictional; demo uploads do not run live extraction.

</details>

<details>
<summary><strong>Connect Flutter to a different Supabase project</strong></summary>

Pass the project URL and **publishable** key as Dart defines. Never pass a service-role key to Flutter.

```powershell
flutter run -d edge `
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your_publishable_key `
  --dart-define=USE_MOCK=false `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

</details>

## 🕸️ Optional Neo4j

See [the graph service guide](graph_service/README.md) for Neo4j Aura or Docker setup. Set `NEO4J_URI`, `NEO4J_USERNAME`, `NEO4J_PASSWORD`, and `NEO4J_DATABASE` in the root `.env`. Start the service from `graph_service/`:

```powershell
python -m pip install -r requirements.txt
python -m uvicorn medigraph_graph.main:app --host 127.0.0.1 --port 8001
```

Launch Flutter with `--dart-define=GRAPH_API_BASE_URL=http://127.0.0.1:8001` to use it.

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

## 🔐 Privacy &amp; safe use

- Medical records are sensitive personal data. Use accounts and storage configured for your project.
- Keep `.env` and service secrets private. The Supabase service-role key belongs on the backend only.
- AI extraction can miss or misread text. Review values before confirming them.
- Check Supabase Row Level Security and storage policies before deployment.
- MediGraph is not an emergency service, diagnostic tool, or prescription source.

## ☁️ Deployment

A deployed app needs a Flutter build, reachable FastAPI backend, configured Supabase project, and Sarvam API key. Set the production `API_BASE_URL`, configure `CORS_ORIGINS` for the frontend origin, and set OAuth redirect URLs in Supabase and Google Cloud. Store backend secrets in your hosting provider’s secret manager. Neo4j is optional. Review [the web deployment workflow](.github/workflows/deploy-web.yml) and its required secrets before enabling it.

<div align="center">

<br />

### One family workspace. Clearer records. Sources you can check.

</div>

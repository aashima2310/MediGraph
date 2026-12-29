<div align="center">

<img src="docs/assets/medigraph_hero.png" alt="MediGraph — Team Hacker of Hackathon" width="100%" />

<br />

[![Live App](https://img.shields.io/badge/Live%20App-medigraphx.netlify.app-00C7B7?style=for-the-badge&logo=netlify&logoColor=white)](https://medigraphx.netlify.app)
[![Backend API](https://img.shields.io/badge/API-Render-46E3B7?style=for-the-badge&logo=render&logoColor=101828)](https://medigraph-l713.onrender.com/health)
[![Team](https://img.shields.io/badge/Team-Hacker%20of%20Hackathon-635BFF?style=for-the-badge)](https://github.com/aashima2310/MediGraph)

[![Flutter](https://img.shields.io/badge/Flutter-Web%20%7C%20Mobile%20%7C%20Desktop-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-Python%203.11%2B-009688?style=flat-square&logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![Sarvam AI](https://img.shields.io/badge/Sarvam%20AI-STT%20%7C%20LLM%20%7C%20Translate%20%7C%20TTS-7C3AED?style=flat-square)](https://www.sarvam.ai)
[![Supabase](https://img.shields.io/badge/Supabase-Postgres%20%2B%20Auth%20%2B%20RLS-3FCF8E?style=flat-square&logo=supabase&logoColor=white)](https://supabase.com)
[![Neo4j Aura](https://img.shields.io/badge/Neo4j%20Aura-Knowledge%20Graph-008CC1?style=flat-square&logo=neo4j&logoColor=white)](https://neo4j.com/cloud/aura/)

**Your family's health story, in one place — with proof.**

[Live Demo](https://medigraphx.netlify.app) · [Meet MediGraph AI](#-meet-medigraph-ai) · [Workflow](#-from-report-to-answer) · [Architecture](#-architecture) · [Features](#-key-features) · [Quick Start](#-quick-start) · [Team](#-team-hacker-of-hackathon)

</div>

<br />

> **MediGraph helps families organize medical records and understand what is written in them. It does not diagnose, prescribe, or replace a qualified clinician.**

---

## Why MediGraph?

| The Problem | The MediGraph Solution |
| :--- | :--- |
| Medical records live scattered across lab PDFs, handwritten prescriptions, discharge summaries, and hospital bills. | Upload any report once — AI classifies, extracts, normalizes units, and saves structured facts linked to the **exact bounding box** on the original page. |
| Elderly parents and families struggle with jargon, small text, and English-only apps. | **Senior-Friendly Mode** (large/bold/high-contrast text), **English & Hindi** UI, voice Q&A with a speaking AI avatar, and one-tap **Smart Medicine Reminders**. |
| Doctors repeat questions because past trends and conflicting meds are buried. | **Neo4j Aura Knowledge Graph**, longitudinal trend charts, conflict detection, and auto-generated **Doctor Visit Prep** summaries. |

---

## 🤖 Meet MediGraph AI

Instead of a plain text box, MediGraph welcomes users with an articulated **60 FPS 2D AI Avatar** (`CustomPainter` rig in Flutter) that waves, listens, thinks, and speaks with live lip-sync and gestures — making healthcare guidance warm and intuitive for every generation.

<div align="center">

<img src="docs/assets/medigraph_ai_demo.gif" alt="MediGraph AI animated avatar cycling through Wave, Listen, Think, and Speak states" width="280" />

*Animated preview of MediGraph AI cycling through Welcome → Listening → Thinking → Speaking.*

</div>

<br />

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/assets/pose_wave.png" alt="MediGraph AI waving" width="180" /><br />
      <b>👋 Welcome &amp; Wave</b><br />
      <sub>Greets patients warmly and prompts them to upload a report or tap the mic.</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/pose_think.png" alt="MediGraph AI thinking" width="180" /><br />
      <b>🤔 Thinking &amp; Reading</b><br />
      <sub>Checks verified lab facts, document citations, and your health profile via RAG.</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/pose_speak.png" alt="MediGraph AI speaking" width="180" /><br />
      <b>🎙️ Speaking &amp; Explaining</b><br />
      <sub>Animates hands &amp; mouth in sync while Bulbul v4 Flash reads answers in English or Hindi.</sub>
    </td>
  </tr>
</table>

---

## 🔄 From Report to Answer

<div align="center">
<img src="docs/medigraph-workflow.svg" alt="Add a report, Sarvam AI extracts details, you review, data is saved securely, then ask with source citations" width="100%" />
</div>

1. The app sends an uploaded report (PDF, PNG, or JPEG) to the configured FastAPI service.
2. FastAPI asks **Sarvam Document AI** to classify and extract supported fields.
3. You review, correct, and confirm the extracted values before saving.
4. Confirmed records are stored through Supabase with Row Level Security and private storage.
5. Ask questions by text or voice, compare results, or jump straight to the cited source page.
6. An optional **Neo4j Aura** knowledge graph connects profiles, documents, tests, and results.

> **Extraction needs the backend.** `API_BASE_URL` must point to FastAPI. Uploading directly to Supabase Storage without the API saves the file but does not run OCR or create extracted test results.

---

## 🏗 Architecture

```mermaid
flowchart LR
    subgraph Client["Flutter App (Netlify / Mobile / Desktop)"]
        UI["Home, Timeline, Ask, Tasks & Family"]
        Avatar["MediGraph AI Rig (60 FPS)"]
        A11y["Senior Mode + Dark Mode + EN/HI"]
    end

    subgraph API["FastAPI Backend (Render)"]
        Auth["JWT Check (require_profile)"]
        DocAI["Doc AI + Validator + Reminders"]
        RAG["RAG + Insights + Care Finder"]
        Voice["6-Stage Sarvam Voice Pipeline"]
    end

    subgraph Sarvam["Sarvam AI Suite"]
        STT["saaras:v4 (STT)"]
        Router["sarvam-prism (Router)"]
        LLM["sarvam-105b-conversations"]
        TR["mayura:v1 (Translate)"]
        TTS["bulbul:v4-flash (TTS)"]
    end

    subgraph Data["Persistence & Discovery"]
        Supa["Supabase (Postgres + RLS + Storage)"]
        Neo4j["Neo4j Aura (Knowledge Graph)"]
        Maps["Google Maps Search Links"]
    end

    Client -->|"REST + Bearer JWT"| Auth
    Auth --> DocAI
    Auth --> RAG
    Auth --> Voice
    Voice --> STT --> Router --> LLM --> TR --> TTS
    DocAI --> Supa
    RAG --> Supa
    RAG -->|"Real clickable links"| Maps
    Supa <-->|"Sync / Backfill"| Neo4j
```

---

## ✨ Key Features

- **📄 Multi-Document AI Extraction with Proof**
  Classifies and parses `lab_report`, `prescription`, `discharge_summary`, and `bill` uploads. Validates dates, units, and confidence thresholds while overlaying **bounding-box source proof** on the original image or PDF when coordinates are returned.
- **🎙️ 6-Stage Sarvam AI Voice & RAG Pipeline**
  1. `saaras:v4` — Speech-to-Text
  2. `sarvam-prism` — Intent routing & safety checks
  3. Grounded RAG retrieval over verified facts & document text (with Indian lab-test aliases via `src/naming.py`)
  4. `sarvam-105b-conversations` — Evidence-backed answer generation
  5. `mayura:v1` — Translation
  6. `bulbul:v4-flash` — Natural voice reply served via `/audio/{audio_id}`
- **🕸️ Neo4j Aura Knowledge Graph**
  Connects family profiles, uploaded documents, lab tests, and medical facts into an explorable graph (`GET /graph/{profile_id}` and `POST /graph/sync/{profile_id}`), backed by Windows-safe TLS verification (`truststore`) and an optional standalone `graph_service/` microservice.
- **👴 Senior-Friendly Mode & Dark Mode**
  | Setting | Benefit |
  | :--- | :--- |
  | Text size | Standard, large, or extra-large text |
  | Bold text | Easier-to-distinguish interface typography |
  | High contrast | Stronger contrast across text and controls |
  | Senior-Friendly Mode | Applies extra-large text, bold text, and high contrast together |
  | Dark mode | Comfortable darker color theme across every screen |
- **🌏 Language Support**
  The app UI currently lets users switch between **English and Hindi**. The backend includes voice/answer language mappings for English, Hindi, Marathi, Tamil, Telugu, Bengali, Gujarati, Kannada, Malayalam, and Punjabi (not all selectable in the UI yet).
- **💊 Smart Medicine Reminder Prompt**
  When a prescription is extracted, MediGraph detects the prescribed medicines and asks *"Should I add reminders for these?"* — confirming creates tracked reminders in one tap.
- **🏥 Nearby Care & Voice Appointment Reminders**
  Finds nearby doctors, pharmacies, labs, or hospitals using **real clickable Google Maps search links** (no fabricated addresses, phone numbers, or ratings) and turns spoken appointment requests into drafted reminders saved to `medigraph.reminders`.
- **🧬 Health Profile, Family Switcher & Live BMI**
  Manage multiple family members with age, gender, height, weight, blood group, allergies, conditions, insurance details, and emergency contacts — feeding personalized context into AI answers and showing informational BMI when height and weight are provided.
- **📊 Compare Trends, Conflict Detection & Visit Prep**
  Numeric trend comparisons (`delta` and direction), cross-document conflict flagging, structured **Doctor Visit Prep** summaries, and insurance **Claims Checklists**.
- **💬 Hover-to-Info Guidance**
  Interactive `HoverInfo` panels explain metrics, graph nodes, citations, comparison bars, and AI avatar states on hover or tap.

---

## 📁 Project Structure

```text
MediGraph/
├── docs/
│   ├── assets/           # README hero banner, avatar poses & animated GIF
│   ├── medigraph-readme-banner.svg
│   └── medigraph-workflow.svg
├── medigraph/            # Flutter app (web, mobile, desktop)
│   └── lib/
│       ├── core/         # Config, theme, display prefs, EN/HI localization
│       ├── data/         # Supabase & API providers, models
│       ├── features/     # home, onboarding, records, insights, ask, voice, family
│       └── widgets/      # AiAvatar, HoverInfo, MedicineReminderPrompt, ChatActions, ...
├── src/                  # FastAPI backend powered by Sarvam AI
│   ├── api.py            # HTTP routes + Supabase JWT ownership guard
│   ├── doc_ai.py         # Document classification & structured extraction
│   ├── validator.py      # Normalization, confidence gating & bounding boxes
│   ├── qa_voice.py       # Saaras v4 -> Prism -> 105B -> Mayura -> Bulbul pipeline
│   ├── rag.py / naming.py# Evidence retrieval & Indian lab-test aliases
│   ├── insights.py       # Trends, conflict detection & doctor visit prep
│   ├── care_finder.py    # Google Maps care links & appointment reminder extraction
│   ├── reminders.py      # Follow-up & medicine reminder drafting
│   ├── neo4j_sync.py     # Neo4j Aura sync helper (with truststore SSL support)
│   └── db.py             # Supabase persistence, storage & local fallback
├── supabase/             # 9 Postgres migrations, RLS policies, bucket & tests
├── graph_service/        # Optional standalone Neo4j / fixture graph microservice
├── scripts/              # sync_supabase_to_neo4j.py backfill utility
└── tests/                # Backend unit tests
```

---

## 🚀 Quick Start

### 1. Backend API (FastAPI)

```powershell
# PowerShell (use `cp .env.example .env` on macOS/Linux)
Copy-Item .env.example .env
# Fill in SARVAM_API_KEY, SUPABASE_URL, and SUPABASE_SERVICE_ROLE_KEY

python -m pip install -r requirements.txt
python -m uvicorn src.api:app --reload --host 127.0.0.1 --port 8000
```

Open `http://127.0.0.1:8000/health` to confirm the API is running.

### 2. Flutter App (Web, Mobile, or Desktop)

```powershell
cd medigraph
flutter pub get
flutter run -d chrome --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Use `-d edge` for Edge. Android emulators commonly reach the host at `http://10.0.2.2:8000`.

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
flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your_publishable_key `
  --dart-define=USE_MOCK=false `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

</details>

For more details, see [medigraph/SUPABASE_SETUP.md](medigraph/SUPABASE_SETUP.md) and [medigraph/supabase.runtime.example.json](medigraph/supabase.runtime.example.json).

### 3. Neo4j Aura Knowledge Graph & Backfill (Optional)

Add `NEO4J_URI`, `NEO4J_USERNAME`, `NEO4J_PASSWORD`, and `NEO4J_DATABASE` to `.env`, then sync existing Supabase records into Neo4j:

```powershell
python scripts/sync_supabase_to_neo4j.py
```

For local Docker Neo4j, use `docker-compose.neo4j.yml`. For the standalone microservice, see [graph_service/README.md](graph_service/README.md) and launch Flutter with:

```powershell
flutter run --dart-define=GRAPH_API_BASE_URL=http://127.0.0.1:8001
```

### Environment Variables

See [.env.example](.env.example) for the complete template. Never commit real keys or `.env`.

| Variable | Required | Purpose |
| :--- | :---: | :--- |
| `SARVAM_API_KEY` | Yes | Sarvam AI OCR, Q&A, translation, and voice synthesis |
| `SUPABASE_URL` | Yes | Supabase project URL for DB, storage, and JWT checks |
| `SUPABASE_SERVICE_ROLE_KEY` | Yes | Backend Supabase access (server-side only) |
| `CORS_ORIGINS` | No | Comma-separated allowed browser origins (defaults to `*` when unset for deployed web clients) |
| `NEO4J_URI` / `NEO4J_USERNAME` / `NEO4J_PASSWORD` / `NEO4J_DATABASE` | No | Enables live Neo4j Aura knowledge graph sync & queries |
| `GRAPH_SYNC_TOKEN` | No | Optional shared secret for `graph_service` write endpoints |

---

## 🔌 API Endpoints

### Main FastAPI Service (`src/api.py`)

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/health` | Health & service readiness check |
| `GET` | `/audio/{audio_id}` | Stream generated Bulbul v4 Flash TTS audio |
| `POST` | `/documents/upload` | Upload & process a medical PDF or image |
| `GET` | `/jobs/{job_id}` | Poll document extraction job status & facts |
| `GET` | `/timeline/{profile_id}` | Fetch structured facts & documents timeline |
| `POST` | `/facts/confirm` | Confirm or edit extracted medical facts |
| `GET` | `/compare/{profile_id}/{test}` | Compare lab values across time (`delta` & trend) |
| `POST` | `/qa/ask` | Voice or text Q&A with RAG, Maps links & TTS |
| `GET` | `/chat/{profile_id}` | Retrieve persisted conversation history |
| `POST` | `/reminders/confirm` | Confirm drafted medicine/appointment reminders |
| `GET` | `/graph/{profile_id}` | Fetch knowledge graph nodes & edges |
| `POST` | `/graph/sync/{profile_id}` | Sync a profile's records into Neo4j |
| `POST` | `/visit-prep/{profile_id}` | Generate doctor visit prep summary |

### Optional Graph Microservice (`graph_service/medigraph_graph/main.py`)

`GET /health` · `GET /graph/{profile_id}` · `GET /graph/{profile_id}/test/{test_name}` · `POST /graph/sync` · `DELETE /graph/documents/{doc_id}`

---

## 🗄 Supabase Migrations

See [supabase/README.md](supabase/README.md) for schema notes and RLS details.

| # | Migration | What It Adds |
| :---: | :--- | :--- |
| 1 | `20261227120000_workspaces_profiles.sql` | `medigraph.workspaces` & `medigraph.profiles` |
| 2 | `20261227120100_documents_facts.sql` | `medigraph.documents` & `medigraph.medical_facts` |
| 3 | `20261227120200_followups_details.sql` | `medigraph.reminders` & `medigraph.profile_details` |
| 4 | `20261227120300_claims.sql` | `claims`, `claim_items` & `claim_documents` |
| 5 | `20261227120400_indexes.sql` | Performance indexes |
| 6 | `20261227120500_workspace_ownership_rls_storage.sql` | Workspace ownership, RLS policies & private bucket |
| 7 | `20261229120000_document_text.sql` | `parsed_text` column for grounded RAG |
| 8 | `20261229130000_chat_messages.sql` | `medigraph.chat_messages` conversation memory |
| 9 | `20261229150000_profile_health_details.sql` | `age`, `gender`, `height_cm`, `weight_kg`, `blood_group`, `allergies`, `conditions` |

---

## 🧪 Running Tests

```powershell
# Backend unit tests
python -m unittest discover -s tests -v

# Optional Neo4j graph microservice tests
pytest graph_service/tests/test_graph.py

# Flutter widget & feature tests
cd medigraph
dart format .
flutter analyze
flutter test
```

---

## 🔐 Privacy &amp; Safe Use

- Medical records are sensitive personal data — keep `.env` and Supabase service-role keys strictly server-side.
- AI extraction can miss or misread text; always review values before confirming them.
- Verify Supabase Row Level Security (RLS), storage policies, and OAuth redirect URLs before deployment.
- See [the web deployment workflow](.github/workflows/deploy-web.yml) for automated Netlify builds.

---

## 👥 Team `Hacker of Hackathon`

Built with ❤️ for accessible, verifiable family healthcare by **Team Hacker of Hackathon**:

| Member | GitHub |
| :--- | :--- |
| **Adwit Tiwari** | [@Adwit-webdev](https://github.com/Adwit-webdev) |
| **Aashima** | [@aashima2310](https://github.com/aashima2310) |
| **Shrawan** | [@shrawanprajapati](https://github.com/shrawanprajapati) |
| **Shrawani Adbalbar** | — |

---

<div align="center">

<sub><b>One family workspace. Clearer records. Sources you can check.</b><br />
MediGraph organizes personal medical records and provides evidence-linked summaries — it does not provide medical diagnoses or replace licensed clinicians. Nearby care suggestions open real Google Maps search links, and appointment requests create reminders rather than booking directly with hospitals.</sub>

</div>

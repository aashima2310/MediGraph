# MediGraph

Personal & family medical record organizer built with **Flutter**, **Supabase**, **FastAPI**, **Sarvam AI**, and an optional **Neo4j** graph service.

## Structure

- `medigraph/` — Flutter app (mobile, web, desktop) with Supabase OAuth, document upload & review, source proof previews with bounding-box overlays, timeline, conflict review, comparison charts, reminders, doctor visit prep, family profiles, claims checklist, voice Q&A, and English/Hindi UI.
- `src/` — FastAPI ML backend powered by Sarvam AI:
  - `api.py` — HTTP API with Supabase JWT ownership checks (`require_profile`)
  - `doc_ai.py` / `schemas.py` — Classify, parse, and extract `lab_report`, `prescription`, `discharge_summary`, and `bill`
  - `validator.py` — Normalize dates, units, values, confidence gating, and bounding boxes
  - `reminders.py` — Turn extracted follow-up instructions into unconfirmed reminders
  - `rag.py` / `naming.py` — Keyword-ranked note retrieval, Indian lab-test aliases, and readable citations
  - `insights.py` — Test comparison (delta/trend), conflict detection, and doctor visit prep
  - `qa_voice.py` — Saaras v4 STT → Sarvam Prism router → Sarvam-105B answers → Mayura v1 translation → Bulbul v4 Flash TTS
  - `db.py` — Supabase persistence, storage upload, chat history, and in-memory fallback for local demos
- `supabase/` — PostgreSQL migrations, RLS policies, private storage bucket, seed, and data-model tests
- `graph_service/` — Optional FastAPI graph microservice (`FixtureGraphRepository` and `Neo4jGraphRepository`)

## Backend Setup

```bash
cp .env.example .env
# Fill in SARVAM_API_KEY, SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY

pip install -r requirements.txt
uvicorn src.api:app --reload --port 8000
```

## Flutter Setup

```bash
cd medigraph
flutter pub get
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

For mock demo mode without a backend:

```bash
flutter run --dart-define=USE_MOCK=true
```

## Graph Service (Optional)

See [graph_service/README.md](graph_service/README.md). Launch with:

```bash
flutter run --dart-define=GRAPH_API_BASE_URL=http://127.0.0.1:8001
```

## Tests

```bash
python -m unittest discover -s tests -v
```

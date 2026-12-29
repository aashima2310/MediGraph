# MediGraph Graph Service (Neo4j)

Serves the four-column medical knowledge graph (`Patient → Document → Result → Test`) backed by **Neo4j** (or the mock fixture when Neo4j env vars are unset).

## Graph Schema

```cypher
(:Profile {id, name})
  -[:HAS_DOCUMENT]-> (:Document {id, title, date, profile_id})
  -[:HAS_RESULT]->   (:Result   {key, id, profile_id, type, name, value, unit, ref_range, date, doc_id, page, box, confidence, status})
  -[:MEASURES]->     (:Test     {key, name})
```

## Run with Neo4j

### Option A: Neo4j Aura Free (recommended — no Docker needed)
1. Create a free database at https://neo4j.com/cloud/platform/aura-graph-database/.
2. Put `NEO4J_URI`, `NEO4J_USERNAME`, `NEO4J_PASSWORD`, and `NEO4J_DATABASE` in `.env` at the repo root.

### Option B: Local Docker
```bash
docker compose -f docker-compose.neo4j.yml up -d
```
Then set in `.env`:
```env
NEO4J_URI=bolt://localhost:7687
NEO4J_USERNAME=neo4j
NEO4J_PASSWORD=medigraph123
NEO4J_DATABASE=neo4j
```
Open Neo4j Browser at `http://localhost:7474`.

## Start the Service

From `graph_service/`:
```bash
python -m pip install -r requirements.txt
python -m uvicorn medigraph_graph.main:app --host 127.0.0.1 --port 8001
```

## Backfill Existing Supabase Records

From the repo root:
```bash
python scripts/sync_supabase_to_neo4j.py
```

New uploads and confirmed facts on the main FastAPI server (`src/api.py`) also sync automatically to Neo4j when `NEO4J_*` env vars are set.

## Endpoints

| Method | Path | Description |
| --- | --- | --- |
| `GET` | `/health` | Health + active backend (`neo4j` or `fixture`) |
| `GET` | `/graph/{profile_id}` | Four-column graph nodes & edges with `relation` labels |
| `GET` | `/graph/{profile_id}/test/{test_name}` | Chronological history for one test |
| `POST` | `/graph/sync` | Idempotently sync `{profile_id, profile_name, documents, facts}` (optional `X-Sync-Token`) |
| `DELETE` | `/graph/documents/{doc_id}` | Delete a document and its result nodes (optional `X-Sync-Token`) |

## Flutter

The Flutter graph screen uses `GRAPH_API_BASE_URL` if set, otherwise `API_BASE_URL`, otherwise the local in-app graph:
```bash
flutter run --dart-define=GRAPH_API_BASE_URL=http://127.0.0.1:8001
```

## Tests

From `graph_service/`:
```bash
python -m pytest
```

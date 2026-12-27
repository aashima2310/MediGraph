# MediGraph graph service

The service returns graph nodes and edges for the Flutter graph screen.
The default application reads the fictional Flutter fixture.

## Local demo

From `graph_service/`:

```text
python -m pip install -r requirements.txt
python -m uvicorn medigraph_graph.main:app --host 127.0.0.1 --port 8000
```

The demo endpoints are `GET /health` and `GET /graph/{profile_id}`.
For the Flutter desktop demo, set the graph URL at launch from `medigraph/`.

```text
flutter run --dart-define=GRAPH_API_BASE_URL=http://127.0.0.1:8000
```

When the URL is omitted, the graph is built from the existing Flutter records.
Mobile emulators and physical devices have different host addresses.

## Neo4j repository

`create_neo4j_app(driver, database)` accepts an existing Neo4j Python driver.
It reads `Profile` nodes connected by `HAS_DOCUMENT` to `Document` nodes,
then by `HAS_RESULT` to `Result` nodes. Profile nodes have `id` and `name`,
documents have `title`, and result properties use the Flutter
`MedicalFact` JSON fields, including `profile_id` and `doc_id`.
The supplied driver is owned and closed by the caller.

The default app uses fixtures. A running Neo4j instance has not been connected
or tested by this project. Graph population and synchronization with Supabase
remain separate integration work.

## Tests

From `graph_service/`, run `python -m pytest`. Tests cover the demo API,
graph construction and repository calls using a test driver.

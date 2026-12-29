import os
from pathlib import Path
from unittest.mock import patch

from fastapi.testclient import TestClient

from medigraph_graph.graph import build_graph, normalize_fact
from medigraph_graph.main import create_app, create_app_from_env, create_neo4j_app
from medigraph_graph.repositories import FixtureGraphRepository, Neo4jGraphRepository


def test_fixture_graph_and_missing_profile():
    fixture = Path(__file__).resolve().parents[2] / "medigraph/assets/mock/family.json"
    fixture_app = create_app(FixtureGraphRepository(fixture), backend="fixture")
    with TestClient(fixture_app) as client:
        assert client.get("/health").json() == {"status": "ok", "backend": "fixture"}
        response = client.get("/graph/p1")
        assert response.status_code == 200
        graph = response.json()
        assert len([n for n in graph["nodes"] if n["kind"] == "Result"]) == 3
        assert len([n for n in graph["nodes"] if n["kind"] == "Test"]) == 2
        ids = {n["id"] for n in graph["nodes"]}
        assert all(e["source"] in ids and e["target"] in ids for e in graph["edges"])
        assert {e["relation"] for e in graph["edges"]} == {
            "HAS_DOCUMENT",
            "HAS_RESULT",
            "MEASURES",
        }
        assert client.get("/graph/unknown").status_code == 404
        assert client.get("/graph/p2").json()["edges"] == []
        # Sync/delete return 501 on read-only fixture backend.
        assert client.post("/graph/sync", json={"profile_id": "p1"}).status_code == 501
        assert client.delete("/graph/documents/d1").status_code == 501


def test_graph_ignores_records_from_other_profiles():
    graph = build_graph(
        {"id": "p1", "name": "Demo"},
        [{"fact": {"profile_id": "p2", "name": "Hb"}, "document_title": "Other"}],
    )
    assert len(graph["nodes"]) == 1
    assert graph["edges"] == []


def test_normalize_fact_defaults_nulls():
    fact = normalize_fact(
        {"profile_id": "p1", "doc_id": "d1", "name": "Hb", "value": 13.2, "box": None, "page": None}
    )
    assert fact["value"] == "13.2"
    assert fact["box"] == []
    assert fact["page"] == 1
    assert fact["confidence"] == 0.0
    assert fact["unit"] == ""


class FakeSession:
    def __init__(self):
        self.calls = []

    def __enter__(self):
        return self

    def __exit__(self, *args):
        pass

    def run(self, query, **parameters):
        self.calls.append((query, parameters))
        if "HAS_RESULT" in query:
            return [
                {
                    "fact": {
                        "id": "r1",
                        "profile_id": "p1",
                        "doc_id": "d1",
                        "type": "lab",
                        "name": "Hemoglobin",
                        "value": "13.2",
                        "unit": "g/dL",
                        "date": "2026-10-01",
                    },
                    "document_title": "Report",
                }
            ]
        return self

    def single(self):
        return {"id": "p1", "name": "Demo"}


class FakeDriver:
    def __init__(self):
        self.current = FakeSession()

    def session(self, **kwargs):
        return self.current


def test_neo4j_repository_reads_and_syncs():
    driver = FakeDriver()
    repo = Neo4jGraphRepository(driver)

    repo.ensure_constraints()
    assert any("CREATE CONSTRAINT" in q for q, _ in driver.current.calls)

    assert repo.profile("p1") == {"id": "p1", "name": "Demo"}
    assert repo.records("p1")[0]["document_title"] == "Report"

    counts = repo.sync_profile_snapshot(
        profile_id="p1",
        profile_name="Demo",
        documents=[{"doc_id": "d1", "title": "Oct Lab", "date": "2026-10-01"}],
        facts=[
            {
                "id": "r1",
                "profile_id": "p1",
                "doc_id": "d1",
                "name": "Hemoglobin",
                "value": "13.2",
                "unit": "g/dL",
                "date": "2026-10-01",
            }
        ],
    )
    assert counts == {"documents": 1, "facts": 1}
    assert any("MERGE (t:Test" in q for q, _ in driver.current.calls)

    hist = repo.test_history("p1", "Hemoglobin")
    assert len(hist) == 1
    assert hist[0]["document_title"] == "Report"

    repo.delete_document("d1")
    assert any("DETACH DELETE" in q for q, _ in driver.current.calls)


def test_neo4j_api_endpoints_and_sync_token():
    driver = FakeDriver()
    neo_app = create_neo4j_app(driver)
    with TestClient(neo_app) as client:
        assert client.get("/health").json() == {"status": "ok", "backend": "neo4j"}
        with patch.dict(os.environ, {"GRAPH_SYNC_TOKEN": "secret"}):
            assert client.post("/graph/sync", json={"profile_id": "p1"}).status_code == 401
            ok = client.post(
                "/graph/sync",
                headers={"X-Sync-Token": "secret"},
                json={
                    "profile_id": "p1",
                    "profile_name": "Demo",
                    "documents": [{"doc_id": "d1", "title": "Lab"}],
                    "facts": [{"id": "r1", "doc_id": "d1", "name": "Hb", "value": "13"}],
                },
            )
            assert ok.status_code == 200
            assert ok.json()["status"] == "synced"
            assert (
                client.delete("/graph/documents/d1", headers={"X-Sync-Token": "secret"}).status_code
                == 200
            )
        hist = client.get("/graph/p1/test/Hemoglobin")
        assert hist.status_code == 200
        assert len(hist.json()["history"]) == 1


def test_create_app_from_env_falls_back_to_fixture():
    with patch.dict(os.environ, {"NEO4J_URI": "", "NEO4J_USERNAME": "", "NEO4J_PASSWORD": ""}):
        fallback_app = create_app_from_env()
        with TestClient(fallback_app) as client:
            assert client.get("/health").json()["backend"] == "fixture"

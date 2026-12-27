from fastapi.testclient import TestClient

from medigraph_graph.graph import build_graph
from medigraph_graph.main import app
from medigraph_graph.repositories import Neo4jGraphRepository


def test_fixture_graph_and_missing_profile():
    with TestClient(app) as client:
        assert client.get("/health").json() == {"status": "ok"}
        response = client.get("/graph/p1")
        assert response.status_code == 200
        graph = response.json()
        assert len([n for n in graph["nodes"] if n["kind"] == "Result"]) == 3
        assert len([n for n in graph["nodes"] if n["kind"] == "Test"]) == 2
        ids = {n["id"] for n in graph["nodes"]}
        assert all(e["source"] in ids and e["target"] in ids for e in graph["edges"])
        assert client.get("/graph/unknown").status_code == 404
        assert client.get("/graph/p2").json()["edges"] == []


def test_graph_ignores_records_from_other_profiles():
    graph = build_graph(
        {"id": "p1", "name": "Demo"},
        [{"fact": {"profile_id": "p2"}, "document_title": "Other"}],
    )
    assert len(graph["nodes"]) == 1
    assert graph["edges"] == []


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
            return [{"fact": {"doc_id": "d1"}, "document_title": "Report"}]
        return self

    def single(self):
        return {"id": "p1", "name": "Demo"}


class FakeDriver:
    def __init__(self):
        self.current = FakeSession()

    def session(self, **kwargs):
        return self.current


def test_neo4j_repository_reads_profile_and_records():
    driver = FakeDriver()
    repository = Neo4jGraphRepository(driver)
    assert repository.profile("p1") == {"id": "p1", "name": "Demo"}
    assert repository.records("p1")[0]["document_title"] == "Report"
    assert all(params == {"id": "p1"} for _, params in driver.current.calls)

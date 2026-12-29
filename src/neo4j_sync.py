"""Optional Neo4j sync adapter used by the main FastAPI API.

Reuses graph_service's Neo4jGraphRepository and build_graph so both services
share one Cypher schema:
    (:Profile)-[:HAS_DOCUMENT]->(:Document)-[:HAS_RESULT]->(:Result)-[:MEASURES]->(:Test)
"""

import os
from pathlib import Path
import sys
from typing import Any

from dotenv import load_dotenv

load_dotenv()

_GRAPH_SERVICE_DIR = str(Path(__file__).resolve().parents[1] / "graph_service")
if _GRAPH_SERVICE_DIR not in sys.path:
    sys.path.insert(0, _GRAPH_SERVICE_DIR)

from medigraph_graph.graph import build_graph  # noqa: E402
from medigraph_graph.repositories import Neo4jGraphRepository  # noqa: E402

_driver: Any = None
_repo: Neo4jGraphRepository | None = None
_constraints_ready = False


def neo4j_configured() -> bool:
    uri = os.environ.get("NEO4J_URI", "").strip()
    user = (
        os.environ.get("NEO4J_USERNAME") or os.environ.get("NEO4J_USER") or ""
    ).strip()
    password = os.environ.get("NEO4J_PASSWORD", "").strip()
    return bool(uri and user and password)


def get_graph_repo() -> Neo4jGraphRepository | None:
    global _driver, _repo, _constraints_ready
    if _repo is not None:
        return _repo
    if not neo4j_configured():
        return None
    try:
        import truststore

        truststore.inject_into_ssl()
    except ImportError:
        pass
    from neo4j import GraphDatabase

    uri = os.environ["NEO4J_URI"].strip()
    user = (
        os.environ.get("NEO4J_USERNAME") or os.environ.get("NEO4J_USER") or ""
    ).strip()
    password = os.environ["NEO4J_PASSWORD"].strip()
    database = os.environ.get("NEO4J_DATABASE", "").strip() or None
    _driver = GraphDatabase.driver(uri, auth=(user, password))
    _repo = Neo4jGraphRepository(_driver, database=database)
    if not _constraints_ready:
        _repo.ensure_constraints()
        _constraints_ready = True
    return _repo


def sync_document_and_facts(
    *,
    profile_id: str,
    profile_name: str,
    doc_id: str,
    document_title: str,
    document_date: str | None,
    facts: list[dict[str, Any]],
) -> bool:
    repo = get_graph_repo()
    if repo is None:
        return False
    repo.upsert_document_and_facts(
        profile_id=profile_id,
        profile_name=profile_name,
        doc_id=doc_id,
        document_title=document_title,
        document_date=document_date,
        facts=facts,
    )
    return True


def sync_confirmed_facts(facts: list[dict[str, Any]]) -> bool:
    repo = get_graph_repo()
    if repo is None:
        return False
    repo.confirm_facts(facts)
    return True


def sync_profile_snapshot(
    *,
    profile_id: str,
    profile_name: str,
    documents: list[dict[str, Any]],
    facts: list[dict[str, Any]],
) -> dict[str, Any] | None:
    repo = get_graph_repo()
    if repo is None:
        return None
    return repo.sync_profile_snapshot(
        profile_id=profile_id,
        profile_name=profile_name,
        documents=documents,
        facts=facts,
    )


def delete_document(doc_id: str) -> bool:
    repo = get_graph_repo()
    if repo is None:
        return False
    repo.delete_document(doc_id)
    return True


def get_profile_graph(
    *,
    profile_id: str,
    profile_name: str,
    documents: list[dict[str, Any]],
    facts: list[dict[str, Any]],
) -> tuple[str, dict[str, Any]]:
    """Return (backend_name, graph_json) using Neo4j when configured, else records."""
    repo = get_graph_repo()
    if repo is not None:
        profile = repo.profile(profile_id)
        if profile is None:
            # Lazily populate empty/unsynced profiles from the relational source.
            repo.sync_profile_snapshot(
                profile_id=profile_id,
                profile_name=profile_name,
                documents=documents,
                facts=facts,
            )
            profile = {"id": profile_id, "name": profile_name}
        return "neo4j", build_graph(profile, repo.records(profile_id))

    doc_titles = {
        str(d.get("doc_id") or d.get("id") or ""): str(
            d.get("title") or d.get("filename") or "Document"
        )
        for d in documents
    }
    records = [
        {
            "fact": f,
            "document_title": doc_titles.get(
                str(f.get("doc_id") or ""), f"Document {f.get('doc_id') or ''}"
            ),
        }
        for f in facts
    ]
    return "supabase", build_graph({"id": profile_id, "name": profile_name}, records)

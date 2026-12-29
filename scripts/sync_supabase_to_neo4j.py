"""Backfill all Supabase profiles, documents, and medical facts into Neo4j.

Usage:
    python scripts/sync_supabase_to_neo4j.py
"""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from src.db import _table, get_documents, get_facts, get_supabase  # noqa: E402
from src.neo4j_sync import get_graph_repo, neo4j_configured  # noqa: E402


def main() -> int:
    if get_supabase() is None:
        print("SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY must be set.")
        return 1
    if not neo4j_configured():
        print("NEO4J_URI, NEO4J_USERNAME, and NEO4J_PASSWORD must be set.")
        return 1

    repo = get_graph_repo()
    if repo is None:
        print("Failed to initialize Neo4j repository.")
        return 1

    profiles = (_table("profiles").select("id,name").execute().data) or []
    total_docs = 0
    total_facts = 0
    for profile in profiles:
        pid = str(profile["id"])
        name = str(profile.get("name") or pid)
        docs = get_documents(pid)
        facts = get_facts(pid)
        counts = repo.sync_profile_snapshot(
            profile_id=pid,
            profile_name=name,
            documents=docs,
            facts=facts,
        )
        total_docs += counts["documents"]
        total_facts += counts["facts"]
        print(f"Synced {name} ({pid}): {counts['documents']} docs, {counts['facts']} facts")

    print(f"Done. Profiles={len(profiles)}, Docs={total_docs}, Facts={total_facts}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

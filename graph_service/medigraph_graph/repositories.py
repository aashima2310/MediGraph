import json
from pathlib import Path
from typing import Any


class FixtureGraphRepository:
    def __init__(self, fixture: Path):
        self.data = json.loads(fixture.read_text(encoding="utf-8"))

    def records(self, profile_id: str) -> list[dict[str, Any]]:
        titles = {d["id"]: d["title"] for d in self.data["documents"]}
        return [
            {"fact": fact, "document_title": titles.get(fact["doc_id"], fact["doc_id"])}
            for fact in self.data["facts"]
            if fact["profile_id"] == profile_id
        ]

    def profile(self, profile_id: str) -> dict[str, str] | None:
        return next((p for p in self.data["profiles"] if p["id"] == profile_id), None)


class Neo4jGraphRepository:
    """Read graph records using an externally supplied Neo4j driver."""

    def __init__(self, driver: Any, database: str | None = None):
        self.driver = driver
        self.database = database

    def profile(self, profile_id: str) -> dict[str, str] | None:
        with self.driver.session(database=self.database) as session:
            row = session.run(
                "MATCH (p:Profile {id: $id}) RETURN p.id AS id, p.name AS name",
                id=profile_id,
            ).single()
            return dict(row) if row else None

    def records(self, profile_id: str) -> list[dict[str, Any]]:
        query = """
        MATCH (p:Profile {id: $id})-[:HAS_DOCUMENT]->(d:Document)
              -[:HAS_RESULT]->(r:Result)
        RETURN properties(r) AS fact, d.title AS document_title
        ORDER BY r.date DESC, d.id
        """
        with self.driver.session(database=self.database) as session:
            return [dict(row) for row in session.run(query, id=profile_id)]

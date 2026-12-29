import json
from pathlib import Path
from typing import Any

from .graph import normalize_fact


def _result_key(fact: dict[str, Any]) -> str:
    fact_id = str(fact.get("id") or "").strip()
    if fact_id:
        return fact_id
    return "|".join(
        [
            str(fact.get("profile_id") or ""),
            str(fact.get("doc_id") or ""),
            str(fact.get("name") or "").strip().lower(),
            str(fact.get("date") or "1900-01-01"),
            str(fact.get("page") or 1),
        ]
    )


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

    def test_history(self, profile_id: str, test_name: str) -> list[dict[str, Any]]:
        wanted = test_name.strip().lower()
        rows = [
            {
                **normalize_fact(r["fact"]),
                "document_title": r["document_title"],
            }
            for r in self.records(profile_id)
            if str(r["fact"].get("name") or "").strip().lower() == wanted
        ]
        rows.sort(key=lambda r: r.get("date") or "")
        return rows


class Neo4jGraphRepository:
    """Read and sync MediGraph knowledge graphs using a Neo4j driver."""

    def __init__(self, driver: Any, database: str | None = None):
        self.driver = driver
        self.database = database

    def ensure_constraints(self) -> None:
        statements = [
            "CREATE CONSTRAINT profile_id_unique IF NOT EXISTS FOR (p:Profile) REQUIRE p.id IS UNIQUE",
            "CREATE CONSTRAINT document_id_unique IF NOT EXISTS FOR (d:Document) REQUIRE d.id IS UNIQUE",
            "CREATE CONSTRAINT result_key_unique IF NOT EXISTS FOR (r:Result) REQUIRE r.key IS UNIQUE",
            "CREATE CONSTRAINT test_key_unique IF NOT EXISTS FOR (t:Test) REQUIRE t.key IS UNIQUE",
            "CREATE INDEX result_profile_idx IF NOT EXISTS FOR (r:Result) ON (r.profile_id)",
            "CREATE INDEX result_date_idx IF NOT EXISTS FOR (r:Result) ON (r.date)",
        ]
        with self.driver.session(database=self.database) as session:
            for stmt in statements:
                session.run(stmt)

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

    def test_history(self, profile_id: str, test_name: str) -> list[dict[str, Any]]:
        query = """
        MATCH (p:Profile {id: $id})-[:HAS_DOCUMENT]->(d:Document)
              -[:HAS_RESULT]->(r:Result)-[:MEASURES]->(t:Test {key: $test_key})
        RETURN properties(r) AS fact, d.title AS document_title
        ORDER BY r.date ASC, d.id
        """
        with self.driver.session(database=self.database) as session:
            rows = list(
                session.run(query, id=profile_id, test_key=test_name.strip().lower())
            )
        return [
            {
                **normalize_fact(row["fact"]),
                "document_title": row.get("document_title") or "",
            }
            for row in rows
        ]

    def upsert_profile(self, profile_id: str, name: str) -> None:
        with self.driver.session(database=self.database) as session:
            session.run(
                """
                MERGE (p:Profile {id: $id})
                SET p.name = $name
                """,
                id=profile_id,
                name=name or profile_id,
            )

    def upsert_document_and_facts(
        self,
        *,
        profile_id: str,
        profile_name: str | None = None,
        doc_id: str,
        document_title: str,
        document_date: str | None = None,
        facts: list[dict[str, Any]],
    ) -> int:
        normalized_rows = []
        for raw in facts:
            fact = normalize_fact({**raw, "profile_id": profile_id, "doc_id": doc_id})
            if not fact["name"]:
                continue
            normalized_rows.append(
                {
                    "key": _result_key(fact),
                    "test_key": fact["name"].strip().lower(),
                    "test_name": fact["name"].strip(),
                    "props": {
                        **fact,
                        "key": _result_key(fact),
                    },
                }
            )

        with self.driver.session(database=self.database) as session:
            session.run(
                """
                MERGE (p:Profile {id: $profile_id})
                ON CREATE SET p.name = $profile_name
                SET p.name = coalesce($explicit_name, p.name)
                MERGE (d:Document {id: $doc_id})
                SET d.title = $title,
                    d.date = coalesce($doc_date, d.date),
                    d.profile_id = $profile_id
                MERGE (p)-[:HAS_DOCUMENT]->(d)
                """,
                profile_id=profile_id,
                profile_name=profile_name or "Self",
                explicit_name=profile_name,
                doc_id=doc_id,
                title=document_title or f"Document {doc_id}",
                doc_date=document_date,
            )
            if normalized_rows:
                session.run(
                    """
                    MATCH (d:Document {id: $doc_id})
                    UNWIND $rows AS row
                    MERGE (r:Result {key: row.key})
                    SET r = row.props
                    MERGE (d)-[:HAS_RESULT]->(r)
                    MERGE (t:Test {key: row.test_key})
                    ON CREATE SET t.name = row.test_name
                    MERGE (r)-[:MEASURES]->(t)
                    """,
                    doc_id=doc_id,
                    rows=normalized_rows,
                )
        return len(normalized_rows)

    def confirm_facts(self, facts: list[dict[str, Any]]) -> int:
        grouped: dict[tuple[str, str], list[dict[str, Any]]] = {}
        for fact in facts:
            pid = str(fact.get("profile_id") or "").strip()
            did = str(fact.get("doc_id") or fact.get("document_id") or "").strip()
            if not pid or not did:
                continue
            grouped.setdefault((pid, did), []).append({**fact, "status": "confirmed"})

        total = 0
        for (pid, did), doc_facts in grouped.items():
            total += self.upsert_document_and_facts(
                profile_id=pid,
                doc_id=did,
                document_title=str(doc_facts[0].get("document_title") or f"Document {did}"),
                facts=doc_facts,
            )
        return total

    def delete_document(self, doc_id: str) -> None:
        with self.driver.session(database=self.database) as session:
            session.run(
                """
                MATCH (d:Document {id: $doc_id})
                OPTIONAL MATCH (d)-[:HAS_RESULT]->(r:Result)
                DETACH DELETE r, d
                """,
                doc_id=doc_id,
            )

    def sync_profile_snapshot(
        self,
        *,
        profile_id: str,
        profile_name: str,
        documents: list[dict[str, Any]],
        facts: list[dict[str, Any]],
    ) -> dict[str, int]:
        self.upsert_profile(profile_id, profile_name)
        by_doc: dict[str, list[dict[str, Any]]] = {}
        for fact in facts:
            did = str(fact.get("doc_id") or fact.get("document_id") or "").strip()
            if did:
                by_doc.setdefault(did, []).append(fact)

        doc_meta = {
            str(d.get("doc_id") or d.get("id") or ""): d
            for d in documents
            if d.get("doc_id") or d.get("id")
        }
        all_doc_ids = set(doc_meta) | set(by_doc)
        total_facts = 0
        for doc_id in all_doc_ids:
            meta = doc_meta.get(doc_id, {})
            total_facts += self.upsert_document_and_facts(
                profile_id=profile_id,
                profile_name=profile_name,
                doc_id=doc_id,
                document_title=str(
                    meta.get("title") or meta.get("filename") or f"Document {doc_id}"
                ),
                document_date=str(meta.get("date") or meta.get("document_date") or "") or None,
                facts=by_doc.get(doc_id, []),
            )
        return {"documents": len(all_doc_ids), "facts": total_facts}

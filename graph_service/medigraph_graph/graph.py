from typing import Any, Protocol


class GraphRepository(Protocol):
    def records(self, profile_id: str) -> list[dict[str, Any]]: ...


def build_graph(profile: dict[str, str], records: list[dict[str, Any]]) -> dict:
    """Build the same four-column graph for fixture and Neo4j records."""
    nodes = [
        {"id": "profile:" + profile["id"], "label": profile["name"],
         "kind": "Patient", "column": 0, "fact": None}
    ]
    edges = []
    documents: dict[str, str] = {}
    tests: dict[str, str] = {}
    for index, record in enumerate(records):
        fact = record["fact"]
        if fact["profile_id"] != profile["id"]:
            continue
        doc_id = fact["doc_id"]
        if doc_id not in documents:
            node_id = "document:" + doc_id
            documents[doc_id] = node_id
            nodes.append({"id": node_id, "label": record["document_title"],
                          "kind": "Document", "column": 1, "fact": fact})
            edges.append({"source": nodes[0]["id"], "target": node_id})
        test_key = fact["name"].strip().lower()
        if test_key not in tests:
            node_id = "test:" + test_key
            tests[test_key] = node_id
            nodes.append({"id": node_id, "label": fact["name"], "kind": "Test",
                          "column": 3, "fact": fact})
        result_id = f"result:{index}"
        nodes.append({"id": result_id,
                      "label": f'{fact["name"]}: {fact["value"]} {fact["unit"]}'.strip(),
                      "kind": "Result", "column": 2, "fact": fact})
        edges.append({"source": documents[doc_id], "target": result_id})
        edges.append({"source": result_id, "target": tests[test_key]})
    return {"nodes": nodes, "edges": edges}

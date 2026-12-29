from typing import Any


def normalize_fact(fact: dict[str, Any]) -> dict[str, Any]:
    """Ensure graph fact payloads match Flutter's MedicalFact.fromJson contract."""
    raw_box = fact.get("box")
    box = [float(v) for v in raw_box] if isinstance(raw_box, list) else []
    page_raw = fact.get("page")
    try:
        page = max(1, int(page_raw)) if page_raw is not None else 1
    except (TypeError, ValueError):
        page = 1
    conf_raw = fact.get("confidence")
    try:
        confidence = float(conf_raw) if conf_raw is not None else 0.0
    except (TypeError, ValueError):
        confidence = 0.0

    return {
        **({"id": str(fact["id"])} if fact.get("id") else {}),
        "profile_id": str(fact.get("profile_id") or ""),
        "type": str(fact.get("type") or "lab"),
        "name": str(fact.get("name") or ""),
        "value": "" if fact.get("value") is None else str(fact["value"]),
        "unit": str(fact.get("unit") or ""),
        "ref_range": str(fact.get("ref_range") or ""),
        "date": str(fact.get("date") or "1900-01-01"),
        "doc_id": str(fact.get("doc_id") or ""),
        "page": page,
        "box": box,
        "confidence": confidence,
        "status": str(fact.get("status") or "auto_extracted"),
    }


def build_graph(profile: dict[str, str], records: list[dict[str, Any]]) -> dict:
    """Build the four-column knowledge graph for fixture and Neo4j records."""
    nodes = [
        {
            "id": "profile:" + profile["id"],
            "label": profile["name"],
            "kind": "Patient",
            "column": 0,
            "fact": None,
        }
    ]
    edges = []
    documents: dict[str, str] = {}
    tests: dict[str, str] = {}
    for index, record in enumerate(records):
        fact = normalize_fact(record["fact"])
        if fact["profile_id"] != profile["id"]:
            continue
        doc_id = fact["doc_id"]
        if doc_id not in documents:
            node_id = "document:" + doc_id
            documents[doc_id] = node_id
            nodes.append(
                {
                    "id": node_id,
                    "label": record.get("document_title") or f"Document {doc_id}",
                    "kind": "Document",
                    "column": 1,
                    "fact": fact,
                }
            )
            edges.append(
                {
                    "source": nodes[0]["id"],
                    "target": node_id,
                    "relation": "HAS_DOCUMENT",
                }
            )
        test_key = fact["name"].strip().lower()
        if not test_key:
            continue
        if test_key not in tests:
            node_id = "test:" + test_key
            tests[test_key] = node_id
            nodes.append(
                {
                    "id": node_id,
                    "label": fact["name"],
                    "kind": "Test",
                    "column": 3,
                    "fact": fact,
                }
            )
        result_id = f"result:{fact.get('id') or index}"
        label_value = f'{fact["name"]}: {fact["value"]} {fact["unit"]}'.strip()
        nodes.append(
            {
                "id": result_id,
                "label": label_value,
                "kind": "Result",
                "column": 2,
                "fact": fact,
            }
        )
        edges.append(
            {
                "source": documents[doc_id],
                "target": result_id,
                "relation": "HAS_RESULT",
            }
        )
        edges.append(
            {
                "source": result_id,
                "target": tests[test_key],
                "relation": "MEASURES",
            }
        )
    return {"nodes": nodes, "edges": edges}

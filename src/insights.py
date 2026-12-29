import json
import os
import re
from typing import Any

from dotenv import load_dotenv

load_dotenv()

_client = None


def _get_client():
    global _client
    if _client is None:
        from sarvamai import SarvamAI

        api_key = os.environ.get("SARVAM_API_KEY", "").strip()
        if not api_key:
            raise RuntimeError("SARVAM_API_KEY is not set.")
        _client = SarvamAI(api_subscription_key=api_key)
    return _client


def _parse_numeric(raw_value: Any) -> float | None:
    if raw_value is None or isinstance(raw_value, bool):
        return None
    if isinstance(raw_value, (int, float)):
        return float(raw_value)
    cleaned = str(raw_value).strip()
    if not cleaned:
        return None
    numeric_str = cleaned.replace(",", "").lstrip("<>≈=~ ").strip()
    try:
        return float(numeric_str)
    except ValueError:
        return None


def _values_equal(a: Any, b: Any) -> bool:
    num_a = _parse_numeric(a)
    num_b = _parse_numeric(b)
    if num_a is not None and num_b is not None:
        return abs(num_a - num_b) < 1e-9
    return str(a or "").strip().lower() == str(b or "").strip().lower()


def compare_test(facts: list[dict], test_name: str) -> dict:
    matched = [
        f for f in facts
        if f.get("name", "").strip().lower() == test_name.strip().lower()
        and f.get("date")
    ]

    matched.sort(key=lambda x: x["date"])

    if not matched:
        return {"test_name": test_name, "comparable": False, "message": "No dated records found.", "history": []}

    units = {str(f.get("unit") or "").strip() for f in matched if str(f.get("unit") or "").strip()}
    if len(units) > 1:
        return {
            "test_name": test_name,
            "comparable": False,
            "message": f"Incomparable units found: {sorted(units)}",
            "history": matched,
        }

    numeric_values = [
        val for f in matched if (val := _parse_numeric(f.get("value"))) is not None
    ]
    delta = None
    trend = "insufficient_data"

    if len(numeric_values) >= 2:
        prev_val = numeric_values[-2]
        curr_val = numeric_values[-1]
        delta = round(curr_val - prev_val, 2)
        if delta > 0:
            trend = "increasing"
        elif delta < 0:
            trend = "decreasing"
        else:
            trend = "stable"

    return {
        "test_name": test_name,
        "unit": next(iter(units), None),
        "comparable": True,
        "delta": delta,
        "trend": trend,
        "history": [
            {
                "date": f["date"],
                "value": f["value"],
                "unit": f.get("unit"),
                "ref_range": f.get("ref_range"),
                "doc_id": f.get("doc_id"),
                "page": f.get("page"),
            }
            for f in matched
        ],
    }


def detect_conflicts(facts: list[dict]) -> list[dict]:
    alerts = []
    seen = {}  # Key: (test_name_lower, date) -> first fact seen

    for f in facts:
        name = f.get("name", "").strip()
        date = f.get("date")
        missing_date = not date or date == "1900-01-01"
        doc_id = f.get("doc_id")

        # Check 1: Missing date or low-confidence extraction
        if missing_date or f.get("status") == "needs_review":
            alerts.append({
                "conflict_type": "needs_review",
                "message": f"'{name}' has a missing date or low confidence and needs user confirmation.",
                "involved_docs": [doc_id],
            })
            if missing_date:
                continue

        # Check 2 & 3: Compare against previously seen fact with same (name, date)
        key = (name.lower(), date)
        if key in seen:
            prev = seen[key]
            if prev.get("doc_id") != doc_id:
                same_unit = (
                    str(prev.get("unit") or "").strip().lower()
                    == str(f.get("unit") or "").strip().lower()
                )
                if _values_equal(prev.get("value"), f.get("value")) and same_unit:
                    alerts.append({
                        "conflict_type": "duplicate_record",
                        "message": f"Duplicate '{name}' ({f.get('value')} {f.get('unit')}) on {date}.",
                        "involved_docs": [prev.get("doc_id"), doc_id],
                    })
                else:
                    alerts.append({
                        "conflict_type": "value_mismatch",
                        "message": (
                            f"Conflicting '{name}' on {date}: "
                            f"{prev.get('value')} {prev.get('unit')} vs {f.get('value')} {f.get('unit')}."
                        ),
                        "involved_docs": [prev.get("doc_id"), doc_id],
                    })
        else:
            seen[key] = f

    return alerts


def split_visit_prep(text: str) -> tuple[str, list[str]]:
    """Split visit-prep output into (summary, questions) safely."""
    raw = (text or "").strip()
    if not raw:
        return "Summary unavailable.", []

    match = re.search(
        r"(?im)^\s*(?:#{1,4}\s*|\*{0,2}(?:\d+\.?\s*)?)"
        r"(?:questions\s*:|questions\s+to\s+ask\s+(?:the\s+|your\s+)?doctor[^\n]*)\s*\*{0,2}\s*$",
        raw,
    )
    if match:
        summary = raw[: match.start()].strip(" \n*#")
        tail = raw[match.end() :]
    elif "QUESTIONS:" in raw:
        summary, _, tail = raw.partition("QUESTIONS:")
        summary = summary.strip(" \n*#")
    else:
        return raw.strip(" \n*#"), []

    questions = []
    for line in tail.splitlines():
        cleaned = re.sub(r"^(?:[-*\u2022]+|\d+[.)])\s*", "", line.strip()).strip()
        if cleaned:
            questions.append(cleaned)
    return summary or raw.strip(" \n*#"), questions


def generate_visit_prep(
    facts: list[dict],
    conflicts: list[dict],
    profile_details: dict | None = None,
) -> str:
    payload = json.dumps(
        {
            "patient_profile": profile_details or {},
            "records": facts,
            "flagged_conflicts": conflicts,
        },
        indent=2,
    )

    system_instructions = (
        "You are MediGraph, a healthcare coordination assistant preparing a patient for a doctor visit. "
        "You DO NOT diagnose diseases or prescribe/change medications. "
        "Using ONLY the records and flagged conflicts below, write two short sections:\n"
        "1. Concise History Summary (key lab values, trends, and medicines, citing [doc_id, page] for every fact).\n"
        "2. Questions to Ask the Doctor (3 to 5 practical questions based on trends or flagged conflicts).\n"
        "Plain text only, no markdown tables. Start the second section with a line that says exactly QUESTIONS: "
        "and put one question per line.\n\n"
        f"PATIENT DATA:\n{payload}"
    )

    response = _get_client().chat.completions(
        model="sarvam-105b-conversations",
        messages=[
            {"role": "system", "content": system_instructions},
            {"role": "user", "content": "Prepare my doctor-visit summary and questions."},
        ],
        temperature=0.3,
        max_tokens=700,
    )
    return response.choices[0].message.content.strip()


if __name__ == "__main__":
    dummy_facts = [
        {"name": "Hemoglobin", "value": 12.1, "unit": "g/dL", "ref_range": "12.0-15.5", "date": "2026-10-12", "doc_id": "doc_01", "page": 1, "status": "auto_extracted"},
        {"name": "Hemoglobin", "value": 13.5, "unit": "g/dL", "ref_range": "12.0-15.5", "date": "2026-12-15", "doc_id": "doc_02", "page": 1, "status": "auto_extracted"},
        {"name": "HbA1c", "value": 5.8, "unit": "%", "ref_range": "<5.7", "date": "2026-10-12", "doc_id": "doc_01", "page": 2, "status": "auto_extracted"},
        {"name": "HbA1c", "value": 6.4, "unit": "%", "ref_range": "<5.7", "date": "2026-10-12", "doc_id": "doc_03", "page": 1, "status": "auto_extracted"},
    ]

    comparison = compare_test(dummy_facts, "Hemoglobin")
    conflicts = detect_conflicts(dummy_facts)
    visit_prep = generate_visit_prep(dummy_facts, conflicts)

    print("=== REPORT COMPARISON ===")
    print(json.dumps(comparison, indent=2))
    print("\n=== CONFLICT ALERTS ===")
    print(json.dumps(conflicts, indent=2))
    print("\n=== DOCTOR VISIT PREP ===")
    print(visit_prep)
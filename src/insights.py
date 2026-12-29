import json
import os
from dotenv import load_dotenv
from sarvamai import SarvamAI

load_dotenv()
client = SarvamAI(api_subscription_key=os.environ["SARVAM_API_KEY"])


def compare_test(facts: list[dict], test_name: str) -> dict:

    matched = [
        f for f in facts
        if f.get("name", "").strip().lower() == test_name.strip().lower()
        and f.get("date")
    ]

    matched.sort(key=lambda x: x["date"])

    if not matched:
        return {"test_name": test_name, "comparable": False, "message": "No dated records found.", "history": []}

    units = {f.get("unit") for f in matched if f.get("unit")}
    if len(units) > 1:
        return {
            "test_name": test_name,
            "comparable": False,
            "message": f"Incomparable units found: {sorted(units)}",
            "history": matched,
        }

    numeric_records = [f for f in matched if isinstance(f.get("value"), (int, float))]
    delta = None
    trend = "insufficient_data"

    if len(numeric_records) >= 2:
        prev_val = numeric_records[-2]["value"]
        curr_val = numeric_records[-1]["value"]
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
        doc_id = f.get("doc_id")

        # Check 1: Missing date or low-confidence extraction
        if not date or f.get("status") == "needs_review":
            alerts.append({
                "conflict_type": "needs_review",
                "message": f"'{name}' has a missing date or low confidence and needs user confirmation.",
                "involved_docs": [doc_id],
            })
            if not date:
                continue

        # Check 2 & 3: Compare against previously seen fact with same (name, date)
        key = (name.lower(), date)
        if key in seen:
            prev = seen[key]
            if prev.get("doc_id") != doc_id:
                if prev.get("value") == f.get("value") and prev.get("unit") == f.get("unit"):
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


def generate_visit_prep(facts: list[dict], conflicts: list[dict]) -> str:
   
    payload = json.dumps({"records": facts, "flagged_conflicts": conflicts}, indent=2)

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

    response = client.chat.completions(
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
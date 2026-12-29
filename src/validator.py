from datetime import datetime
from typing import Any, Literal, Optional
from pydantic import BaseModel, Field


class Fact(BaseModel):
    profile_id: str
    type: str
    name: str
    value: Optional[float | str] = None
    unit: Optional[str] = None
    ref_range: Optional[str] = None
    date: Optional[str] = None
    doc_id: str
    page: int = 1
    box: list[float] = Field(default_factory=list)
    confidence: float = Field(default=0.0, ge=0.0, le=1.0)
    status: Literal["needs_review", "auto_extracted"]


UNIT_MAP = {
    "gm/dl": "g/dL",
    "g/dl": "g/dL",
    "gm%": "g/dL",
    "g%": "g/dL",
    "mg/dl": "mg/dL",
    "mg%": "mg/dL",
    "u/l": "U/L",
    "iu/l": "IU/L",
    "meq/l": "mEq/L",
    "mmol/l": "mmol/L",
    "cells/cumm": "cells/µL",
    "/cumm": "/µL",
    "lakhs/cumm": "lakh/µL",
}


def normalize_date(raw_date: Optional[str]) -> Optional[str]:
    if not raw_date:
        return None

    cleaned = str(raw_date).strip()
    formats = (
        "%Y-%m-%d",
        "%d/%m/%Y",
        "%d-%m-%Y",
        "%d/%m/%y",
        "%d-%m-%y",
        "%d-%b-%Y",
        "%d-%b-%y",
        "%d %b %Y",
        "%d %B %Y",
    )

    for fmt in formats:
        try:
            return datetime.strptime(cleaned, fmt).strftime("%Y-%m-%d")
        except ValueError:
            continue

    return None


def normalize_unit(raw_unit: Optional[str]) -> Optional[str]:
    if not raw_unit:
        return None
    cleaned = str(raw_unit).strip()
    return UNIT_MAP.get(cleaned.lower(), cleaned)


def normalize_value(raw_value: Optional[str | float | int]) -> Optional[float | str]:
    if raw_value is None:
        return None
    if isinstance(raw_value, (int, float)):
        return float(raw_value)

    cleaned = str(raw_value).strip()
    if not cleaned:
        return None

    # Try converting numeric lab values (e.g., "13.5", "< 5.0", "1,200")
    numeric_str = cleaned.replace(",", "").lstrip("<> ").strip()
    try:
        return float(numeric_str)
    except ValueError:
        # Keep qualitative results (e.g., "O+", "Negative", "Absent") as strings
        return cleaned


def _section(result: Any, annotations: Any, key: str):
    """Yield (item, annotation) pairs for one array in the extraction result."""
    items = result.get(key) if isinstance(result, dict) else None
    notes = annotations.get(key) if isinstance(annotations, dict) else None
    for index, item in enumerate(items or []):
        if not isinstance(item, dict):
            continue
        note = notes[index] if isinstance(notes, list) and index < len(notes) else {}
        yield item, note if isinstance(note, dict) else {}


def _evidence(note: dict, field: str) -> tuple[int, list, float]:
    leaf = note.get(field) if isinstance(note.get(field), dict) else {}
    sources = leaf.get("sources") if isinstance(leaf.get("sources"), list) else []
    source = sources[0] if sources and isinstance(sources[0], dict) else {}
    box = source.get("bbox_norm")
    return (
        max(1, int(source.get("page_num") or 1)),
        box if isinstance(box, list) else [],
        max(0.0, min(1.0, float(leaf.get("confidence") or 0.0))),
    )


def validate_facts(
    result: dict,
    annotations: Any,
    profile_id: str,
    doc_id: str,
) -> list[Fact]:
    result_dict = result if isinstance(result, dict) else {}
    report_date = normalize_date(result_dict.get("report_date"))
    facts: list[Fact] = []

    def add(fact_type, name, value, note, field, unit=None, ref_range=None, date=None):
        name = str(name or "").strip()
        if not name:
            return
        page, box, confidence = _evidence(note, field)
        date = normalize_date(date) or report_date
        status = (
            "needs_review"
            if confidence < 0.80 or date is None or value is None
            else "auto_extracted"
        )
        facts.append(
            Fact(
                profile_id=profile_id, type=fact_type, name=name, value=value,
                unit=unit, ref_range=ref_range, date=date, doc_id=doc_id,
                page=page, box=box, confidence=confidence, status=status,
            )
        )

    for item, note in _section(result, annotations, "lab_results"):
        add("lab", item.get("test_name"), normalize_value(item.get("value")), note, "value",
            unit=normalize_unit(item.get("unit")), ref_range=item.get("ref_range"),
            date=item.get("date"))

    for item, note in _section(result, annotations, "medicines"):
        details = [str(item.get(k) or "").strip() for k in ("dosage", "frequency", "duration")]
        add("medicine", item.get("medicine_name"),
            " | ".join(d for d in details if d) or "Dose not stated", note, "medicine_name")

    for item, note in _section(result, annotations, "diagnoses"):
        add("admission", item.get("diagnosis"), "Written in document", note, "diagnosis")

    for item, note in _section(result, annotations, "bill_items"):
        add("bill", item.get("item"), normalize_value(item.get("amount")), note, "amount")

    return facts

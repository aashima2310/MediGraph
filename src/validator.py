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


def validate_facts(
    result: dict,
    annotations: Any,
    profile_id: str,
    doc_id: str,
) -> list[Fact]:
    result_dict = result if isinstance(result, dict) else {}

    # Top-level report date fallback
    report_date = normalize_date(result_dict.get("report_date"))

    # Match LAB_REPORT_SCHEMA ("lab_results") with fallback to "items"
    raw_items = result_dict.get("lab_results") or result_dict.get("items") or []
    facts: list[Fact] = []

    ann_dict = annotations if isinstance(annotations, dict) else {}
    rows = ann_dict.get("lab_results") or ann_dict.get("items") or []

    for index, item in enumerate(raw_items):
        if not isinstance(item, dict):
            continue

        name = str(item.get("test_name") or item.get("name") or "").strip()
        if not name:
            continue

        fact_type = str(item.get("type", "lab_test")).strip()

        # Sarvam `annotations` mirrors `result`: each leaf holds confidence + sources.
        row = rows[index] if index < len(rows) and isinstance(rows[index], dict) else {}
        leaf = row.get("value") if isinstance(row.get("value"), dict) else {}
        sources = leaf.get("sources") if isinstance(leaf.get("sources"), list) else []
        source = sources[0] if sources and isinstance(sources[0], dict) else {}

        page = max(1, int(source.get("page_num") or 1))
        raw_box = source.get("bbox_norm")
        box = raw_box if isinstance(raw_box, list) else []
        confidence = float(leaf.get("confidence") or 0.0)

        norm_date = normalize_date(item.get("date")) or report_date
        norm_unit = normalize_unit(item.get("unit"))
        norm_value = normalize_value(item.get("value"))

        if confidence < 0.80 or norm_date is None or norm_value is None:
            status = "needs_review"
        else:
            status = "auto_extracted"

        facts.append(
            Fact(
                profile_id=profile_id,
                type=fact_type,
                name=name,
                value=norm_value,
                unit=norm_unit,
                ref_range=item.get("ref_range"),
                date=norm_date,
                doc_id=doc_id,
                page=page,
                box=box,
                confidence=confidence,
                status=status,
            )
        )

    return facts
"""One extraction schema per document type."""


def _text(description):
    return {"type": "string", "description": description}


def _rows(description, **fields):
    return {
        "type": "array",
        "description": description,
        "items": {"type": "object", "properties": {k: _text(v) for k, v in fields.items()}},
    }


LAB_RESULTS = _rows(
    "Every lab test in the document",
    test_name="Name of the test",
    value="Measured value",
    unit="Unit of measurement",
    ref_range="Reference range",
)
MEDICINES = _rows(
    "Every medicine written in the document",
    medicine_name="Medicine name",
    dosage="Strength or dose as written",
    frequency="How often, as written",
    duration="For how long, as written",
)
FOLLOW_UPS = _rows(
    "Follow-up visits or repeat tests the document asks for",
    instruction="The instruction as written, e.g. Repeat HbA1c in 3 months",
    due_date="Exact date if one is written",
    after_number="Number in 'after N days/weeks/months'",
    after_unit="days, weeks or months",
)


def _schema(**sections):
    return {
        "type": "object",
        "properties": {
            "report_date": _text("Date of the document"),
            "provider_name": _text("Lab, clinic or hospital name"),
            **sections,
        },
    }


SCHEMAS = {
    "lab_report": _schema(lab_results=LAB_RESULTS, follow_ups=FOLLOW_UPS),
    "prescription": _schema(medicines=MEDICINES, follow_ups=FOLLOW_UPS),
    "discharge_summary": _schema(
        diagnoses=_rows("Diagnoses written in the document", diagnosis="Diagnosis as written"),
        medicines=MEDICINES,
        lab_results=LAB_RESULTS,
        follow_ups=FOLLOW_UPS,
    ),
    "bill": _schema(bill_items=_rows("Billed items", item="Item name", amount="Amount charged")),
}

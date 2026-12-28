import io
import mimetypes
import os
import time
import urllib.request
import zipfile
from dotenv import load_dotenv
from sarvamai import SarvamAI

load_dotenv()
client = SarvamAI(api_subscription_key=os.environ["SARVAM_API_KEY"])
TERMINAL = {"completed", "partially_completed", "failed", "cancelled", "rejected"}


def classify_document(file_path: str):
    with open(file_path, "rb") as f:
        job = client.doc_ai.classify(
            file=[(os.path.basename(file_path), f, mimetypes.guess_type(file_path)[0] or "application/pdf")],
            request={
                "config": {
                    "categories": [
                        {"type": "lab_report", "description": "Blood test or diagnostic lab report."},
                        {"type": "prescription", "description": "Doctor prescription with medicines and dosages."},
                        {"type": "discharge_summary", "description": "Hospital admission and discharge summary."},
                        {"type": "bill", "description": "Hospital, pharmacy, or lab bill."},
                    ]
                }
            },
        )

    while True:
        st = client.doc_ai.get_status(job_id=job.job_id)
        if st.status in TERMINAL:
            break
        time.sleep(2)

    if st.status not in ("completed", "partially_completed"):
        raise RuntimeError(f"Classify failed: {st.status}")

    return client.doc_ai.get_results(job_id=job.job_id).result


def parse_document(file_path: str, language: str = "en-IN") -> str:
    with open(file_path, "rb") as f:
        job = client.doc_ai.parse(
            file=[(os.path.basename(file_path), f, mimetypes.guess_type(file_path)[0] or "application/pdf")],
            language=language,
            output_format="md",
        )

    while True:
        st = client.doc_ai.get_status(job_id=job.job_id)
        if st.status in TERMINAL:
            break
        time.sleep(2)

    if st.status not in ("completed", "partially_completed"):
        raise RuntimeError(f"Parse failed: {st.status}")

    dl = client.doc_ai.get_download_url(job_id=job.job_id)
    with urllib.request.urlopen(dl.url) as resp:
        with zipfile.ZipFile(io.BytesIO(resp.read())) as zf:
            return "\n\n".join(
                zf.read(name).decode("utf-8")
                for name in sorted(zf.namelist())
                if name.endswith(".md")
            )


import json

LAB_REPORT_SCHEMA = {
    "type": "object",
    "properties": {
        "patient_name": {"type": "string", "description": "Name of the patient"},
        "report_date": {"type": "string", "description": "Date of the report"},
        "provider_name": {"type": "string", "description": "Lab or hospital name"},
        "lab_results": {
            "type": "array",
            "description": "List of all lab tests in the report",
            "items": {
                "type": "object",
                "properties": {
                    "test_name": {"type": "string", "description": "Name of the test"},
                    "value": {"type": "string", "description": "Measured test value"},
                    "unit": {"type": "string", "description": "Unit of measurement"},
                    "ref_range": {"type": "string", "description": "Reference range"},
                },
            },
        },
    },
}

def extract_facts(file_path: str, schema: dict = LAB_REPORT_SCHEMA, language: str = "en-IN"):
    with open(file_path, "rb") as f:
        job = client.doc_ai.extract(
            file=[(os.path.basename(file_path), f, mimetypes.guess_type(file_path)[0] or "application/pdf")],
            schema=json.dumps(schema),  # must be a JSON string, not a dict
            language=language,
            output_format="json",
        )

    while True:
        st = client.doc_ai.get_status(job_id=job.job_id)
        if st.status in TERMINAL:
            break
        time.sleep(2)

    if st.status not in ("completed", "partially_completed"):
        raise RuntimeError(f"Extract failed: {st.status}")

    res = client.doc_ai.get_results(job_id=job.job_id)
    return res.result, res.annotations  # annotations gives you confidence + page/box!

if __name__ == "__main__":
    pdf_path = "/workspaces/MediGraph/dummy_medical_lab_report.pdf"

    doc_type = classify_document(pdf_path)
    markdown_text = parse_document(pdf_path)
    result, annotations = extract_facts(pdf_path)

    print("TYPE:", doc_type)
    print("MARKDOWN:", markdown_text[:300])  # preview first 300 chars
    print("RESULT:", result)
    print("ANNOTATIONS:", annotations)
import io
import json
import mimetypes
import os
import time
import urllib.request
import zipfile
from dotenv import load_dotenv
from sarvamai import SarvamAI

from src.schemas import SCHEMAS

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

    result = client.doc_ai.get_results(job_id=job.job_id).result
    if isinstance(result, dict):
        return result.get("type")
    return getattr(result, "type", None)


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


def extract_facts(file_path: str, doc_type: str = "lab_report", language: str = "en-IN"):
    schema = SCHEMAS.get(doc_type, SCHEMAS["lab_report"])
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


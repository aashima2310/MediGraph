import os
import tempfile
import uuid
from typing import Any

from fastapi import FastAPI, File, Form, Request, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from src.doc_ai import classify_document, extract_facts
from src.validator import validate_facts
from src.qa_voice import run_qa_pipeline
from src.insights import compare_test, detect_conflicts, generate_visit_prep

app = FastAPI(title="MediGraph ML API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

PROFILE_FACTS: dict[str, list[dict]] = {}
JOBS: dict[str, dict[str, Any]] = {}

# Map Flutter short codes ("en", "hi") to Sarvam BCP-47 codes ("en-IN", "hi-IN")
LANG_MAP = {
    "en": "en-IN",
    "hi": "hi-IN",
    "mr": "mr-IN",
    "ta": "ta-IN",
    "te": "te-IN",
    "bn": "bn-IN",
    "gu": "gu-IN",
    "kn": "kn-IN",
    "ml": "ml-IN",
    "pa": "pa-IN",
}


class ConfirmFactsRequest(BaseModel):
    facts: list[dict]


class ConfirmReminderRequest(BaseModel):
    task_id: str


@app.get("/health")
def health_check():
    return {"status": "ok", "service": "MediGraph ML Backend"}


# 1. Pipeline 1: Upload & Process Document
@app.post("/documents/upload")
async def upload_document(
    file: UploadFile = File(...),
    profile_id: str = Form(...),
):
    job_id = str(uuid.uuid4())
    doc_id = f"doc_{job_id[:8]}"
    suffix = os.path.splitext(file.filename or "report.pdf")[1]

    with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as tmp:
        tmp.write(await file.read())
        tmp_path = tmp.name

    try:
        doc_type = classify_document(tmp_path)
        result, annotations = extract_facts(tmp_path)
        facts = [
            f.model_dump()
            for f in validate_facts(result, annotations, profile_id=profile_id, doc_id=doc_id)
        ]

        # Save facts for this profile and record completed job
        PROFILE_FACTS.setdefault(profile_id, []).extend(facts)
        JOBS[job_id] = {
            "job_id": job_id,
            "status": "completed",
            "doc_id": doc_id,
            "doc_type": doc_type,
            "facts": facts,
        }
        return JOBS[job_id]
    finally:
        if os.path.exists(tmp_path):
            os.remove(tmp_path)


# 2. Job Status Lookup
@app.get("/jobs/{job_id}")
def get_job(job_id: str):
    return JOBS.get(job_id, {"job_id": job_id, "status": "not_found"})


# 3. Timeline (ordered newest -> oldest, with optional date filter)
@app.get("/timeline/{profile_id}")
def get_timeline(profile_id: str, from_date: str | None = None, to_date: str | None = None):
    facts = PROFILE_FACTS.get(profile_id, [])
    if from_date:
        facts = [f for f in facts if f.get("date") and f["date"] >= from_date[:10]]
    if to_date:
        facts = [f for f in facts if f.get("date") and f["date"] <= to_date[:10]]

    sorted_facts = sorted(facts, key=lambda x: x.get("date") or "", reverse=True)
    return {
        "events": sorted_facts,
        "conflicts": detect_conflicts(sorted_facts),
    }


# 4. Confirm Reviewed Facts
@app.post("/facts/confirm")
def confirm_facts(req: ConfirmFactsRequest):
    for fact in req.facts:
        pid = fact.get("profile_id", "default")
        fact["status"] = "confirmed"
        PROFILE_FACTS.setdefault(pid, []).append(fact)
    return {"status": "confirmed", "count": len(req.facts)}


# 5. Pipeline 3: Report Comparison
@app.get("/compare/{profile_id}/{test}")
def compare_profile_test(profile_id: str, test: str):
    facts = PROFILE_FACTS.get(profile_id, [])
    return compare_test(facts, test)


# 6. Pipeline 2: Voice + Text Q&A (handles BOTH JSON and Multipart FormData!)
@app.post("/qa/ask")
async def ask_question(request: Request):
    content_type = request.headers.get("content-type", "")
    user_text = None
    audio_path = None

    if "multipart/form-data" in content_type:
        form = await request.form()
        audio_file = form.get("audio")
        language = str(form.get("language", "en"))
        profile_id = str(form.get("profile_id", "default"))

        if audio_file is not None:
            with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as tmp:
                tmp.write(await audio_file.read())
                audio_path = tmp.name
    else:
        body = await request.json()
        user_text = body.get("text")
        language = str(body.get("language", "en"))
        profile_id = str(body.get("profile_id", "default"))

    target_lang = LANG_MAP.get(language, language if "-" in language else "en-IN")
    facts = PROFILE_FACTS.get(profile_id, [])

    try:
        res = run_qa_pipeline(
            context_facts=facts,
            user_text=user_text,
            audio_path=audio_path,
            target_lang=target_lang,
            output_audio="output.wav",
        )
        return {
            "answer": res.get("answer_translated") or res.get("answer_en") or "",
            "transcript": res.get("query") or user_text or "",
            "sources": facts,
            "audio_url": None,
            "intent": res.get("intent"),
        }
    finally:
        if audio_path and os.path.exists(audio_path):
            os.remove(audio_path)


# 7. Confirm Reminder
@app.post("/reminders/confirm")
def confirm_reminder(req: ConfirmReminderRequest):
    return {"task_id": req.task_id, "status": "confirmed"}


# 8. Pipeline 3: Doctor Visit Prep
@app.post("/visit-prep/{profile_id}")
def visit_prep(profile_id: str):
    facts = PROFILE_FACTS.get(profile_id, [])
    conflicts = detect_conflicts(facts)
    summary = generate_visit_prep(facts, conflicts)
    return {
        "profile_id": profile_id,
        "conflicts": conflicts,
        "visit_prep": summary,
    }
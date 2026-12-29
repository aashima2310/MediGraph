import asyncio
import os
import tempfile
import uuid
from typing import Any

from fastapi import FastAPI, File, Form, HTTPException, Query, Request, UploadFile
from fastapi.concurrency import run_in_threadpool
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel

from src.db import (
    confirm_facts_in_db,
    confirm_reminder_in_db,
    get_chat,
    get_documents,
    get_facts,
    get_reminders,
    get_supabase,
    reminder_profile_id,
    save_chat,
    save_document_and_facts,
    save_document_text,
    save_reminders,
    user_id_from_token,
    user_owns_profile,
)
from src.doc_ai import classify_document, extract_facts, parse_document
from src.naming import label_documents, readable
from src.insights import compare_test, detect_conflicts, generate_visit_prep
from src.qa_voice import run_qa_pipeline
from src.reminders import build_reminders
from src.schemas import SCHEMAS
from src.validator import validate_facts

app = FastAPI(title="MediGraph ML API", version="2.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

AUDIO_DIR = os.path.join(tempfile.gettempdir(), "medigraph_audio")
os.makedirs(AUDIO_DIR, exist_ok=True)

JOBS: dict[str, dict[str, Any]] = {}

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


def to_app(fact: dict) -> dict:
    """Flutter's MedicalFact.fromJson crashes on nulls."""
    return {
        **fact,
        "value": "" if fact.get("value") is None else str(fact["value"]),
        "unit": fact.get("unit") or "",
        "ref_range": fact.get("ref_range") or "",
        "date": fact.get("date") or "1900-01-01",
    }


def _prune_old_audio(max_files: int = 40) -> None:
    try:
        entries = [
            os.path.join(AUDIO_DIR, f)
            for f in os.listdir(AUDIO_DIR)
            if f.endswith(".wav")
        ]
        if len(entries) > max_files:
            entries.sort(key=os.path.getmtime)
            for old in entries[:-max_files]:
                os.remove(old)
    except OSError:
        pass


def require_profile(request: Request, profile_id: str) -> None:
    """Only the signed-in owner may read or write a profile."""
    if get_supabase() is None:
        return  # local demo without a database
    scheme, _, token = request.headers.get("authorization", "").partition(" ")
    user_id = user_id_from_token(token) if scheme.lower() == "bearer" and token else None
    if not user_id:
        raise HTTPException(status_code=401, detail="Sign in required")
    if not user_owns_profile(user_id, profile_id):
        raise HTTPException(status_code=403, detail="Not your profile")


@app.get("/health")
def health_check():
    return {"status": "ok", "service": "MediGraph ML Backend"}


# 0. Serve generated Bulbul TTS audio
@app.get("/audio/{audio_id}")
def get_audio(audio_id: str):
    safe_name = os.path.basename(audio_id)
    if not safe_name.endswith(".wav"):
        safe_name = f"{safe_name}.wav"
    path = os.path.join(AUDIO_DIR, safe_name)
    if not os.path.exists(path):
        raise HTTPException(status_code=404, detail="Audio not found")
    return FileResponse(path, media_type="audio/wav", filename=safe_name)


# 1. Pipeline 1: Upload, Extract & Persist to Supabase
@app.post("/documents/upload")
async def upload_document(
    request: Request,
    file: UploadFile = File(...),
    profile_id: str = Form(...),
):
    await run_in_threadpool(require_profile, request, profile_id)
    job_id = str(uuid.uuid4())
    filename = file.filename or "report.pdf"
    suffix = os.path.splitext(filename)[1] or ".pdf"
    file_bytes = await file.read()

    with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as tmp:
        tmp.write(file_bytes)
        tmp_path = tmp.name

    try:
        try:
            doc_type = await run_in_threadpool(classify_document, tmp_path)
        except Exception as exc:
            print(f"[api] classify failed: {exc}")
            doc_type = None
        if doc_type not in SCHEMAS:
            doc_type = "lab_report"

        # Extraction is required; the full-text parse is a bonus and may fail.
        extraction, parsed = await asyncio.gather(
            run_in_threadpool(extract_facts, tmp_path, doc_type),
            run_in_threadpool(parse_document, tmp_path),
            return_exceptions=True,
        )
        if isinstance(extraction, BaseException):
            raise extraction
        result, annotations = extraction
        extracted = [
            to_app(f.model_dump())
            for f in validate_facts(result, annotations, profile_id=profile_id, doc_id=job_id)
        ]

        doc_id, saved_facts = await run_in_threadpool(
            save_document_and_facts,
            profile_id=profile_id,
            filename=filename,
            file_bytes=file_bytes,
            doc_type=doc_type,
            facts=extracted,
        )
        if isinstance(parsed, BaseException):
            print(f"[api] parse failed: {parsed}")
        else:
            await run_in_threadpool(save_document_text, profile_id, doc_id, parsed)
        try:
            await run_in_threadpool(save_reminders, profile_id, build_reminders(result))
        except Exception as exc:
            print(f"[api] reminders not saved: {exc}")

        JOBS[job_id] = {
            "job_id": job_id,
            "status": "completed",
            "doc_id": doc_id,
            "doc_type": doc_type,
            "facts": saved_facts,
        }
        return JOBS[job_id]
    finally:
        if os.path.exists(tmp_path):
            os.remove(tmp_path)


# 2. Job Status Lookup
@app.get("/jobs/{job_id}")
def get_job(job_id: str):
    return JOBS.get(job_id, {"job_id": job_id, "status": "not_found"})


# 3. Timeline (ordered newest -> oldest, accepts both from/to and from_date/to_date)
@app.get("/timeline/{profile_id}")
def get_timeline(
    request: Request,
    profile_id: str,
    from_param: str | None = Query(default=None, alias="from"),
    to_param: str | None = Query(default=None, alias="to"),
    from_date: str | None = None,
    to_date: str | None = None,
):
    require_profile(request, profile_id)
    start = from_param or from_date
    end = to_param or to_date
    facts = get_facts(profile_id)
    if start:
        facts = [f for f in facts if f.get("date") and f["date"] >= start[:10]]
    if end:
        facts = [f for f in facts if f.get("date") and f["date"] <= end[:10]]

    sorted_facts = sorted(facts, key=lambda x: x.get("date") or "", reverse=True)
    return {
        "events": sorted_facts,
        "conflicts": detect_conflicts(sorted_facts),
    }


# 4. Confirm Reviewed Facts
@app.post("/facts/confirm")
def confirm_facts(req: ConfirmFactsRequest, request: Request):
    for profile_id in {str(f.get("profile_id")) for f in req.facts}:
        require_profile(request, profile_id)
    count = confirm_facts_in_db(req.facts)
    return {"status": "confirmed", "count": count}


# 5. Pipeline 3: Report Comparison
@app.get("/compare/{profile_id}/{test}")
def compare_profile_test(profile_id: str, test: str, request: Request):
    require_profile(request, profile_id)
    facts = get_facts(profile_id)
    wanted = test.strip().lower()
    values = [f for f in facts if f.get("name", "").strip().lower() == wanted]
    # The app reads "values" (full facts).
    return {**compare_test(facts, test), "values": values}


# 6. Pipeline 2: Voice + Text Q&A with Memory, Reminders & Bulbul Audio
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

    await run_in_threadpool(require_profile, request, profile_id)
    target_lang = LANG_MAP.get(language, language if "-" in language else "en-IN")
    facts = await run_in_threadpool(get_facts, profile_id)
    reminders = await run_in_threadpool(get_reminders, profile_id)
    documents = await run_in_threadpool(get_documents, profile_id)
    history = []
    for turn in await run_in_threadpool(get_chat, profile_id, 4):
        history.append({"role": "user", "content": turn["question"]})
        history.append({"role": "assistant", "content": turn["answer"]})

    audio_id = f"{uuid.uuid4().hex}.wav"
    out_audio_path = os.path.join(AUDIO_DIR, audio_id)

    try:
        res = await run_in_threadpool(
            run_qa_pipeline,
            context_facts=facts,
            user_text=user_text,
            audio_path=audio_path,
            target_lang=target_lang,
            output_audio=out_audio_path,
            reminders=reminders,
            chat_history=history,
            documents=documents,
            profile_id=profile_id,
        )

        transcript = res.get("query") or user_text or ""
        answer_text = res.get("answer_translated") or res.get("answer_en") or ""

        if transcript and answer_text:
            await run_in_threadpool(save_chat, profile_id, {
                "question": transcript,
                "answer": answer_text,
                "intent": res.get("intent"),
                "sources": res.get("sources") or [],
            })

        audio_url = None
        if res.get("audio_path") and os.path.exists(res["audio_path"]):
            base = str(request.base_url).rstrip("/")
            audio_url = f"{base}/audio/{audio_id}"
            _prune_old_audio()

        return {
            "answer": answer_text,
            "transcript": transcript,
            "sources": res.get("sources") or [],
            "audio_url": audio_url,
            "intent": res.get("intent"),
        }
    finally:
        if audio_path and os.path.exists(audio_path):
            os.remove(audio_path)


# Saved chat for the Ask screen
@app.get("/chat/{profile_id}")
def chat_history(profile_id: str, request: Request):
    require_profile(request, profile_id)
    return {"messages": get_chat(profile_id)}


# 7. Confirm Reminder
@app.post("/reminders/confirm")
def confirm_reminder(req: ConfirmReminderRequest, request: Request):
    require_profile(request, reminder_profile_id(req.task_id) or "")
    confirm_reminder_in_db(req.task_id)
    return {"task_id": req.task_id, "status": "confirmed"}


# 8. Pipeline 3: Doctor Visit Prep
@app.post("/visit-prep/{profile_id}")
def visit_prep(profile_id: str, request: Request):
    require_profile(request, profile_id)
    facts = get_facts(profile_id)
    conflicts = detect_conflicts(facts)
    if not facts:
        summary, questions = "No records available for this profile yet.", []
    else:
        labels = label_documents(get_documents(profile_id))
        tag = lambda doc_id: labels.get(doc_id, {}).get("tag", doc_id)
        text = generate_visit_prep(
            [{**f, "doc_id": tag(f["doc_id"])} for f in facts],
            [{**c, "involved_docs": [tag(d) for d in c["involved_docs"]]} for c in conflicts],
        )
        text = readable(text, labels)
        summary, _, tail = text.partition("QUESTIONS:")
        summary = summary.strip(" \n*#")
        questions = [q.strip(" -*\u20220123456789.)") for q in tail.splitlines() if q.strip(" -*#")]
    return {
        "profile_id": profile_id,
        "conflicts": conflicts,
        "summary": summary,
        "questions": questions,
        "facts": facts,
    }

import datetime as dt
import mimetypes
import os
import re
import uuid
from typing import Any

from dotenv import load_dotenv

load_dotenv()

SCHEMA = "medigraph"
STORAGE_BUCKET = "medigraph-documents"

_client: Any = None
_MEMORY_FACTS: dict[str, list[dict]] = {}
_MEMORY_REMINDERS: dict[str, list[dict]] = {}
_MEMORY_TEXTS: dict[str, list[dict]] = {}


def get_supabase() -> Any:
    global _client
    if _client is not None:
        return _client
    url = os.environ.get("SUPABASE_URL", "").strip()
    key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not url or not key:
        return None
    from supabase import create_client

    _client = create_client(url, key)
    return _client


def _table(name: str):
    sb = get_supabase()
    if sb is None:
        return None
    if callable(getattr(sb, "schema", None)):
        return sb.schema(SCHEMA).table(name)
    return sb.postgrest.schema(SCHEMA).from_(name)


def is_uuid(value: str | None) -> bool:
    if not value:
        return False
    try:
        uuid.UUID(str(value))
        return True
    except (ValueError, TypeError):
        return False


def sanitize_box(box: Any) -> list[float] | None:
    """Enforce medigraph.medical_facts Postgres CHECK constraint on box."""
    if not isinstance(box, list) or len(box) != 4:
        return None
    try:
        x1, y1, x2, y2 = [float(v) for v in box]
    except (TypeError, ValueError):
        return None
    if (
        0.0 <= x1 <= 1.0
        and 0.0 <= y1 <= 1.0
        and 0.0 <= x2 <= 1.0
        and 0.0 <= y2 <= 1.0
        and x2 > x1
        and y2 > y1
    ):
        return [x1, y1, x2, y2]
    return None


def safe_iso_date(raw: Any, fallback_today: bool = False) -> str:
    if isinstance(raw, str) and re.fullmatch(r"\d{4}-\d{2}-\d{2}", raw.strip()):
        return raw.strip()
    return dt.date.today().isoformat() if fallback_today else "1900-01-01"


def db_fact_to_app(row: dict) -> dict:
    """Convert a medigraph.medical_facts DB row to Flutter MedicalFact JSON."""
    return {
        "id": str(row.get("id", "")),
        "profile_id": str(row.get("profile_id", "")),
        "type": str(row.get("fact_type") or "lab").replace("lab_test", "lab"),
        "name": str(row.get("name") or ""),
        "value": "" if row.get("value") is None else str(row.get("value")),
        "unit": str(row.get("unit") or ""),
        "ref_range": str(row.get("reference_range") or ""),
        "date": str(row.get("fact_date") or "1900-01-01"),
        "doc_id": str(row.get("document_id") or ""),
        "page": max(1, int(row.get("page") or 1)),
        "box": row.get("box") if isinstance(row.get("box"), list) else [],
        "confidence": float(row.get("confidence") if row.get("confidence") is not None else 0.0),
        "status": str(row.get("status") or "needs_review"),
    }


def _get_workspace_id(profile_id: str) -> str | None:
    tbl = _table("profiles")
    if tbl is None or not is_uuid(profile_id):
        return None
    res = tbl.select("workspace_id").eq("id", profile_id).limit(1).execute()
    rows = res.data or []
    return str(rows[0]["workspace_id"]) if rows else None


def _ensure_profile(profile_id: str) -> str | None:
    """Return workspace_id for profile_id, creating workspace + profile if missing."""
    if not is_uuid(profile_id):
        return None
    existing_ws = _get_workspace_id(profile_id)
    if existing_ws:
        return existing_ws

    sb = get_supabase()
    ws_tbl = _table("workspaces")
    prof_tbl = _table("profiles")
    if sb is None or ws_tbl is None or prof_tbl is None:
        return None

    ws_res = ws_tbl.select("id").limit(1).execute()
    ws_rows = ws_res.data or []
    if ws_rows:
        workspace_id = str(ws_rows[0]["id"])
    else:
        owner_id = None
        try:
            users_res = sb.auth.admin.list_users()
            users = users_res.users if hasattr(users_res, "users") else (users_res or [])
            if users:
                first = users[0]
                owner_id = (
                    str(getattr(first, "id", None) or (first.get("id") if isinstance(first, dict) else ""))
                    or None
                )
        except Exception as exc:
            print(f"[db] auth.admin.list_users skipped: {exc}")

        workspace_id = owner_id or str(uuid.uuid4())
        ws_row = {
            "id": workspace_id,
            "name": "My Family",
            "language_code": "en",
        }
        if owner_id:
            ws_row["owner_id"] = owner_id
        ws_tbl.insert(ws_row).execute()

    prof_tbl.insert(
        {
            "id": profile_id,
            "workspace_id": workspace_id,
            "name": "Self",
            "relationship": "Self",
        }
    ).execute()
    return workspace_id


def save_document_and_facts(
    *,
    profile_id: str,
    filename: str,
    file_bytes: bytes,
    doc_type: Any,
    facts: list[dict],
) -> tuple[str, list[dict]]:
    """
    Uploads original file to Supabase Storage, inserts medigraph.documents +
    medigraph.medical_facts, and returns (doc_id, app_formatted_facts).
    Falls back to memory if Supabase isn't configured or profile_id isn't a UUID.
    """
    doc_id = str(uuid.uuid4())
    sb = get_supabase()

    if sb is None or not is_uuid(profile_id):
        saved = [{**f, "doc_id": doc_id} for f in facts]
        _MEMORY_FACTS.setdefault(profile_id, []).extend(saved)
        return doc_id, saved

    clean_name = re.sub(r"[^A-Za-z0-9._-]", "_", os.path.basename(filename or "report.pdf"))
    title = os.path.splitext(clean_name)[0].replace("_", " ").strip() or "Medical Report"
    workspace_id = _ensure_profile(profile_id)

    storage_bucket = None
    storage_path = None
    if workspace_id:
        storage_path = f"{workspace_id}/{doc_id}/{clean_name}"
        content_type = mimetypes.guess_type(clean_name)[0] or "application/pdf"
        try:
            sb.storage.from_(STORAGE_BUCKET).upload(
                path=storage_path,
                file=file_bytes,
                file_options={"content-type": content_type, "upsert": "true"},
            )
            storage_bucket = STORAGE_BUCKET
        except Exception as exc:
            print(f"[db] Storage upload skipped/failed: {exc}")
            storage_bucket = None
            storage_path = None

    valid_dates = [
        f["date"] for f in facts
        if isinstance(f.get("date"), str)
        and re.fullmatch(r"\d{4}-\d{2}-\d{2}", f["date"])
        and f["date"] != "1900-01-01"
    ]
    document_date = valid_dates[0] if valid_dates else dt.date.today().isoformat()

    doc_row = {
        "id": doc_id,
        "profile_id": profile_id,
        "title": title,
        "document_date": document_date,
        "status": "ready",
        "filename": clean_name,
        "storage_bucket": storage_bucket,
        "storage_path": storage_path,
    }
    _table("documents").insert(doc_row).execute()

    db_rows = []
    for f in facts:
        name = str(f.get("name") or "").strip()
        if not name:
            continue
        raw_conf = f.get("confidence")
        conf = 0.0 if raw_conf is None else max(0.0, min(1.0, float(raw_conf)))
        db_rows.append(
            {
                "profile_id": profile_id,
                "document_id": doc_id,
                "fact_type": str(f.get("type") or "lab_test"),
                "name": name,
                "value": "" if f.get("value") is None else str(f.get("value")),
                "unit": str(f.get("unit") or ""),
                "reference_range": str(f.get("ref_range") or ""),
                "fact_date": safe_iso_date(f.get("date"), fallback_today=False),
                "page": max(1, int(f.get("page") or 1)),
                "box": sanitize_box(f.get("box")),
                "confidence": conf,
                "status": str(f.get("status") or "needs_review"),
            }
        )

    if db_rows:
        inserted = _table("medical_facts").insert(db_rows).execute()
        return doc_id, [db_fact_to_app(r) for r in (inserted.data or [])]

    return doc_id, []


def get_facts(profile_id: str) -> list[dict]:
    tbl = _table("medical_facts")
    if tbl is None or not is_uuid(profile_id):
        return list(_MEMORY_FACTS.get(profile_id, []))
    res = (
        tbl.select("*")
        .eq("profile_id", profile_id)
        .order("fact_date", desc=True)
        .execute()
    )
    return [db_fact_to_app(r) for r in (res.data or [])]


def confirm_facts_in_db(facts: list[dict]) -> int:
    count = 0
    for fact in facts:
        pid = str(fact.get("profile_id") or "default")
        doc_id = str(fact.get("doc_id") or fact.get("document_id") or "")
        name = str(fact.get("name") or "").strip()
        if not name:
            continue

        tbl = _table("medical_facts")
        if tbl is None or not is_uuid(pid) or not is_uuid(doc_id):
            fact["status"] = "confirmed"
            stored = _MEMORY_FACTS.setdefault(pid, [])
            key = (doc_id, name)
            stored[:] = [f for f in stored if (f.get("doc_id"), f.get("name")) != key]
            stored.append(fact)
            count += 1
            continue

        raw_conf = fact.get("confidence")
        conf = 1.0 if raw_conf is None else max(0.0, min(1.0, float(raw_conf)))
        payload = {
            "profile_id": pid,
            "document_id": doc_id,
            "fact_type": str(fact.get("type") or "lab_test"),
            "name": name,
            "value": "" if fact.get("value") is None else str(fact.get("value")),
            "unit": str(fact.get("unit") or ""),
            "reference_range": str(fact.get("ref_range") or ""),
            "fact_date": safe_iso_date(fact.get("date"), fallback_today=False),
            "page": max(1, int(fact.get("page") or 1)),
            "box": sanitize_box(fact.get("box")),
            "confidence": conf,
            "status": "confirmed",
        }

        # Match by row id first, so correcting a name does not create a duplicate.
        query = tbl.select("id").eq("profile_id", pid).eq("document_id", doc_id)
        query = query.eq("id", fact["id"]) if is_uuid(fact.get("id")) else query.eq("name", name)
        existing = query.limit(1).execute()
        if existing.data:
            tbl.update(payload).eq("id", existing.data[0]["id"]).execute()
        else:
            tbl.insert(payload).execute()
        count += 1
    return count


def get_reminders(profile_id: str) -> list[dict]:
    tbl = _table("reminders")
    if tbl is None or not is_uuid(profile_id):
        return list(_MEMORY_REMINDERS.get(profile_id, []))
    res = (
        tbl.select("*")
        .eq("profile_id", profile_id)
        .order("reminder_date", desc=False)
        .execute()
    )
    return list(res.data or [])


def confirm_reminder_in_db(task_id: str) -> bool:
    tbl = _table("reminders")
    if tbl is None or not is_uuid(task_id):
        return False
    res = tbl.update({"confirmed": True}).eq("id", task_id).execute()
    return bool(res.data)

def user_id_from_token(token: str) -> str | None:
    sb = get_supabase()
    if sb is None or not token:
        return None
    try:
        return str(sb.auth.get_user(token).user.id)
    except Exception as exc:
        print(f"[db] token rejected: {exc}")
        return None


def user_owns_profile(user_id: str, profile_id: str) -> bool:
    workspace_id = _get_workspace_id(profile_id)
    if not workspace_id:
        return False
    res = (
        _table("workspaces").select("id")
        .eq("id", workspace_id).eq("owner_id", user_id).limit(1).execute()
    )
    return bool(res.data)


def reminder_profile_id(task_id: str) -> str | None:
    tbl = _table("reminders")
    if tbl is None or not is_uuid(task_id):
        return None
    res = tbl.select("profile_id").eq("id", task_id).limit(1).execute()
    return str(res.data[0]["profile_id"]) if res.data else None


def save_reminders(profile_id: str, reminders: list[dict]) -> None:
    if not reminders:
        return
    tbl = _table("reminders")
    if tbl is None or not is_uuid(profile_id):
        _MEMORY_REMINDERS.setdefault(profile_id, []).extend(reminders)
        return
    known = {(r.get("title"), str(r.get("reminder_date"))) for r in get_reminders(profile_id)}
    rows = [
        {**r, "profile_id": profile_id, "confirmed": False, "completed": False}
        for r in reminders
        if (r["title"], r["reminder_date"]) not in known
    ]
    if rows:
        _table("reminders").insert(rows).execute()


def save_document_text(profile_id: str, doc_id: str, text: str) -> None:
    if not text:
        return
    tbl = _table("documents")
    if tbl is None or not is_uuid(profile_id):
        _MEMORY_TEXTS.setdefault(profile_id, []).insert(
            0, {"doc_id": doc_id, "title": "Document", "date": "1900-01-01", "text": text}
        )
        return
    try:
        tbl.update({"parsed_text": text[:60000]}).eq("id", doc_id).eq("profile_id", profile_id).execute()
    except Exception as exc:  # e.g. the parsed_text migration has not been run
        print(f"[db] parsed text not saved: {exc}")


def get_profile_name(profile_id: str) -> str:
    tbl = _table("profiles")
    if tbl is None or not is_uuid(profile_id):
        return profile_id
    res = tbl.select("name").eq("id", profile_id).limit(1).execute()
    rows = res.data or []
    return str(rows[0].get("name") or profile_id) if rows else profile_id


def get_profile_details(profile_id: str) -> dict:
    """Return compact health basics for AI context (empty dict if unavailable)."""
    tbl = _table("profile_details")
    if tbl is None or not is_uuid(profile_id):
        return {}
    try:
        res = tbl.select("*").eq("profile_id", profile_id).limit(1).execute()
        rows = res.data or []
        if not rows:
            return {}
        row = rows[0]
        return {
            k: row[k]
            for k in (
                "age",
                "gender",
                "height_cm",
                "weight_kg",
                "blood_group",
                "allergies",
                "conditions",
            )
            if row.get(k) not in (None, "")
        }
    except Exception as exc:
        print(f"[db] profile_details read skipped: {exc}")
        return {}


def get_documents(profile_id: str) -> list[dict]:
    """All documents of a profile in upload order."""
    tbl = _table("documents")
    if tbl is None or not is_uuid(profile_id):
        return list(reversed(_MEMORY_TEXTS.get(profile_id, [])))
    res = tbl.select("*").eq("profile_id", profile_id).order("created_at").execute()
    return [
        {"doc_id": str(r["id"]), "title": r.get("title") or r.get("filename"),
         "date": str(r.get("document_date")), "text": r.get("parsed_text") or ""}
        for r in (res.data or [])
    ]


_MEMORY_CHAT: dict[str, list[dict]] = {}


def get_chat(profile_id: str, limit: int = 30) -> list[dict]:
    """Recent turns, oldest first."""
    tbl = _table("chat_messages")
    if tbl is not None and is_uuid(profile_id):
        try:
            res = (
                tbl.select("*").eq("profile_id", profile_id)
                .order("created_at", desc=True).limit(limit).execute()
            )
            return list(reversed(res.data or []))
        except Exception as exc:  # e.g. the chat migration has not been run
            print(f"[db] chat history not read: {exc}")
    return _MEMORY_CHAT.get(profile_id, [])[-limit:]


def save_chat(profile_id: str, turn: dict) -> None:
    tbl = _table("chat_messages")
    if tbl is not None and is_uuid(profile_id):
        try:
            tbl.insert({**turn, "profile_id": profile_id}).execute()
            return
        except Exception as exc:
            print(f"[db] chat not saved: {exc}")
    _MEMORY_CHAT.setdefault(profile_id, []).append(turn)

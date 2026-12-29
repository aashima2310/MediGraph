"""Nearby care recommendations (Google Maps links) and voice appointment booking.

Uses the existing Sarvam-105B client without requiring Google Places or external
booking APIs. Never fabricates phone numbers, ratings, or clinic addresses —
always returns real clickable Google Maps search links.
"""

import datetime as dt
import json
import os
import re
from typing import Any
from urllib.parse import quote_plus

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


def build_maps_url(query: str, location: str | None = None) -> str:
    clean_query = " ".join((query or "").split())
    clean_loc = " ".join((location or "").split())
    full = f"{clean_query} near {clean_loc}" if clean_loc else f"{clean_query} near me"
    return f"https://www.google.com/maps/search/?api=1&query={quote_plus(full)}"


def _extract_json_object(raw: str) -> dict[str, Any]:
    text = (raw or "").strip()
    fence = re.search(r"```(?:json)?\s*(\{.*?\})\s*```", text, re.DOTALL)
    if fence:
        text = fence.group(1)
    else:
        brace = re.search(r"\{.*\}", text, re.DOTALL)
        if brace:
            text = brace.group(0)
    try:
        parsed = json.loads(text)
        return parsed if isinstance(parsed, dict) else {}
    except (ValueError, TypeError):
        return {}


def _fallback_nearby_links(user_text: str) -> tuple[str, list[dict[str, str]]]:
    lower = (user_text or "").lower()
    loc_match = re.search(r"\b(?:in|near|at)\s+([A-Za-z][A-Za-z\s]{2,24})$", user_text.strip(), re.IGNORECASE)
    location = loc_match.group(1).strip() if loc_match and loc_match.group(1).strip().lower() not in {"me", "here"} else ""

    items: list[tuple[str, str, str]] = []
    if any(w in lower for w in ("pharmacy", "medical store", "chemist", "medicine", "tablet", "dawai", "दवा")):
        items.append(("Nearby Pharmacy / Medical Store", "24 hour pharmacy medical store", "pharmacy"))
    if any(w in lower for w in ("lab", "blood test", "pathology", "diagnostic", "scan", "x-ray", "mri")):
        items.append(("Diagnostic Lab", "blood test diagnostic pathology lab", "lab"))
    if any(w in lower for w in ("heart", "cardiolog", "chest", "bp")):
        items.append(("Cardiologist", "cardiologist clinic", "doctor"))
    elif any(w in lower for w in ("sugar", "diabet", "thyroid", "endocrin", "hba1c")):
        items.append(("Endocrinologist / Diabetologist", "endocrinologist diabetologist clinic", "doctor"))
    elif any(w in lower for w in ("dent", "tooth", "teeth")):
        items.append(("Dentist", "dental clinic", "doctor"))
    elif any(w in lower for w in ("skin", "dermat", "rash")):
        items.append(("Dermatologist", "dermatologist clinic", "doctor"))
    elif any(w in lower for w in ("eye", "ophthalm", "vision")):
        items.append(("Eye Specialist", "eye clinic ophthalmologist", "doctor"))
    elif not items:
        items.append(("General Physician", "general physician doctor clinic", "doctor"))
        items.append(("Nearby Pharmacy", "pharmacy medical store", "pharmacy"))

    links = [
        {
            "type": "maps_link",
            "title": title,
            "subtitle": f"Open live results near {location}" if location else "Open live results near you",
            "category": cat,
            "url": build_maps_url(query, location or None),
        }
        for title, query, cat in items[:3]
    ]
    return location, links


def build_nearby_care_response(
    user_text: str,
    profile_details: dict | None = None,
    chat_history: list[dict] | None = None,
) -> tuple[str, list[dict[str, str]]]:
    """Return (plain_text_answer, google_maps_action_cards)."""
    _, fallback_links = _fallback_nearby_links(user_text)
    try:
        system_prompt = (
            "You are MediGraph, a healthcare navigation assistant. "
            "Extract the type of doctors, diagnostic labs, or medical stores the user is looking for "
            "so we can generate clickable Google Maps search links. "
            "Do NOT invent clinic names, addresses, ratings, or phone numbers. "
            "Return ONLY valid JSON in this format:\n"
            '{"location": "", "summary": "Short 1-2 sentence helpful reply", '
            '"places": [{"title": "Cardiologist", "query": "cardiologist clinic", "category": "doctor"}]}\n'
            "Include 1 to 3 relevant places. category must be doctor, pharmacy, lab, or hospital.\n"
            f"PATIENT CONTEXT: {json.dumps(profile_details or {}, ensure_ascii=False)}"
        )
        response = _get_client().chat.completions(
            model="sarvam-105b-conversations",
            messages=[
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_text},
            ],
            temperature=0.2,
            max_tokens=320,
        )
        parsed = _extract_json_object(response.choices[0].message.content)
        location = str(parsed.get("location") or "").strip()
        if location.lower() in {"me", "here", "current location", "unknown"}:
            location = ""

        places = parsed.get("places")
        actions: list[dict[str, str]] = []
        if isinstance(places, list):
            for place in places[:3]:
                if not isinstance(place, dict):
                    continue
                title = str(place.get("title") or "").strip()
                query = str(place.get("query") or title).strip()
                cat = str(place.get("category") or "doctor").strip().lower()
                if not title or not query:
                    continue
                actions.append(
                    {
                        "type": "maps_link",
                        "title": title,
                        "subtitle": (
                            f"Open live results near {location}"
                            if location
                            else "Open live results near you"
                        ),
                        "category": cat if cat in {"doctor", "pharmacy", "lab", "hospital"} else "doctor",
                        "url": build_maps_url(query, location or None),
                    }
                )
        if not actions:
            actions = fallback_links
        summary = str(parsed.get("summary") or "").strip()
        if not summary:
            summary = (
                "Here are live Google Maps search links for nearby care. "
                "Tap any card below to see ratings, distance, hours, and phone numbers."
            )
        return summary, actions
    except Exception:
        return (
            "Here are live Google Maps search links for nearby care. "
            "Tap any card below to check live ratings, distance, opening hours, and phone numbers.",
            fallback_links,
        )


def _fallback_appointment(user_text: str, today: dt.date) -> dict[str, Any]:
    lower = (user_text or "").lower()
    date = today + dt.timedelta(days=1)
    if "today" in lower or "आज" in lower:
        date = today
    elif "tomorrow" in lower or "कल" in lower:
        date = today + dt.timedelta(days=1)
    else:
        iso_match = re.search(r"\b(\d{4}-\d{2}-\d{2})\b", user_text or "")
        if iso_match:
            try:
                date = dt.date.fromisoformat(iso_match.group(1))
            except ValueError:
                pass

    time_match = re.search(r"\b(\d{1,2}(?::\d{2})?\s*(?:am|pm))\b", user_text or "", re.IGNORECASE)
    time_str = time_match.group(1).upper() if time_match else ""

    doc_match = re.search(r"\b(Dr\.?\s+[A-Za-z]+(?:\s+[A-Za-z]+)?)", user_text or "", re.IGNORECASE)
    provider = doc_match.group(1).strip() if doc_match else "Doctor"
    if not doc_match:
        for specialty, label in (
            ("cardiolog", "Cardiologist"),
            ("dent", "Dentist"),
            ("dermat", "Dermatologist"),
            ("endocrin", "Endocrinologist"),
            ("eye", "Eye Specialist"),
            ("blood test", "Blood Test Lab"),
            ("lab", "Diagnostic Lab"),
        ):
            if specialty in lower:
                provider = label
                break

    title = f"Appointment: {provider}" + (f" ({time_str})" if time_str else "")
    return {
        "type": "appointment",
        "provider": provider,
        "title": title[:120],
        "date": date.isoformat(),
        "time": time_str,
        "location": "",
        "description": f"Requested via MediGraph AI. Call or confirm slot on Google Maps.",
        "maps_url": build_maps_url(provider),
    }


def build_appointment_booking_response(
    user_text: str,
    *,
    today: dt.date | None = None,
    profile_details: dict | None = None,
) -> tuple[str, dict[str, Any]]:
    """Return (plain_text_answer, appointment_action_dict)."""
    ref_day = today or dt.date.today()
    fallback = _fallback_appointment(user_text, ref_day)
    try:
        system_prompt = (
            f"Today is {ref_day.isoformat()} ({ref_day:%A}). "
            "Extract the appointment details requested by the user into ONLY valid JSON:\n"
            '{"provider": "Dr. Sharma or specialty", "date": "YYYY-MM-DD", '
            '"time": "10:00 AM or empty", "location": "city/area or empty", '
            '"notes": "brief reason or empty"}\n'
            "Resolve relative dates like today, tomorrow, or next Monday from today's date."
        )
        response = _get_client().chat.completions(
            model="sarvam-105b-conversations",
            messages=[
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_text},
            ],
            temperature=0.1,
            max_tokens=220,
        )
        parsed = _extract_json_object(response.choices[0].message.content)
        provider = str(parsed.get("provider") or fallback["provider"]).strip()
        raw_date = str(parsed.get("date") or fallback["date"]).strip()
        try:
            iso_date = dt.date.fromisoformat(raw_date).isoformat()
        except ValueError:
            iso_date = fallback["date"]
        time_str = str(parsed.get("time") or fallback["time"]).strip()
        location = str(parsed.get("location") or "").strip()
        notes = str(parsed.get("notes") or "").strip()

        title = f"Appointment: {provider}" + (f" ({time_str})" if time_str else "")
        desc_parts = [
            if_part
            for if_part in (
                notes,
                f"Location: {location}" if location else "",
                "Confirm the exact slot with the clinic using the Google Maps link.",
            )
            if if_part
        ]
        action = {
            "type": "appointment",
            "provider": provider,
            "title": title[:120],
            "date": iso_date,
            "time": time_str,
            "location": location,
            "description": " · ".join(desc_parts),
            "maps_url": build_maps_url(provider, location or None),
        }
        answer = (
            f"I've drafted an appointment reminder for {provider} on {iso_date}"
            + (f" at {time_str}" if time_str else "")
            + ". Tap Confirm below to lock it into your reminders, or open Google Maps to call and book your slot directly."
        )
        return answer, action
    except Exception:
        answer = (
            f"I've drafted an appointment reminder for {fallback['provider']} on {fallback['date']}"
            + (f" at {fallback['time']}" if fallback["time"] else "")
            + ". Tap Confirm below to lock it in, or open Google Maps to call and book directly."
        )
        return answer, fallback

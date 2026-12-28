import base64
import json
import os
import re
from dotenv import load_dotenv
from sarvamai import SarvamAI

load_dotenv()
client = SarvamAI(api_subscription_key=os.environ["SARVAM_API_KEY"])

BULBUL_SPEAKERS = {
    "en-IN": "simran_en_customer",
    "hi-IN": "aparna_hi_customer",
}


def transcribe_audio(audio_path: str, mode: str = "codemix") -> str:
    """1. Speech-to-Text (Saaras v4)"""
    with open(audio_path, "rb") as f:
        response = client.speech_to_text.transcribe(
            file=f,
            model="saaras:v4",
            mode=mode,
            keyterms=["Hemoglobin", "HbA1c", "Cholesterol", "Vitamin D", "Paracetamol", "MediGraph"],
        )
    return response.transcript


def route_question(user_text: str, chat_history: list[dict] | None = None) -> str:
    """2. Intent & Safety Router (Sarvam Prism)"""
    state_text = user_text
    if chat_history:
        recent = chat_history[-4:]
        history_lines = "\n".join(
            f"{m.get('role', 'user').upper()}: {m.get('content', '')}" for m in recent
        )
        state_text = f"RECENT CONVERSATION:\n{history_lines}\n\nCURRENT MESSAGE:\n{user_text}"

    response = client.decisions.create(
        model="sarvam-prism",
        state=state_text,
        questions={
            "intent": {
                "type": "choice",
                "instructions": "Classify the user's current message into the single best category.",
                "criteria": {
                    "fact_lookup": "User is asking for their own recorded lab result, report value, medicine, date, or a follow-up about their own records.",
                    "comparison": "User wants to compare their own test values or reports across multiple dates.",
                    "reminder_action": "User is asking about their saved reminders, upcoming follow-ups, tasks, or appointments.",
                    "general_health_info": "User is asking a general educational medical question (e.g., what a normal hemoglobin range is, what HbA1c measures, what Vitamin D does) without asking for personal diagnosis or prescriptions.",
                    "medical_advice_refusal": "User is asking for a personal medical diagnosis, treatment plan, medicine recommendation, dosage, or whether to start/stop a medicine.",
                },
            },
        },
    )
    return response.answers["intent"].choice


def _build_messages(system_prompt: str, user_text: str, chat_history: list[dict] | None) -> list[dict]:
    msgs = [{"role": "system", "content": system_prompt}]
    if chat_history:
        for turn in chat_history[-8:]:
            role = turn.get("role")
            content = str(turn.get("content") or "").strip()
            if role in ("user", "assistant") and content:
                msgs.append({"role": role, "content": content})
    msgs.append({"role": "user", "content": user_text})
    return msgs


def answer_with_sources(
    user_text: str,
    context_facts: list[dict],
    chat_history: list[dict] | None = None,
) -> str:
    """3a. Grounded RAG Answer from patient records (Sarvam-105B Conversations)"""
    compact_facts = [
        {
            "name": f.get("name"),
            "value": f.get("value"),
            "unit": f.get("unit"),
            "ref_range": f.get("ref_range"),
            "date": f.get("date"),
            "doc_id": f.get("doc_id"),
            "page": f.get("page"),
        }
        for f in context_facts
    ]
    context_str = json.dumps(compact_facts, indent=2)

    system_instructions = (
        "You are MediGraph, a personal medical record assistant. "
        "You DO NOT diagnose diseases or prescribe/change medications. "
        "Answer ONLY what the user specifically asked—do NOT list unrelated lab tests from the report. "
        "Use ONLY the retrieved medical records below for the patient's own values. "
        "For every patient fact you mention, cite its exact source inline as [doc_id, page]. "
        "If the user also asks whether their value is in range, compare it to the record's ref_range (or briefly note standard adult educational reference ranges with a note to confirm with a doctor). "
        "If the requested test is not in the records, clearly say you do not have that record and do not invent values or citations.\n\n"
        f"RETRIEVED RECORDS:\n{context_str}"
    )

    response = client.chat.completions(
        model="sarvam-105b-conversations",
        messages=_build_messages(system_instructions, user_text, chat_history),
        temperature=0.2,
        max_tokens=512,
    )
    return response.choices[0].message.content.strip()


def answer_general_health(
    user_text: str,
    chat_history: list[dict] | None = None,
) -> str:
    """3b. General educational medical Q&A (no personal diagnosis or prescriptions)"""
    system_instructions = (
        "You are MediGraph, a helpful medical information assistant. "
        "Answer general educational health questions clearly and concisely (for example, standard reference ranges for lab tests or what a biomarker measures). "
        "Never diagnose the user or recommend/change medications or dosages. "
        "Include one brief sentence reminding the user that lab reference ranges vary by lab, age, and sex, and to consult their doctor for personal interpretation."
    )

    response = client.chat.completions(
        model="sarvam-105b-conversations",
        messages=_build_messages(system_instructions, user_text, chat_history),
        temperature=0.3,
        max_tokens=512,
    )
    return response.choices[0].message.content.strip()


def answer_reminders(
    user_text: str,
    reminders: list[dict],
    chat_history: list[dict] | None = None,
) -> str:
    """3c. Answer questions about saved reminders/follow-up tasks"""
    compact = [
        {
            "title": r.get("title"),
            "description": r.get("description"),
            "reminder_date": r.get("reminder_date"),
            "confirmed": r.get("confirmed"),
            "completed": r.get("completed"),
        }
        for r in reminders
    ]
    system_instructions = (
        "You are MediGraph, a personal health record assistant. "
        "Answer the user's question about their reminders and follow-ups using ONLY the saved reminders list below. "
        "Include the title, date, and whether each reminder is confirmed or completed. "
        "If the list is empty, clearly tell them they have no reminders saved yet and can add one in the Tasks tab.\n\n"
        f"SAVED REMINDERS:\n{json.dumps(compact, indent=2)}"
    )

    response = client.chat.completions(
        model="sarvam-105b-conversations",
        messages=_build_messages(system_instructions, user_text, chat_history),
        temperature=0.2,
        max_tokens=400,
    )
    return response.choices[0].message.content.strip()


def select_cited_sources(
    answer_en: str,
    query: str,
    context_facts: list[dict],
) -> list[dict]:
    """Return ONLY the specific facts cited or referenced in the answer."""
    if not context_facts:
        return []

    lower_answer = (answer_en or "").lower()
    lower_query = (query or "").lower()

    no_record_phrases = (
        "do not have that record",
        "don't have that record",
        "no matching record",
        "not in the records",
        "do not have any retrieved medical records",
    )
    if any(p in lower_answer for p in no_record_phrases):
        return []

    cited_pairs: set[tuple[str, int]] = set()
    for match in re.finditer(r"\[([A-Za-z0-9_-]+)\s*,\s*(?:page\s*)?(\d+)\]", answer_en or "", re.IGNORECASE):
        cited_pairs.add((match.group(1), int(match.group(2))))

    def _name_matches(fact: dict, text: str) -> bool:
        name = str(fact.get("name") or "").strip().lower()
        if not name:
            return False
        if name in text:
            return True
        tokens = [t for t in re.split(r"[^a-z0-9]+", name) if len(t) >= 3]
        return bool(tokens) and any(t in text for t in tokens)

    if cited_pairs:
        doc_page_matches = [
            f for f in context_facts
            if (str(f.get("doc_id") or ""), int(f.get("page") or 1)) in cited_pairs
        ]
        exact = [
            f for f in doc_page_matches
            if _name_matches(f, lower_answer) or _name_matches(f, lower_query)
        ]
        if exact:
            return exact[:5]
        if doc_page_matches:
            return doc_page_matches[:3]

    name_in_answer = [f for f in context_facts if _name_matches(f, lower_answer)]
    if name_in_answer:
        return name_in_answer[:5]

    return []


def translate_answer(text: str, target_lang: str = "hi-IN") -> str:
    """4. Translation (Mayura v1)"""
    if target_lang == "en-IN":
        return text

    response = client.text.translate(
        input=text[:950],
        source_language_code="auto",
        target_language_code=target_lang,
        model="mayura:v1",
        mode="modern-colloquial",
        numerals_format="international",
    )
    return response.translated_text


def clean_for_tts(text: str) -> str:
    """Remove [doc_id, page] tags and markdown symbols before speaking."""
    cleaned = re.sub(r"\[[A-Za-z0-9_-]+\s*,\s*(?:page\s*)?\d+\]", "", text or "", flags=re.IGNORECASE)
    cleaned = re.sub(r"[*_`#]+", "", cleaned)
    cleaned = re.sub(r"\s+", " ", cleaned).strip()
    return cleaned[:2400]


def generate_speech(text: str, target_lang: str = "hi-IN", output_path: str = "output.wav") -> str | None:
    """5. Text-to-Speech (Bulbul v4 Flash)"""
    spoken = clean_for_tts(text)
    if not spoken:
        return None

    speaker = BULBUL_SPEAKERS.get(target_lang, "aparna_hi_customer")
    base_kwargs = {
        "text": spoken,
        "language_code": target_lang,
        "model": "bulbul:v4-flash",
        "speaker": speaker,
    }

    try:
        try:
            response = client.text_to_speech.convert(
                **base_kwargs,
                enable_preprocessing=True,
            )
        except TypeError:
            response = client.text_to_speech.convert(**base_kwargs)

        audio_bytes = base64.b64decode(response.audios[0])
        os.makedirs(os.path.dirname(output_path) or ".", exist_ok=True)
        with open(output_path, "wb") as f:
            f.write(audio_bytes)
        return output_path
    except Exception as exc:
        print(f"[qa_voice] Bulbul TTS failed ({target_lang}): {exc}")
        return None


def run_qa_pipeline(
    context_facts: list[dict],
    user_text: str | None = None,
    audio_path: str | None = None,
    target_lang: str = "hi-IN",
    output_audio: str | None = None,
    reminders: list[dict] | None = None,
    chat_history: list[dict] | None = None,
) -> dict:
    """End-to-end Pipeline 2 orchestrator."""
    query = transcribe_audio(audio_path) if audio_path else (user_text or "").strip()
    intent = route_question(query, chat_history=chat_history)

    cited_sources: list[dict] = []
    if intent == "medical_advice_refusal":
        answer = (
            "I can only organize your medical records and share general health information—"
            "I cannot diagnose conditions or recommend medicines. Please consult your doctor."
        )
    elif intent == "general_health_info":
        answer = answer_general_health(query, chat_history=chat_history)
    elif intent == "reminder_action":
        answer = answer_reminders(query, reminders or [], chat_history=chat_history)
    else:
        answer = answer_with_sources(query, context_facts, chat_history=chat_history)
        cited_sources = select_cited_sources(answer, query, context_facts)

    final_text = translate_answer(answer, target_lang=target_lang)
    saved_audio = (
        generate_speech(final_text, target_lang=target_lang, output_path=output_audio)
        if output_audio
        else None
    )

    return {
        "query": query,
        "intent": intent,
        "answer_en": answer,
        "answer_translated": final_text,
        "sources": cited_sources,
        "audio_path": saved_audio,
    }
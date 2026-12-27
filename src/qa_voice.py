import base64
import json
import os
from dotenv import load_dotenv
from sarvamai import SarvamAI

load_dotenv()
client = SarvamAI(api_subscription_key=os.environ["SARVAM_API_KEY"])


def transcribe_audio(audio_path: str, mode: str = "codemix") -> str:
    """1. Speech-to-Text (Saaras v4)"""
    with open(audio_path, "rb") as f:
        response = client.speech_to_text.transcribe(
            file=f,
            model="saaras:v4",
            mode=mode,
            keyterms=["Hemoglobin", "HbA1c", "Cholesterol", "Paracetamol", "MediGraph"],
        )
    return response.transcript


def route_question(user_text: str) -> str:
    """2. Intent & Safety Router (Sarvam Prism)"""
    response = client.decisions.create(
        model="sarvam-prism",
        state=user_text,
        questions={
            "intent": {
                "type": "choice",
                "instructions": "Classify the user's medical record query into one category.",
                "criteria": {
                    "fact_lookup": "User is asking for a specific lab result, medicine, date, or fact from their records.",
                    "comparison": "User wants to compare test values or reports across multiple dates.",
                    "reminder_action": "User wants to set, check, or confirm a follow-up reminder or appointment.",
                    "medical_advice_refusal": "User is asking for a medical diagnosis, treatment advice, or whether to start/stop a medicine.",
                },
            },
        },
    )
    return response.answers["intent"].choice


def answer_with_sources(user_text: str, context_facts: list[dict]) -> str:
    """3. Grounded RAG Answer (Sarvam-105B Conversations)"""
    context_str = json.dumps(context_facts, indent=2)

    system_instructions = (
        "You are MediGraph, a personal medical record assistant. "
        "You DO NOT diagnose diseases or prescribe/change medications. "
        "Answer the user's question concisely using ONLY the retrieved medical records below. "
        "For every fact you mention, cite its source as [doc_id, page]. "
        "If the answer is not in the records, clearly say you do not have that record.\n\n"
        f"RETRIEVED RECORDS:\n{context_str}"
    )

    response = client.chat.completions(
        model="sarvam-105b-conversations",
        messages=[
            {"role": "system", "content": system_instructions},
            {"role": "user", "content": user_text},
        ],
        temperature=0.3,
        max_tokens=512,
    )
    return response.choices[0].message.content.strip()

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


def generate_speech(text: str, target_lang: str = "hi-IN", output_path: str = "output.wav") -> str:
    """5. Text-to-Speech (Bulbul v4 Flash)"""
    speaker = "simran_en_customer" if target_lang == "en-IN" else "aparna_hi_customer"
    response = client.text_to_speech.convert(
        text=text,
        language_code=target_lang,
        model="bulbul:v4-flash",
        speaker=speaker,
    )
    audio_bytes = base64.b64decode(response.audios[0])
    with open(output_path, "wb") as f:
        f.write(audio_bytes)
    return output_path


def run_qa_pipeline(
    context_facts: list[dict],
    user_text: str | None = None,
    audio_path: str | None = None,
    target_lang: str = "hi-IN",
    output_audio: str = "output.wav",
) -> dict:
    """End-to-end Pipeline 2 orchestrator."""
    query = transcribe_audio(audio_path) if audio_path else user_text
    intent = route_question(query)

    if intent == "medical_advice_refusal":
        answer = "I can only organize your medical records and cannot give medical advice. Please consult your doctor."
    else:
        answer = answer_with_sources(query, context_facts)

    final_text = translate_answer(answer, target_lang=target_lang)
    saved_audio = generate_speech(final_text, target_lang=target_lang, output_path=output_audio)

    return {
        "query": query,
        "intent": intent,
        "answer_en": answer,
        "answer_translated": final_text,
        "audio_path": saved_audio,
    }


if __name__ == "__main__":
    dummy_facts = [
        {"name": "Hemoglobin", "value": 13.5, "unit": "g/dL", "date": "2026-10-12", "doc_id": "doc_01", "page": 1},
        {"name": "HbA1c", "value": 5.8, "unit": "%", "date": "2026-10-12", "doc_id": "doc_01", "page": 2},
    ]

    result = run_qa_pipeline(
        context_facts=dummy_facts,
        user_text="Mera last hemoglobin kitna tha?",
        target_lang="hi-IN",
        output_audio="output.wav",
    )
    print(json.dumps(result, indent=2, ensure_ascii=False))
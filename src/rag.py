"""Pick the parts of parsed documents that best match a question (keyword ranking)."""
import re

from src.naming import test_keys


def _words(text: str) -> set[str]:
    return {w for w in re.findall(r"\w+", text.lower()) if len(w) > 2} | test_keys(text)


def _chunks(text: str, size: int = 900):
    buffer = ""
    for para in re.split(r"\n\s*\n", text):
        para = para.strip()
        while para:
            part, para = para[:size], para[size:]
            if buffer and len(buffer) + len(part) > size:
                yield buffer
                buffer = ""
            buffer = f"{buffer}\n{part}".strip()
    if buffer:
        yield buffer


def select_notes(query: str, documents: list[dict], budget: int = 6000) -> list[dict]:
    """documents are newest first: {doc_id, title, date, text}."""
    wanted = _words(query)
    ranked = [
        (len(wanted & _words(chunk)), -position, {**doc, "text": chunk})
        for position, doc in enumerate(documents)
        for chunk in _chunks(doc.get("text") or "")
    ]
    ranked.sort(key=lambda r: (r[0], r[1]), reverse=True)
    picked, used = [], 0
    for _, _, note in ranked:
        if used + len(note["text"]) > budget:
            break
        picked.append(note)
        used += len(note["text"])
    return picked

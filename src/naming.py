"""Readable citations, plain-text answers and Indian lab-test aliases."""
import datetime as dt
import re

# Fasting and post-prandial sugar are different tests, so they stay separate.
ALIASES = {
    "hemoglobin": ["hemoglobin", "haemoglobin", "hb", "hgb", "\u0939\u0940\u092e\u094b\u0917\u094d\u0932\u094b\u092c\u093f\u0928"],
    "fasting blood sugar": ["fasting blood sugar", "fasting blood glucose", "fasting plasma glucose", "fasting glucose", "fasting sugar", "fbs", "fbg"],
    "post prandial blood sugar": ["post prandial", "postprandial", "ppbs", "pp sugar"],
    "hba1c": ["hba1c", "glycated hemoglobin", "glycosylated hemoglobin", "glycosylated haemoglobin"],
    "vitamin d": ["vitamin d", "vit d", "25-oh vitamin d", "25 hydroxy vitamin d"],
    "vitamin b12": ["vitamin b12", "vit b12", "b12"],
    "tsh": ["tsh", "thyroid stimulating hormone"],
    "platelet count": ["platelet count", "platelets", "plt"],
    "wbc count": ["wbc", "tlc", "total leucocyte count", "total leukocyte count"],
}


def test_keys(text: str) -> set[str]:
    """Canonical names of the lab tests mentioned in a piece of text."""
    lowered = (text or "").lower()
    found = []
    for key, names in ALIASES.items():
        for name in names:
            for match in re.finditer(rf"(?<![a-z0-9]){re.escape(name)}(?![a-z0-9])", lowered):
                found.append((match.start(), match.end(), key))
    # "glycated hemoglobin" is HbA1c, not also hemoglobin: the longer match wins.
    return {
        key for start, end, key in found
        if not any(s <= start and end <= e and e - s > end - start for s, e, _ in found)
    }


def _pretty_date(iso: str) -> str:
    try:
        day = dt.date.fromisoformat(str(iso))
    except ValueError:
        return ""
    return "" if day.year <= 1900 else f"{day.day} {day:%b %Y}"


def label_documents(documents: list[dict]) -> dict[str, dict]:
    """documents are in upload order. Returns {doc_id: {tag, name, upload_number}}."""
    titles = [str(d.get("title") or "Document") for d in documents]
    labels = {}
    for number, (doc, title) in enumerate(zip(documents, titles), start=1):
        clean = re.sub(r"[\[\]]", "", title)
        if titles.count(title) > 1:
            clean = f"{clean} #{number}"
        date = _pretty_date(doc.get("date"))
        labels[doc["doc_id"]] = {
            "tag": f"D{number}", "upload_number": number,
            "name": f"{clean}, {date}" if date else clean,
        }
    return labels


def readable(answer: str, labels: dict[str, dict]) -> str:
    """Turn [D1, 2] / [D1, notes] tags into document names and drop any raw ids."""
    names = {v["tag"].lower(): v["name"] for v in labels.values()}

    def swap(match):
        name = names.get(match.group(1).lower())
        if not name:
            return ""
        page = match.group(2)
        return f"[{name}]" if page.lower() == "notes" else f"[{name}, page {page}]"

    text = re.sub(r"\[(D\d+)\s*,\s*(?:page\s*)?(\d+|notes)\]", swap, answer or "", flags=re.IGNORECASE)
    text = re.sub(r"\(?\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b\)?", "", text)
    text = re.sub(r"\[\s*,[^\]]*\]", "", text)
    return plain_text(text)


def plain_text(text: str) -> str:
    """The app shows plain text, so remove markdown."""
    text = re.sub(r"(?m)^\s*\|?[\s:|-]{3,}\|?\s*$\n?", "", text or "")
    text = re.sub(r"(?m)^\s{0,3}#{1,6}\s*", "", text)
    text = re.sub(r"(?m)^(\s*)[*+-]\s+", "\\1\u2022 ", text)
    text = re.sub(r"\*\*|__|`|(?<!\w)\*|\*(?!\w)", "", text)
    text = re.sub(r"(?m)^\|\s*|\s*\|$", "", text)
    return re.sub(r"[ \t]{2,}", " ", text).strip()

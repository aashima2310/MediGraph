"""Turn follow-up instructions into unconfirmed reminders."""
import calendar
import datetime as dt
import re

from src.validator import normalize_date


def _add_months(day: dt.date, months: int) -> dt.date:
    total = day.month - 1 + months
    year, month = day.year + total // 12, total % 12 + 1
    return day.replace(year=year, month=month, day=min(day.day, calendar.monthrange(year, month)[1]))


def build_reminders(result: dict) -> list[dict]:
    result = result if isinstance(result, dict) else {}
    base_text = normalize_date(result.get("report_date"))
    base = dt.date.fromisoformat(base_text) if base_text else None
    reminders = []
    for item in result.get("follow_ups") or []:
        if not isinstance(item, dict):
            continue
        text = str(item.get("instruction") or "").strip()
        if not text:
            continue
        due_text = normalize_date(item.get("due_date"))
        due = dt.date.fromisoformat(due_text) if due_text else None
        note = "Suggested from your uploaded document. Check the date before confirming."
        if due is None:
            number = re.search(r"\d+", str(item.get("after_number") or ""))
            unit = str(item.get("after_unit") or "").lower()
            if not number or not base:
                continue  # never invent a date
            count = int(number.group())
            if count > 120:
                continue
            if unit.startswith("day"):
                due = base + dt.timedelta(days=count)
            elif unit.startswith("week"):
                due = base + dt.timedelta(weeks=count)
            elif unit.startswith("month"):
                due = _add_months(base, count)
            else:
                continue
        reminders.append({"title": text[:120], "description": note, "reminder_date": due.isoformat()})
    return reminders

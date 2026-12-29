import unittest
from unittest.mock import patch

from src.care_finder import (
    _fallback_appointment,
    _fallback_nearby_links,
    build_maps_url,
)
from src.insights import compare_test, detect_conflicts, split_visit_prep
from src.naming import label_documents, readable, test_keys
from src.qa_voice import clean_for_tts, select_cited_sources
from src.rag import select_notes
from src.reminders import build_reminders
from src.validator import normalize_date, normalize_unit, normalize_value, validate_facts


class InsightsTests(unittest.TestCase):
    def test_compare_parses_stringified_numeric_values(self):
        facts = [
            {
                "profile_id": "p1",
                "type": "lab",
                "name": "Hemoglobin",
                "value": "12.1",
                "unit": "g/dL",
                "ref_range": "12.0-15.5",
                "date": "2026-10-12",
                "doc_id": "d1",
                "page": 1,
                "box": [],
                "confidence": 0.95,
                "status": "confirmed",
            },
            {
                "profile_id": "p1",
                "type": "lab",
                "name": "Hemoglobin",
                "value": "13.5",
                "unit": "g/dL",
                "ref_range": "12.0-15.5",
                "date": "2026-12-15",
                "doc_id": "d2",
                "page": 1,
                "box": [],
                "confidence": 0.96,
                "status": "confirmed",
            },
        ]
        res = compare_test(facts, "hemoglobin")
        self.assertTrue(res["comparable"])
        self.assertEqual(res["delta"], 1.4)
        self.assertEqual(res["trend"], "increasing")
        self.assertEqual(len(res["history"]), 2)

    def test_compare_handles_incomparable_units(self):
        facts = [
            {"name": "Glucose", "value": "5.5", "unit": "mmol/L", "date": "2026-01-01"},
            {"name": "Glucose", "value": "100", "unit": "mg/dL", "date": "2026-02-01"},
        ]
        res = compare_test(facts, "Glucose")
        self.assertFalse(res["comparable"])

    def test_detect_conflicts_numeric_equivalence_and_sentinel_date(self):
        facts = [
            {"name": "HbA1c", "value": "6", "unit": "%", "date": "2026-10-01", "doc_id": "d1", "status": "confirmed"},
            {"name": "HbA1c", "value": "6.0", "unit": "%", "date": "2026-10-01", "doc_id": "d2", "status": "confirmed"},
            {"name": "TSH", "value": "2.1", "unit": "mIU/L", "date": "1900-01-01", "doc_id": "d3", "status": "confirmed"},
        ]
        alerts = detect_conflicts(facts)
        types = [a["conflict_type"] for a in alerts]
        self.assertIn("duplicate_record", types)
        self.assertIn("needs_review", types)
        self.assertNotIn("value_mismatch", types)

    def test_split_visit_prep_variants(self):
        s1, q1 = split_visit_prep("Summary line.\nQUESTIONS:\n- First?\n2. Second?")
        self.assertEqual(s1, "Summary line.")
        self.assertEqual(q1, ["First?", "Second?"])

        s2, q2 = split_visit_prep("## Summary\nStable.\n\n**Questions to Ask the Doctor:**\n• Any retest?")
        self.assertIn("Stable.", s2)
        self.assertEqual(q2, ["Any retest?"])


class ValidatorAndHelpersTests(unittest.TestCase):
    def test_normalizers(self):
        self.assertEqual(normalize_date("15/12/2026"), "2026-12-15")
        self.assertEqual(normalize_unit("gm/dl"), "g/dL")
        self.assertEqual(normalize_value("1,200"), 1200.0)
        self.assertEqual(normalize_value("Negative"), "Negative")

    def test_validate_facts_multi_schema(self):
        result = {
            "report_date": "12-10-2026",
            "lab_results": [{"test_name": "Hb", "value": "12.5", "unit": "gm/dl", "ref_range": "12-15"}],
            "medicines": [{"medicine_name": "Paracetamol", "dosage": "500 mg", "frequency": "BD", "duration": "5 days"}],
            "diagnoses": [{"diagnosis": "Viral fever"}],
            "bill_items": [{"item": "CBC", "amount": "450"}],
        }
        annotations = {
            "lab_results": [{"value": {"confidence": 0.92, "sources": [{"page_num": 2, "bbox_norm": [0.1, 0.2, 0.5, 0.3]}]}}]
        }
        facts = validate_facts(result, annotations, profile_id="p1", doc_id="d1")
        types = {f.type for f in facts}
        self.assertEqual(types, {"lab", "medicine", "admission", "bill"})
        lab = next(f for f in facts if f.type == "lab")
        self.assertEqual(lab.page, 2)
        self.assertEqual(lab.unit, "g/dL")
        self.assertEqual(lab.status, "auto_extracted")

    def test_reminders_and_rag_and_naming(self):
        rems = build_reminders({
            "report_date": "2026-10-01",
            "follow_ups": [{"instruction": "Repeat HbA1c", "after_number": "3", "after_unit": "months"}],
        })
        self.assertEqual(rems[0]["reminder_date"], "2027-01-01")
        self.assertEqual(test_keys("My Hb was checked"), {"hemoglobin"})
        self.assertEqual(test_keys("Glycated hemoglobin"), {"hba1c"})
        labels = label_documents([{"doc_id": "11111111-1111-1111-1111-111111111111", "title": "Lab", "date": "2026-10-01"}])
        out = readable("Value is 12 [D1, 2]", labels)
        self.assertIn("[Lab, 1 Oct 2026, page 2]", out)
        notes = select_notes("vitamin d", [{"doc_id": "d1", "title": "Note", "date": "2026-10-01", "text": "Vitamin D low."}])
        self.assertEqual(len(notes), 1)

    def test_qa_helpers(self):
        self.assertEqual(clean_for_tts("Hello **world** [D1, 2]"), "Hello world")
        facts = [
            {"name": "Hemoglobin", "value": "13.2", "unit": "g/dL", "doc_id": "D1", "page": 1},
            {"name": "Vitamin D", "value": "22", "unit": "ng/mL", "doc_id": "D1", "page": 1},
        ]
        cited = select_cited_sources("Your Hb is 13.2 [D1, 1].", "What is my Hb?", facts)
        self.assertEqual(len(cited), 1)
        self.assertEqual(cited[0]["name"], "Hemoglobin")


class ApiTests(unittest.TestCase):
    def test_endpoints_without_sarvam_key(self):
        from fastapi.testclient import TestClient
        import src.api as api

        client = TestClient(api.app)
        self.assertEqual(client.get("/health").status_code, 200)

        sample_facts = [
            {
                "id": "f1", "profile_id": "p1", "type": "lab", "name": "Hemoglobin",
                "value": "12.0", "unit": "g/dL", "ref_range": "12-15",
                "date": "2026-10-01", "doc_id": "d1", "page": 1,
                "box": [], "confidence": 0.9, "status": "confirmed",
            },
            {
                "id": "f2", "profile_id": "p1", "type": "lab", "name": "Hemoglobin",
                "value": "13.2", "unit": "g/dL", "ref_range": "12-15",
                "date": "2026-11-01", "doc_id": "d2", "page": 1,
                "box": [], "confidence": 0.95, "status": "confirmed",
            },
        ]
        with (
            patch.object(api, "get_supabase", return_value=None),
            patch.object(api, "get_facts", return_value=sample_facts),
            patch.object(api, "get_documents", return_value=[{"doc_id": "d1", "title": "Oct", "date": "2026-10-01", "text": ""}]),
            patch.object(api, "generate_visit_prep", return_value="Summary here.\nQUESTIONS:\n- Retest in 3 months?"),
        ):
            cmp_res = client.get("/compare/p1/Hemoglobin").json()
            self.assertEqual(cmp_res["delta"], 1.2)
            self.assertEqual(cmp_res["trend"], "increasing")
            self.assertEqual(len(cmp_res["values"]), 2)

            vp_res = client.post("/visit-prep/p1").json()
            self.assertEqual(vp_res["summary"], "Summary here.")
            self.assertEqual(vp_res["questions"], ["Retest in 3 months?"])
            self.assertEqual(len(vp_res["facts"]), 2)

    def test_cors_and_auth_guards(self):
        from fastapi.testclient import TestClient
        import src.api as api

        client = TestClient(api.app)
        fake_sb = object()
        with patch.object(api, "get_supabase", return_value=fake_sb):
            self.assertEqual(client.get("/timeline/p1").status_code, 401)
            with patch.object(api, "reminder_profile_id", return_value=None):
                self.assertEqual(client.post("/reminders/confirm", json={"task_id": "missing"}).status_code, 404)

    def test_graph_endpoints_on_main_api(self):
        from fastapi.testclient import TestClient
        import src.api as api
        import src.neo4j_sync as ns

        client = TestClient(api.app)
        sample_facts = [
            {
                "id": "f1", "profile_id": "p1", "type": "lab", "name": "Hemoglobin",
                "value": "13.2", "unit": "g/dL", "ref_range": "12-15",
                "date": "2026-11-01", "doc_id": "d1", "page": 1,
                "box": [], "confidence": 0.95, "status": "confirmed",
            },
        ]
        sample_docs = [{"doc_id": "d1", "title": "Nov Lab", "date": "2026-11-01", "text": ""}]
        with (
            patch.object(api, "get_supabase", return_value=None),
            patch.object(api, "get_profile_name", return_value="Riya"),
            patch.object(api, "get_documents", return_value=sample_docs),
            patch.object(api, "get_facts", return_value=sample_facts),
            patch.object(ns, "get_graph_repo", return_value=None),
        ):
            res = client.get("/graph/p1")
            self.assertEqual(res.status_code, 200)
            body = res.json()
            self.assertEqual(body["backend"], "supabase")
            self.assertEqual(len(body["nodes"]), 4)
            self.assertEqual({e["relation"] for e in body["edges"]}, {"HAS_DOCUMENT", "HAS_RESULT", "MEASURES"})

            sync_res = client.post("/graph/sync/p1")
            self.assertEqual(sync_res.status_code, 200)
            self.assertEqual(sync_res.json()["status"], "skipped")

    def test_care_finder_maps_links_and_appointment_fallback(self):
        import datetime as dt

        url = build_maps_url("cardiologist clinic", "Indore")
        self.assertIn("google.com/maps/search/?api=1&query=", url)
        self.assertIn("Indore", url)

        loc, links = _fallback_nearby_links("Find a pharmacy near Indore")
        self.assertEqual(loc, "Indore")
        self.assertEqual(links[0]["type"], "maps_link")
        self.assertEqual(links[0]["category"], "pharmacy")
        self.assertIn("google.com/maps/search", links[0]["url"])

        appt = _fallback_appointment(
            "Book appointment with Dr. Sharma tomorrow at 10:30 AM",
            today=dt.date(2026, 12, 29),
        )
        self.assertEqual(appt["type"], "appointment")
        self.assertEqual(appt["date"], "2026-12-30")
        self.assertEqual(appt["time"], "10:30 AM")
        self.assertIn("Dr. Sharma", appt["title"])
        self.assertIn("google.com/maps/search", appt["maps_url"])

    def test_qa_ask_returns_nearby_actions(self):
        from fastapi.testclient import TestClient
        import src.api as api

        client = TestClient(api.app)
        fake_res = {
            "query": "Find a medical store near me",
            "intent": "find_nearby_care",
            "answer_en": "Here are nearby medical stores.",
            "answer_translated": "Here are nearby medical stores.",
            "sources": [],
            "actions": [
                {
                    "type": "maps_link",
                    "title": "Nearby Pharmacy",
                    "subtitle": "Open live results near you",
                    "category": "pharmacy",
                    "url": "https://www.google.com/maps/search/?api=1&query=pharmacy+near+me",
                }
            ],
            "audio_path": None,
        }
        with (
            patch.object(api, "get_supabase", return_value=None),
            patch.object(api, "run_qa_pipeline", return_value=fake_res),
        ):
            r = client.post(
                "/qa/ask",
                json={"text": "Find a medical store near me", "language": "en", "profile_id": "p1"},
            )
            self.assertEqual(r.status_code, 200)
            data = r.json()
            self.assertEqual(data["intent"], "find_nearby_care")
            self.assertEqual(len(data["actions"]), 1)
            self.assertIn("google.com/maps/search", data["actions"][0]["url"])


if __name__ == "__main__":
    unittest.main()

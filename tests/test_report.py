import json
from pathlib import Path
import tempfile
import unittest

from unittest.mock import patch
from tools.report import load, main, render

class Report(unittest.TestCase):
    def records(self):
        sample = dict(meanFps=60, p50Ms=16, p95Ms=18, p99Ms=20)
        return [dict(schema=2, run="scene", route='</summary><script>alert(1)</script>', engine="test", quality="test", viewport=[1280,720], studio=True, seconds=5, warmup=1.5, index=1, pair=dict(order="AB", A=sample, B=sample.copy()))]

    def read(self, rows):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "rows.json"
            p.write_text(json.dumps(rows), encoding="utf-8")
            return load(p)

    def test_inert_metadata(self):
        page = render(self.read(self.records()))
        self.assertIn("&lt;script&gt;", page)
        self.assertNotIn("<script>", page)
        self.assertIn("Content-Security-Policy", page)
        self.assertIn("paired median Δ +0.000", page)

    def test_duplicate_rejected(self):
        row = self.records()
        with self.assertRaises(ValueError):
            self.read(row * 2)

    def test_invalid_metrics_rejected(self):
        rows = self.records()
        rows[0]["pair"]["A"]["p95Ms"] = float("nan")
        with self.assertRaises(ValueError):
            self.read(rows)

    def test_unmatched_contexts_are_not_pooled(self):
        rows = self.records() * 2
        rows[1] = {**rows[1], "viewport": [1920,1080]}
        self.assertEqual(len(self.read(rows)), 2)

    def test_schema3_and_schema2_are_never_pooled(self):
        rows = self.records()
        compiled = dict(rows[0], schema=3, session="5c647a55-6ee8-41cd-a46f-ddffc7c6de3f", expected=1, profile="fixed", device="<b>comparison pc</b>")
        page = render(self.read([*rows, compiled]))
        self.assertIn("Schema 2", page)
        self.assertIn("Schema 3", page)
        self.assertIn("&lt;b&gt;comparison pc&lt;/b&gt;", page)

    def test_schema3_rejects_incomplete_capture(self):
        row = dict(self.records()[0], schema=3, session="5c647a55-6ee8-41cd-a46f-ddffc7c6de3f", expected=2, profile="fixed")
        with self.assertRaises(ValueError):
            self.read([row])

    def test_explicit_and_unknown_fps_caps_are_not_pooled(self):
        row = dict(self.records()[0], schema=3, session="5c647a55-6ee8-41cd-a46f-ddffc7c6de3f", expected=1, profile="fixed")
        groups = self.read([row,
                            dict(row, session="6c647a55-6ee8-41cd-a46f-ddffc7c6de3f", fpsCap=60),
                            dict(row, session="7c647a55-6ee8-41cd-a46f-ddffc7c6de3f", fpsCap=120)])
        self.assertEqual(len(groups), 3)
        page = render(groups)
        for text in ("FPS cap: not supplied", "FPS cap: 60", "FPS cap: 120"):
            self.assertIn(text, page)
        with self.assertRaises(ValueError):
            self.read([dict(row, fpsCap=True)])

    def test_mixed_fps_caps_cannot_complete_a_pair_group(self):
        row = dict(self.records()[0], schema=3, session="5c647a55-6ee8-41cd-a46f-ddffc7c6de3f", expected=2, profile="fixed")
        with self.assertRaises(ValueError):
            self.read([dict(row, fpsCap=60), dict(row, index=2, fpsCap=120)])

    def test_bad_unicode_does_not_create_output(self):
        rows = self.records()
        rows[0]["route"] = "\ud800"
        with tempfile.TemporaryDirectory() as d:
            source, out = Path(d) / "rows.json", Path(d) / "report.html"
            source.write_text(json.dumps(rows), encoding="utf-8")
            with patch("sys.argv", ["report", str(source), str(out)]):
                with self.assertRaises(SystemExit) as failure:
                    main()
            self.assertEqual(failure.exception.code, 2)
            self.assertFalse(out.exists())

    def test_conflicting_expected_counts_in_one_session_are_rejected(self):
        row = dict(self.records()[0], schema=3, session="5c647a55-6ee8-41cd-a46f-ddffc7c6de3f", expected=1, profile="fixed")
        with self.assertRaises(ValueError):
            self.read([row, dict(row, expected=2), dict(row, expected=2, index=2)])

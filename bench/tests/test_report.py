"""AC-007 and AC-009: accuracy grading and the generated results doc."""

import csv
import json
import os
import tempfile
import unittest

from bench import report


class ReportTests(unittest.TestCase):
    def test_accuracy_counts_exact_matches_and_lists_misses(self):
        pct, misses = report.accuracy(
            ["việt", "đường", "ăn", "học"],
            ["việt", "đuờng", "ăn", "hoc"],
        )
        self.assertEqual(pct, 50.0)
        self.assertEqual(misses, [("đường", "đuờng"), ("học", "hoc")])

        # A dropped word at the end is a miss, typed as nothing.
        pct, misses = report.accuracy(["tôi", "đi"], ["tôi"])
        self.assertEqual(pct, 50.0)
        self.assertEqual(misses, [("đi", "")])

        # Case and diacritics both count: only an exact match is correct.
        pct, misses = report.accuracy(["Việt"], ["viêt"])
        self.assertEqual(pct, 0.0)

    def test_report_lists_every_app_and_marks_missing_metrics(self):
        with tempfile.TemporaryDirectory() as tmp:
            with open(os.path.join(tmp, "machine.json"), "w", encoding="utf-8") as f:
                json.dump(
                    {
                        "model": "MacBookPro18,3",
                        "chip": "Apple M1 Pro",
                        "macos": "27.2",
                        "power": "AC",
                        "commit": "abc1234",
                        "apps": {
                            "rustkey": {"version": "0.2.0", "settings": "Telex, old style, defaults"},
                            "evkey": {"version": "3.3.6", "settings": "Telex, old style, defaults"},
                        },
                    },
                    f,
                )
            with open(os.path.join(tmp, "apps.csv"), "w", newline="", encoding="utf-8") as f:
                w = csv.writer(f)
                w.writerow(["app", "metric", "run", "value"])
                for run, value in enumerate([12.1, 12.4, 12.0], start=1):
                    w.writerow(["rustkey", "idle_footprint_mb", run, value])
                w.writerow(["evkey", "idle_footprint_mb", 1, 9.0])
                w.writerow(["builtin", "latency_p50_ms", 1, 4.2])
            with open(os.path.join(tmp, "engine.csv"), "w", newline="", encoding="utf-8") as f:
                f.write("engine,scenario,keys,iterations,ns_per_key_p50,ns_per_key_p99\n")
                f.write("rustkey,words,21,20,410.0,900.0\n")

            md = report.render(tmp)

        lines = md.splitlines()

        def row(app, text):
            return any(f"| {app} |" in line and text in line for line in lines)

        for app in ["Rustkey", "macOS Telex", "EVKey", "OpenKey"]:
            self.assertTrue(any(f"| {app} |" in line for line in lines), f"{app} has a row\n{md}")

        self.assertTrue(row("Rustkey", "12.1 (12.0–12.4)"), md)
        # EVKey beats Rustkey here, and its row is reported all the same.
        self.assertTrue(row("EVKey", "9.0"), md)
        self.assertTrue(row("OpenKey", "not measured"), md)
        self.assertFalse(any(f"| OpenKey |" in line and "| 0 |" in line for line in lines), md)
        # The engine table has no OpenKey row in the data: not measured, not left out.
        self.assertTrue(row("OpenKey", "not measured"), md)

        for fact in ["MacBookPro18,3", "Apple M1 Pro", "27.2", "abc1234", "Telex, old style, defaults", "3.3.6"]:
            self.assertIn(fact, md)


if __name__ == "__main__":
    unittest.main()

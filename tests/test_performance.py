"""Deterministic checks for benchmark integrity, independent of runner speed."""
import csv
from pathlib import Path
import tempfile
import unittest

from tools import addon
from verify_performance import ROUNDS, SPECS, samples, summarize, record


def fixture():
    # One simulated callback per replan. These are parser inputs only.
    for name, (count, _, _) in SPECS.items():
        value = 1 if name in ("localFrames", "queued") else 0
        for _ in range(abs(count)):
            yield f"PC33\t{name}\t{value}"


class Performance(unittest.TestCase):
    def test_checked_in_baseline(self):
        with (addon.ROOT / "docs/performance.tsv").open(encoding="ascii") as stream:
            rows = list(csv.DictReader(stream, delimiter="\t"))
        self.assertEqual([(r["manifest"], r["metric"]) for r in rows],
                         [(toc, metric) for toc in ("PolestarCompletionist.toc", "PolestarCompletionist_Camelot.toc")
                          for metric in SPECS])
        for r in rows:
            count, target, limit = SPECS[r["metric"]]
            self.assertEqual(r["target"], "-" if target is None else str(target))
            self.assertEqual(r["limit"], "-" if limit is None else str(limit))
            n = int(r["n"])
            self.assertTrue(n == count * ROUNDS if count > 0 else n >= -count * ROUNDS)
            self.assertTrue(0 <= float(r["p50"]) <= float(r["p95"]) <= float(r["worst"]))
            self.assertNotEqual(r["result"], "fail")

    def test_tail_and_thresholds(self):
        # A rare stall stays in worst and overTarget even if p95 passes.
        self.assertEqual(summarize("routine", [40, 1] + [0.5] * 18),
                         ("cpu_ms", 20, 0.5, 1, 40, 1, 1, "p95", 1, "pass"))
        self.assertEqual(summarize("routine", [1.01])[-1], "fail")
        self.assertEqual(summarize("scan6593", [2])[-1], "review")
        self.assertEqual(summarize("local60", [101])[-1], "fail")
        self.assertEqual(summarize("idle", [0] * 99 + [0.001])[-1], "fail")
        self.assertEqual(summarize("plannerKiB", [10000] * 20 + [15361])[-1], "fail")

    def test_refuse_missing_or_invalid_measurement(self):
        lines = list(fixture())
        self.assertEqual(samples(lines)["queued"], [1])
        for extra in ("PC33\tlogin\t-1", "PC33\tnew\t0", "PC33\tidle\tnan", "PC33\tburst\tinf", lines[0]):
            with self.subTest(extra=extra), self.assertRaises(ValueError):
                samples(lines + [extra])
        with self.assertRaises(ValueError):
            samples(lines[1:])
        with self.assertRaises(ValueError):
            samples(line for line in lines if "paint6197" not in line)

    def test_lost_slice_or_missing_wake(self):
        for name, value in (("localFrames", "2"), ("queued", "0")):
            with self.assertRaises(ValueError):
                samples(f"PC33\t{name}\t{value}" if line.startswith(f"PC33\t{name}\t") else line
                        for line in fixture())

    def test_one_manifest_cannot_hide_a_regression(self):
        metrics = samples(fixture())
        groups = {(toc, name): values for toc in addon.TOCS for name, values in metrics.items()}
        groups[addon.TOCS[1], "login"] = [5] * 25
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaisesRegex(ValueError, "Camelot.toc/login"):
                record(Path(tmp), groups)
            self.assertIn("\tfail\n", (Path(tmp) / "summary.tsv").read_text())

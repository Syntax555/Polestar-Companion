"""One reporting home per ID, irrespective of how many maps the quest visits."""
from pathlib import Path
import tempfile
import unittest

from tools import ledger


class LedgerCoverage(unittest.TestCase):
    def test_log_zone_fallback_and_unresolved(self):
        rows = [
            {"id": 17, "sources": {"codex": {"zone": 1432, "logMap": 1418}, "questdb": {"zone": 1432}}},
            {"id": 27, "sources": {"codex": {"zone": 1412}, "questdb": {"zone": 1412}}},
            {"id": 2955, "sources": {}},
        ]
        ids, counts = ledger.attribute(rows)
        self.assertEqual(ids, {17, 27, 2955})
        self.assertEqual((ids, counts), ledger.attribute(reversed(rows)))
        self.assertEqual(counts[1418, "log"], 1)
        self.assertEqual(counts[1418, "different"], 1)
        self.assertEqual(counts[1432, "total"], 0)
        self.assertEqual(counts[1412, "fallback"], 1)
        self.assertEqual(counts[0, "unresolved"], 1)
        with self.assertRaisesRegex(ValueError, "duplicate"):
            ledger.attribute(rows + rows)

    def test_disputed_map_and_invalid_input(self):
        row = {"id": 17, "sources": {"codex": {"zone": 1418}, "questdb": {"zone": 1432}}}
        _, counts = ledger.attribute([row])
        self.assertEqual(counts[0, "unassigned"], 1)
        self.assertEqual(counts[0, "unresolved"], 0)
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory / "master.jsonl").write_text("{}\n")
            with self.assertRaisesRegex(ValueError, "digest"):
                ledger.report(directory)

    def test_report_sums_and_coverage(self):
        rows = [line.split("|")[1:-1] for line in ledger.REPORT.read_text().splitlines() if line.startswith("|")]
        entries = rows[2:-1]
        self.assertEqual(len({r[0] for r in entries}), len(entries))
        self.assertEqual(len(entries), 65)
        for row in entries:
            self.assertEqual(int(row[1]), sum(map(int, row[2:5])))
        totals = [sum(int(r[col]) for r in entries) for col in range(1, 8)]
        self.assertEqual(totals, list(map(int, rows[-1][1:])))
        self.assertEqual(totals, [6593, 3813, 2215, 565, 852, 396, 906])

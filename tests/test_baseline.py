"""Replay the Phase 33 Completionist decisions from each packaged manifest."""
from collections import Counter
from io import BytesIO
from pathlib import Path
import subprocess
import tempfile
import unittest
from zipfile import ZipFile

from tools import addon


GOLDEN = Path("tests/fixtures/completionist.tsv").read_bytes()


class CompletionistBaseline(unittest.TestCase):
    def test_scenario_coverage(self):
        header, *rows = GOLDEN.decode("ascii").splitlines()
        self.assertEqual(header, "scenario\tstep\tdecision")
        seen = set()
        for row in rows:
            case, step, detail = row.split("\t")
            self.assertTrue(step and detail)
            self.assertNotIn((case, step), seen)
            seen.add((case, step))
        self.assertEqual(Counter(case for case, _ in seen), {
            "level1": 2, "irregular50": 3, "cap": 2, "profession": 3,
            "deferred": 2, "mines": 3, "cross-zone": 2, "dungeon": 4,
        })

    def test_packaged_decisions(self):
        with tempfile.TemporaryDirectory() as tmp:
            with ZipFile(BytesIO(addon.package())) as archive:
                archive.extractall(tmp)
            for manifest in ("standard", "camelot"):
                with self.subTest(manifest=manifest):
                    actual = subprocess.check_output([
                        "lua5.1", "tests/completionist_baseline.lua", Path(tmp) / addon.NAME, manifest,
                    ], cwd=addon.ROOT)
                    self.maxDiff = None
                    self.assertMultiLineEqual(GOLDEN.decode("ascii"), actual.decode("ascii"))

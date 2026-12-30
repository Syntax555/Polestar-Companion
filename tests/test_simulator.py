"""Run offline comparisons in fresh Lua processes, including the public report command."""
import csv
from pathlib import Path
import subprocess
import unittest


def run(*args):
    return subprocess.check_output(["lua5.1", "tools/simulate.lua", *args], text=True)


class Simulator(unittest.TestCase):
    def test_summary(self):
        output = run()
        self.assertEqual(output, Path("docs/simulation.tsv").read_text())
        rows = list(csv.DictReader(output.splitlines(), delimiter="\t"))
        self.assertEqual(len(rows), 18)
        for side, coverage in (("A", "6/6"), ("H", "7/7")):
            rolls = set()
            for seed in ("29", "742", "2026"):
                group = [r for r in rows if r["side"] == side and r["seed"] == seed]
                self.assertEqual([r["policy"] for r in group], ["planner", "nearest", "accepted-only"])
                self.assertEqual({(r["status"], r["coverage"]) for r in group}, {("complete", coverage)})
                self.assertEqual(len({r["rolls"] for r in group}), 1)
                rolls.add(group[0]["rolls"])
            self.assertGreater(len(rolls), 1)

    def test_traces_and_unavailable_group(self):
        trace = run("29", "--trace")
        self.assertEqual(trace, run("--trace", "29"))
        self.assertIn("\tmiss\t", trace)
        self.assertEqual(trace.count("\twait\t"), 6)
        solo = run("29", "--no-group")
        self.assertEqual(solo.count("\tdeadlock\t"), 4)
        self.assertEqual(solo.count("\tpolicyStall\t"), 2)
        for quest in (18, 789):
            self.assertEqual(solo.count(f"pending\t{quest}\tnoGroup"), 3)

    def test_bad_arguments(self):
        for args in (("0",), ("-1",), ("2147483647",), ("1.5",), ("17", "24"), ("--invalid",)):
            result = subprocess.run(["lua5.1", "tools/simulate.lua", *args], capture_output=True)
            self.assertEqual(result.returncode, 2)
            self.assertFalse(result.stdout)
            self.assertIn(b"usage:", result.stderr)

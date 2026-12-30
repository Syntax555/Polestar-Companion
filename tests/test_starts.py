"""Reduced quest gates with simulated distances, XP, pickups and skill observations."""
import csv
from pathlib import Path
import unittest

from tools.alliance import Region, line, replay, restriction
from tools.regional import Audit, reverse_blocks
from tools.starts import CLASSES, STARTS, allowed, scenarios


def header(bit=2, side="H", zone=1411):
    return [line("identity", side, bit, 7, 1454 if zone == 1411 else 0),
            line("xp", *([10000] * 40)), line("origin", zone, 0, 0)]


def task(i, actor, x, *, zone=1411, city=False, races=8589934770, cls=0, skill=0, level=1,
         pre="-", mandatory="-", closes="-", side="H"):
    return [line("quest", i, zone, 0, 0, level, level, 40, races, cls, skill, int(bool(skill)), pre,
                 mandatory, closes, "-", "normal", side),
            line("start", i, 1454 if city else zone, x, 0, 0, "npc", actor, 0),
            line("end", i, zone, 7, 0, 0, "npc", actor, 0)]


def run(rows, cls=1, skills=None):
    character = cls, skills or {}
    trace = replay(rows, "fixture", character)
    audit = Audit(rows)
    audit.check("fixture", *character, trace)
    return trace, audit.results["fixture"]


class Starts(unittest.TestCase):
    def test_summary(self):
        with Path("docs/starts.tsv").open() as stream:
            rows = list(csv.DictReader(stream, delimiter="\t"))
        self.assertEqual(len(rows), 70)
        for row, (s, cls, zone, case, skills, _) in zip(rows, scenarios(), strict=True):
            allowed(s, zone, cls)
            self.assertEqual(row["profile"], f"{s.side}-{s.race}-{CLASSES[cls]}-{case}")
            self.assertEqual(int(row["map"]), zone)
            self.assertEqual(int(row["total"]), int(row["credited"]) + int(row["held"]))
            self.assertGreater(int(row["credited"]), 0)
            self.assertEqual((row["missed"], row["unexplained"]), ("0", "0"))
            self.assertEqual(row["classQuests"] == "-", case == "alternate")
            self.assertEqual(row["professionQuests"] == "-", not skills)

    def test_invalid_identity_and_arrival(self):
        orc = next(s for s in STARTS if s.race == "Orc")
        for zone, cls in ((1429, 1), (2521, 1), (1411, 2)):
            with self.assertRaises(ValueError):
                allowed(orc, zone, cls)
        for rows in (header()[1:], header(0), header(3), header(side="unknown")):
            with self.assertRaises(ValueError):
                Audit(rows)
        region = Region.__new__(Region)
        region.xp = [1000] * 20
        for maps, city in (({1411, 1420}, 0), ({1411}, 1458)):
            with self.assertRaisesRegex(ValueError, "connection"):
                region.select(maps, "H", 2, (1411, 10176), 7, city=city)

    def test_durotar(self):
        # The near errand must not indefinitely postpone the distant guard.
        rows = (task(4641, 10176, 0, closes=788) + task(787, 3144, 2500, city=True, closes=788)
                + task(788, 3143, 7, mandatory=787) + task(790, 3287, 14)
                + task(2383, 3143, 7, races=2, cls=1, pre=788)
                + task(3065, 3143, 7, races=128, cls=1, pre=788))
        for bit, expected, other in ((2, 2383, 3065), (128, 3065, 2383)):
            records = header(bit) + rows
            trace, results = run(records)
            self.assertEqual(run(reverse_blocks(records))[0], trace)
            self.assertIn("accept\t787\t1\t1454", trace)
            self.assertLess(trace.index("turnin\t787\t"), trace.index("accept\t790\t"))
            self.assertLess(trace.index("turnin\t4641\t"), trace.index("accept\t788\t"))
            self.assertLess(trace.index("turnin\t788\t"), trace.index(f"accept\t{expected}\t"))
            self.assertEqual((results[expected], results[other]), ("credited", "race"))
            with self.assertRaisesRegex(ValueError, "wrong faction"):
                Audit(header(1, "A") + rows).check("fixture", 1, {}, trace)

    def test_shared_island(self):
        q = dict(minLevel=1, level=1, side="unspecified", start=[["npc", 251362]], end=[["npc", 251361]])
        sources = dict(codex=q, questdb=q.copy())
        self.assertEqual(restriction(sources, set(), False, "H", 7), "unknownSide")
        self.assertEqual(restriction(sources, set(), False, "H", 7, shared=True), "-")
        q["side"] = "A"
        self.assertEqual(restriction(sources, set(), False, "H", 7, shared=True), "faction")
        for side, bit, i, mask, cls in (("A", 2**32, 92481, 4294967373, 128),
                                        ("H", 2**33, 92484, 8589934770, 64)):
            rows = (task(92460, 251362, 0, zone=2521, side="unspecified", races=0)
                    + task(92461, 251361, 7, zone=2521, side="unspecified", races=0, pre=92460)
                    + task(i, 251361, 7, zone=2521, side=side, races=mask, cls=cls, pre=92461, level=2))
            self.assertEqual(run(header(bit, side, 2521) + rows, cls)[1][i], "credited")
            wrong = 2**33 if side == "A" else 2**32
            self.assertEqual(run(header(wrong, side, 2521) + rows, cls)[1][i], "race")

    def test_profession_change(self):
        # Isolate a later old-skill gate from 97901's other requirements.
        rows = (header() + task(96873, 266881, 7, skill=333, level=5)
                + task(96875, 5811, 14, skill=165, level=6)
                + task(97901, 265809, 21, skill=333, level=7))
        self.assertEqual(run(rows)[1][96873], "profession/333")
        self.assertEqual(run(rows, skills={333: 1})[1][97901], "credited")
        change = line("change", 96873, 333, 165, 1)
        skills = {333: 1}
        trace, results = run([change] + rows, skills=skills)
        self.assertEqual(skills, {333: 1})
        self.assertEqual(results, {96873: "credited", 96875: "credited", 97901: "profession/333"})
        with self.assertRaisesRegex(ValueError, "gate 96875"):
            Audit(rows).check("fixture", 1, skills, trace)
        with self.assertRaisesRegex(ValueError, "invalid profession change"):
            Audit([change] + rows).check("fixture", 1, {333: 1, 165: 1}, trace)
        with self.assertRaisesRegex(ValueError, "missing profession trigger"):
            Audit([change] + rows).check("fixture", 1, {}, run(rows)[0])

    def test_remote_objective(self):
        region = Region.__new__(Region)
        region.surface, region.journal, region.indoor = {1411, 1454}, {}, {}
        region.rows = {96874: {"questdb": {}}}
        region.sources = lambda _: []
        region.point = lambda *_: (1411, 0, 0, 0, "npc", 5811)
        goal = dict(kind="item", id=3470, point=[1458, "l", 60.8, 28.6])
        self.assertIsNone(region.objective(96874, 2, goal, 1411)[0])

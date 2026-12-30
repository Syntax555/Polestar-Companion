"""Small reduced cases. Synthetic sites, XP curve, log observations and availability."""
from pathlib import Path
import tempfile
import unittest

from tools.alliance import PROFILES, line, replay, restriction
from tools.regional import Audit, write_reports


def cases(reverse=False):
    # Use a fixed test grid. Every delivered task costs a separate event.
    rows = [line("xp", *([10000] * 40)), line("origin", 1429, 0, 0), line("identity", "A", 1, 26, 1453), line("party", 36, 17)]
    blocks = []

    def quest(i, minimum, start, end, goal=None, pre="-", closes="-", cls=0, skill=0, rank=0, hold="-"):
        block = [line("quest", i, 1429, 0, 0, minimum, minimum, 40, 1, cls, skill, rank, pre, "-", closes,
                      hold, "normal", "A")]
        blocks.append(block)
        if hold != "-":
            return
        block.append(line("start", i, 1429, 0, 0, 0, "npc", start, 0))
        block.append(line("end", i, 1429, 7, 0, 0, "npc", end, 0))
        if goal:
            area, kind, target, amount, source = goal
            block.append(line("goal", i, 1429, area, 0, area, kind, target, amount, source))

    quest(783, 1, 823, 197)
    quest(7, 1, 197, 197, (0, "kill", 6, 10, "-"), pre=783)
    quest(5261, 1, 823, 196, pre=783, closes=33)
    quest(33, 1, 196, 196, (0, "item", 750, 8, "-"))
    quest(3100, 1, 197, 911, pre=7, cls=1)
    quest(3101, 1, 197, 925, pre=7, cls=2)
    quest(47, 4, 241, 241, (57, "item", 773, 10, 475))
    quest(60, 3, 253, 253, (57, "item", 772, 8, 475))
    quest(62, 4, 240, 240, (57, "event", 0, 1, "-"))
    quest(76, 4, 240, 240, (54, "event", 0, 1, "-"), pre=62)
    quest(91723, 6, 248242, 248242, (54, "kill", 476, 8, "-"))
    quest(90, 18, 272, 272, (0, "item", 1015, 10, "-"), skill=185, rank=50)
    quest(2040, 15, 6579, 6579, (36, "item", 7365, 1, 642))
    blocks[-1].append(line("guard", 2040, 2041, 0))
    quest(92753, 9, 253092, 253279, hold="unknownObjective/1")
    blocks.append([line("quest", 373, 1453, 1519, 36, 16, 22, 2050, 1, 0, 0, 0, "-", "-", "-", "-", "dungeon", "A"),
                   line("start", 373, 1436, 50, 0, 36, "npc", 639, 2874),
                   line("end", 373, 1453, 60, 0, 0, "npc", 1646, 0)])
    if reverse:
        blocks.reverse()
    return rows + [r for block in blocks for r in block]


class Alliance(unittest.TestCase):
    def test_credit_and_protection(self):
        rows = cases()
        audit = Audit(rows)
        trace = replay(rows, "warrior")
        audit.check("warrior", *PROFILES["warrior"], trace)
        self.assertEqual(trace, replay(cases(True), "warrior"))
        self.assertLess(trace.index("turnin\t5261\t"), trace.index("accept\t33\t"))
        self.assertLess(trace.index("turnin\t62\t"), trace.index("accept\t76\t"))
        self.assertIn("accept\t373\t17\t1436\t36", trace)
        self.assertEqual(audit.results["warrior"][2040], "externalGuard/2041")
        self.assertEqual(audit.results["warrior"][92753], "unknownObjective/1")
        with tempfile.TemporaryDirectory() as tmp:
            write_reports(audit, Path(tmp))
            self.assertEqual(len((Path(tmp) / "coverage.tsv").read_text().splitlines()), 16)

    def test_characters(self):
        rows = cases()
        audit = Audit(rows)
        for profile in ("warrior", "paladin", "skinner", "solo"):
            audit.check(profile, *PROFILES[profile], replay(rows, profile))
        self.assertEqual(audit.results["paladin"][3100], "class")
        self.assertEqual(audit.results["warrior"][3101], "class")
        self.assertEqual(audit.results["warrior"][90], "profession/185")
        self.assertEqual(audit.results["skinner"][90], "credited")
        self.assertEqual(audit.results["solo"][373], "noGroup")
        self.assertEqual(audit.results["solo"][62], "credited")
        self.assertEqual(audit.summary[-1]["Deadmines"], 0)

    def test_combined_mines(self):
        # Make both doors ready at the same time and put the dependent one closer.
        rows = []
        for record in cases():
            parts = record.split("\t")
            if parts[0] == "quest" and parts[1] in {"47", "60", "62", "76", "91723"}:
                parts[5] = "6"
            rows.append(line(*parts))
        trace = replay(rows, "warrior")
        audit = Audit(rows)
        audit.check("warrior", *PROFILES["warrior"], trace)
        self.assertEqual(audit.summary[0]["shared"], 1)
        self.assertEqual(audit.summary[0]["Fargodeep"], 1)
        self.assertEqual(audit.summary[0]["Jasperlode"], 1)
        self.assertLess(trace.index("turnin\t62\t"), trace.index("work\t91723\t"))
        with self.assertRaisesRegex(ValueError, "false sharing"):
            audit.check("warrior", *PROFILES["warrior"], trace.replace("\t475\t47\t", "\t475\t62\t"))

    def test_loss_and_rank(self):
        rows = cases()
        trace = replay(rows, "skinner")
        with self.assertRaisesRegex(ValueError, "gate 90"):
            Audit(rows).check("skinner", 1, {185: 49}, trace)
        # Re-evaluate the same trace with an additional external protection edge.
        with self.assertRaisesRegex(ValueError, "missed breadcrumbs"):
            Audit(rows + [line("guard", 33, 2041, 0)]).check("skinner", *PROFILES["skinner"], trace)

    def test_uncertainty(self):
        row = dict(minLevel=1, level=1, side="A")
        sources = dict(codex=row, questdb=row.copy())
        self.assertEqual(restriction(sources, set(), False, "A", 26), "unknownEndpoint")
        row["objectives"] = [dict(kind="kill", tame=True)]
        self.assertEqual(restriction(sources, set(), False, "A", 26), "specialObjective")
        row["classes"] = 1
        self.assertEqual(restriction(sources, set(), False, "A", 26), "disputedGate")
        with self.assertRaises(ValueError):
            line("quest", "1\t2")
        # No XP assertion must stay distinguishable from a sourced zero.
        rows = cases()
        parts = rows[4].split("\t")
        parts[7] = "-"
        rows[4] = line(*parts)
        audit = Audit(rows)
        trace = replay(rows, "warrior")
        audit.check("warrior", *PROFILES["warrior"], trace)
        self.assertIsNone(audit.quests[783].xp)
        self.assertEqual(next(r for r in trace.splitlines() if "\tturnin\t783\t" in r).split("\t")[10], "0")

    def test_reject_broken_traces(self):
        rows = cases()
        trace = replay(rows, "warrior")
        for changed in ("\n".join(trace.splitlines()[:-1]), trace + trace.splitlines()[-1],
                        trace.replace("unknownObjective/1", "candidate"),
                        trace.replace("accept\t783\t1", "accept\t783\t2"),
                        trace.replace("turnin\t783", "turnin\t7", 1),
                        trace.replace("kill\t6\t10", "kill\t6\t9"),
                        trace.replace("npc\t823\t0\t823\t0\t1", "npc\t823\t0\t823\t0\t2", 1)):
            with self.assertRaises(ValueError):
                Audit(rows).check("warrior", *PROFILES["warrior"], changed)

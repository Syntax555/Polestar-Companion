"""Small offline regressions. Mutated rules are test inputs, never catalog corrections."""
from collections import Counter
import json
from pathlib import Path
import tempfile
import unittest

from tools import inventory, ledger, starts, world


class Worldwide(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.out = Path(tmp.name)
        self.player = world.Profile("sample", starts.STARTS[0], 1, 12, {})

    def test_world_zero_and_unassigned(self):
        frames = {("era", 1426): 0, ("live", 1426): 0, ("era", 0): 1}
        self.assertEqual(world.world_id(1426, frames), 0)
        self.assertEqual(world.world_id(0, frames), "unknown")
        frames["live", 1426] = 1
        self.assertEqual(world.world_id(1426, frames), "unknown")
        self.assertEqual(world.world_id(232, frames), "unknown")
        self.assertEqual(ledger.home({"sources": {}}), (0, "unassigned", False))

    def test_negative_instance_evidence(self):
        row = dict(id=6824, sources={}, indicators=["removedByForge"],
                   evidence={"gateGoal": [dict(key="molten-core", open=False)]})
        self.assertEqual(world.unresolved(row), (6824, "removed", "gateGoal", "-", "molten-core/sourceGateClosed"))
        self.assertNotIn("raidJournal", world.tags(row))
        self.assertEqual(world.instance_notes({"journalEdit": [dict(key="city-of-dalaran", exclude=True)]}),
                         "city-of-dalaran/journalExclusion")
        with self.assertRaisesRegex(ValueError, "unexplained ID"):
            world.unresolved(dict(id=2955, sources={}, indicators=[]))

    def test_retained_reference_requires_unknown(self):
        rows = {2955: dict(sources={}, indicators=["noPrimaryRecord"], incoming=[("codex.any", 4604)])}
        record = dict(profile="sample", quest="2955", current="unknown", reason="unresolved", zone="0",
                      lifetime="unknown", lifetimeReason="unresolved", bucket="unknown", choice="-",
                      ever="?", repeatable="?", grey="?", reasons="unresolved,history,recurrence,coverage")
        for change in ([], [record, record], [dict(record, quest="4604")], [dict(record, current="completed")],
                       [dict(record, ever="0")], [dict(record, bucket="goal")], [dict(record, reason="coverage")],
                       [dict(record, lifetimeReason="history")]):
            with self.subTest(change=change), self.assertRaises(ValueError):
                world.reconcile(rows, [self.player], iter(change), {}, self.out)
        result = world.reconcile(rows, [self.player], iter([record]), {}, self.out)
        self.assertEqual(result["current"], {"unknown": 1})
        self.assertEqual(result["distinctCredits"], 0)

    def test_identity_conflict_and_credit(self):
        r = dict(quest="96873", current="ineligible", reason="race")
        sources = {"codex": {"races": 2}, "questdb": {"races": 2}}
        self.assertTrue(world.witness(r, self.player, sources, set()))
        sources["questdb"]["races"] = 1
        self.assertFalse(world.witness(r, self.player, sources, set()))
        self.assertEqual(list(world.extra_holds(self.player, sources)), ["codex"])
        done = dict(quest="91751", current="completed", reason="flag")
        self.assertFalse(world.witness(done, self.player, {}, set()))
        self.assertTrue(world.witness(done, self.player, {"codex": {"skill": 393}}, {91751}))

    def test_positive_deadlock_with_alternative(self):
        rows = {27: {"sources": {"codex": {"any": [28]}}}, 28: {"sources": {"codex": {"all": [27]}}}}
        self.assertEqual(world.source_cycles(rows, "codex"), ((27, 28),))
        rows[27]["sources"]["codex"]["any"].append(90)
        self.assertEqual(world.source_cycles(rows, "codex"), ())
        self.assertEqual(world.source_cycles(rows, "forge"), ())

    def test_delivery_cannot_erase_prior_risk(self):
        risks = {(310, "turnIn"): {403: {"parent"}, 308: {"parent"}},
                 (287, "accept"): {282: {"closedBy"}}, (287, "turnIn"): {282: {"closedBy"}}}
        def replay(order, excluded=()):
            events = tuple((n, a, q) for n, q in enumerate(order) for a in ("accept", "turnin"))
            player = world.Profile("case", self.player.race, 1, 12, {}, events)
            return [(r[4], r[-1]) for r in world.review_trace(player, risks, excluded)]
        self.assertEqual(replay([403, 308, 310]), [(308, "creditedEarlier"), (403, "creditedEarlier")])
        self.assertEqual(replay([403, 310, 308]), [(308, "review"), (403, "creditedEarlier")])
        self.assertEqual(replay([287], {282}), [(282, "identity")])
        self.assertEqual(replay([287, 282]), [(282, "review")])
        self.assertEqual(replay([282]), [])

    def test_history_digest(self):
        (self.out / "events.tsv").write_text("step\tprofile\taction\tquest\n")
        with self.assertRaisesRegex(ValueError, "trace digest"):
            world.profiles(self.out)

    def test_committed_totals(self):
        folder = world.DOCS / "world"
        report = json.loads((folder / "worldwide.json").read_bytes())
        for name in ("profiles.tsv", "unresolved.tsv", "zones.tsv", "instances.tsv"):
            self.assertEqual(inventory.digest(folder / name), report["sha256"][name])
        self.assertIsNone(report["personalCompletion"])
        self.assertEqual(report["unexplained"], 0)
        rows = list(world.table(folder / "profiles.tsv"))
        self.assertEqual(len({r["profile"] for r in rows}), 76)
        self.assertEqual(sum(int(r["windowReview"]) > 0 for r in rows), 36)
        self.assertEqual(sum(int(r["windowReview"]) for r in rows), 55)
        self.assertEqual(sum(int(r["ids"]) for r in rows), 501068)
        for row in rows:
            self.assertEqual(sum(int(row[k]) for k in report["current"]), 6593)
            self.assertEqual(row["unresolved"], "396")
        zones = world.table(folder / "zones.tsv")
        self.assertEqual(sum(int(r["ids"]) for r in zones), 6593)
        missing = list(world.table(folder / "unresolved.tsv"))
        self.assertEqual(len({r["quest"] for r in missing}), 396)
        self.assertEqual(Counter(r["basis"] for r in missing), dict(removed=83, newQuest=308, observed=4, other=1))
        self.assertTrue(all(r["evidence"] != "-" or r["incoming"] != "-" for r in missing))

"""Reduced Forever examples. Player history, timing and negative cases are synthetic."""
from dataclasses import replace
import unittest

from tools import instances, model as m, spatial, visits
from tools.graph import Graph, Snapshot


def records(**terms):
    return {source: dict(terms) for source in ("codex", "questdb", "forge")}


class VisitProofs(unittest.TestCase):
    def setUp(self):
        self.key = "blackrock-depths"
        self.pages = {
            4081: {"objectives": [{"k": "kill", "id": 8891}],
                   "finish": {"kind": "npc", "id": 9077, "inside": False}},
            4082: {"objectives": [{"k": "kill", "id": 8894}]},
        }
        self.rows = {
            4081: {"sources": records(end=[["npc", 9077]], objectives=[{"kind": "kill", "id": 8891}])},
            4082: {"sources": records(any=[4081], objectives=[{"kind": "kill", "id": 8894}])},
        }
        self.actors = {m.Actor("npc", n): spatial.ActorData((), self.key) for n in (8891, 8894)}
        self.actors[m.Actor("npc", 9077)] = spatial.ActorData(
            (spatial.Spot(m.Location.from_percent(1418, "l", 1, 1)),))

    def result(self):
        return visits.analyze(self.key, self.pages, self.rows, self.actors)

    def test_return_needs_a_mandatory_order_and_external_stop(self):
        self.assertEqual(self.result()["reentry"], [
            dict(quests=(4081, 4082), outside=(4081, "finish", "npc", 9077),
                 **{"from": ("kill", "npc", 8891), "to": ("kill", "npc", 8894)})])
        self.rows[4081]["sources"]["forge"]["end"] = []
        self.assertFalse(self.result()["reentry"])

    def test_alternative_conflict_or_missing_catalog(self):
        self.assertEqual(visits.mandatory(records(all=[92749, 92751], any=[92751])), {92749, 92751})
        self.assertFalse(visits.mandatory(records(any=[6403, 99435])))
        self.assertFalse(visits.mandatory(records(any=[4081], doneBy=[4082])))
        self.rows[4082]["sources"]["forge"]["any"] = []
        self.assertFalse(self.result()["reentry"])
        del self.rows[4082]["sources"]["forge"]
        self.assertFalse(self.result()["reentry"])

    def test_exterior_spawn_or_item_is_insufficient(self):
        key = m.Actor("npc", 8891)
        self.actors[key] = replace(self.actors[m.Actor("npc", 9077)], instance=self.key)
        self.assertFalse(self.result()["reentry"])
        self.pages[4082]["objectives"] = [{"k": "item", "id": 3637}]
        self.assertFalse(self.result()["interiorWitnesses"])

    def test_indoor_handoff(self):
        pages = {2200: {"finish": {"kind": "npc", "id": 6912, "inside": True}},
                 2201: {"start": {"kind": "npc", "id": 6912, "inside": True}}}
        rows = {2200: {"sources": records(end=[["npc", 6912]])},
                2201: {"sources": records(start=[["npc", 6912]], any=[2200])}}
        result = visits.analyze("uldaman", pages, rows,
                                {m.Actor("npc", 6912): spatial.ActorData((), "uldaman")})
        self.assertEqual(result["indoorHandoffs"], [(2200, 2201)])
        self.assertFalse(result["reentry"])

    def test_boss_and_elite_flags_are_independent(self):
        def npc(flags):
            return spatial.actor_data("npc", ["", "", "", flags, "deadmines", "", ""])
        self.assertTrue(npc("eb").boss)
        self.assertTrue(npc("e").elite)
        self.assertFalse(npc("e").boss)


class Preparation(unittest.TestCase):
    def setUp(self):
        self.instance = {"key": "deadmines", "map": 36, "wings": [], "entryRequired": [], "gates": [],
                         "bosses": [{"encounter": 2747, "quests": [{"how": "item", "id": 166},
                                                                   {"how": "starts", "id": 373}]}],
                         "pages": {166: {"bosses": [1], "work": [{"role": "item"}], "start": {"inside": False}},
                                   373: {"bosses": [1], "work": [{"role": "pickup"}], "startItem": {"id": 2874}}}}
        self.graph = Graph(m.Catalog(frozenset(map(m.Quest, (166, 373)))), [])
        self.save = visits.Save(36, 1, 100, 160, True, {2747: True}, reset_at=150, extended=False, save_id=34)

    def review(self, player=Snapshot(), **observations):
        return visits.readiness(self.instance, self.graph, player, **observations)

    def test_pickup_is_distinct_from_work_after_acceptance(self):
        self.assertEqual(self.review()["quests"][373]["preparation"], "itemUnknown")
        for count, expected in ((1, "itemHeld"), (0, "itemMissing")):
            self.assertEqual(self.review(carried={2874: count})["quests"][373]["preparation"], expected)
        result = self.review(Snapshot(active={373: True, 166: True}))
        self.assertEqual(result["inLogTogether"], [166])
        self.assertEqual(result["liveReadiness"], "unknown")

    def test_fresh_character_save_is_scoped(self):
        result = self.review(save=self.save, now=100, difficulty=1)
        self.assertEqual((result["lockout"], result["resetAt"], result["extended"]), ("saved", 150, False))
        self.assertEqual(result["quests"][166]["encounters"], {2747: True})
        self.assertEqual(self.save.read(34, 1, 100, [2747]), ("scopeMismatch", {}))
        self.assertEqual(self.save.read(36, 2, 100, [2747]), ("scopeMismatch", {}))
        self.assertEqual(self.review(save=self.save, now=101)["encounters"], {})

    def test_expiry_or_missing_save_proves_nothing(self):
        self.assertEqual(self.review()["lockout"], "unknown")
        for now in (None, 99, 150, 160):
            result = self.review(save=self.save, difficulty=1, now=now)
            self.assertEqual((result["lockout"], result["resetAt"], result["encounters"]), ("stale", None, {}))
        fresh = replace(self.save, locked=False, reset_at=None, encounters={2747: False})
        self.assertEqual(fresh.read(36, 1, 150, [2746, 2747]), ("unsaved", {2746: None, 2747: False}))
        self.assertEqual(fresh.read(36, 1, 160, [2747]), ("stale", {}))

    def test_reject_bad_observations(self):
        for inputs in (dict(wing="undead"), dict(carried={2874: -1}), dict(party={13704: 1}),
                       dict(entered={429: 0}), dict(difficulty=True)):
            with self.assertRaises(ValueError):
                self.review(**inputs)
        with self.assertRaises(ValueError):
            replace(self.save, encounters={2747: 1})

    def test_personal_and_party_keys(self):
        gate = {"item": 16309, "need": "each", "faction": "A"}
        def check(side, bag, party):
            return visits.gate_state(gate, Snapshot(side=side), bag, party, None)
        self.assertEqual(check(None, {16309: 1}, {}), "unknown")
        self.assertEqual(check("H", {16309: 1}, {}), "otherFaction")
        self.assertEqual(check("A", {16309: 0}, {16309: True}), "missing")
        gate.update(item=13704, need="one")
        self.assertEqual(check("A", {13704: 0}, {}), "unknown")
        self.assertEqual(check("A", {13704: 0}, {13704: False}), "missing")
        self.assertEqual(check("A", {}, {13704: True}), "met")

    def test_optional_key_for_specific_door(self):
        rule = dict(key="stratholme", id="key-to-the-city", kind="key", need="one", item=12382, optional=True)
        gates = instances.access_rules({"attunements": [rule]}, {}, {"stratholme"})
        self.instance.update(key="stratholme", wings=["live", "undead"], gates=gates["stratholme"], pages={})
        def check(wing):
            return self.review(wing=wing, carried={12382: 0}, party={12382: True})["gates"][rule["id"]]
        self.assertTrue(check("live")["optional"])
        self.assertFalse(check("undead")["optional"])
        self.assertEqual(check("undead")["state"], "missing")
        with self.assertRaises(ValueError):
            instances.access_rules({"attunements": [rule, rule]}, {}, {"stratholme"})

    def test_goal_progress_independent_of_reported_availability(self):
        gate = dict(id="dread-citadel", goal=[9121, 9122, 9123], any=True, open=False, need="each")
        self.instance.update(key="naxxramas", gates=[gate], pages={})
        def check(done):
            return self.review(Snapshot(completed=done))["gates"][gate["id"]]
        self.assertEqual(check({9121: False})["state"], "unknown")
        self.assertEqual(check({9122: True}), {"state": "met", "reportedOpen": False, "optional": False})
        gate.update(any=False)
        self.assertEqual(check({9121: False})["state"], "missing")
        self.assertEqual(check({9122: True})["state"], "unknown")

    def test_key_quest_on_accept_does_not_confirm_inventory(self):
        gate = dict(id="sewer-key", goal=[96984], any=False, onAccept=True, need="one", item=277507, faction="H")
        self.instance.update(key="city-of-dalaran", gates=[gate], pages={})
        player = Snapshot(side="H", active={96984: True})
        check = self.review(player)["gates"]["sewer-key"]
        self.assertEqual((check["personalGoal"], check["state"]), ("met", "unknown"))
        self.assertEqual(visits.goal_state(gate, Snapshot(completed={96984: False})), "unknown")

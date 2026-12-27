"""Reduced Phase 05 examples and synthetic gate combinations on verified IDs.

Only these fixtures assert complete coverage or simulate confirmed player history.
"""
from dataclasses import replace
import unittest

from tools import model as m
from tools.graph import Graph, Risk, Snapshot
from tools.graph_audit import assertions

IDS = (2, 5, 16, 27, 28, 90, 163, 172, 282, 287, 533, 535, 555, 2841, 2842,
       4604, 4605, 4606, 5201, 7321, 95042, 95111)
PROOF = m.Evidence(m.Source("fixture", "phase08", None, "2", "blocked"),
                   "tests/test_graph.py", "synthetic example", "confirmed", "supplement")


def field(q, name, value):
    return m.Fact(m.Quest(q), name, value, PROOF)


def rule(q, predicate, *members, group=1):
    return m.Fact(m.Requirement(m.Quest(q), predicate, group), "members",
                  tuple(map(m.Quest, members)) if members else m.Unknown("absent"), PROOF)


def gate(q, kind, key, name, value):
    return m.Fact(m.Gate(m.Quest(q), kind, key), name, value, PROOF)


def graph(*facts, complete=IDS, corrections=()):
    refs = {m.Quest(i) for i in IDS} | {m.UiMap(1412), m.UiMap(1450)}
    refs.update(f.subject for f in facts if isinstance(f.subject, m.Gate))
    catalog = m.Catalog(frozenset(refs), frozenset({m.Quest(2955)}))
    return Graph(catalog, facts, corrections, complete=complete)


def state(done=(), held=(), **kwargs):
    return Snapshot(completed={q: q in done for q in IDS}, active={q: q in held for q in IDS}, **kwargs)


class Prerequisites(unittest.TestCase):
    def test_grouped_and_or_not(self):
        g = graph(rule(28, "all", 27, 5), rule(28, "any", 4605, 4606),
                  rule(28, "any", 555, 7321, group=2), rule(28, "notCompleted", 163),
                  rule(28, "notActive", 90))
        done = (5, 27, 4605, 7321)
        self.assertEqual(g.evaluate(28, state(done)).state, "available")
        for missing in done:
            self.assertEqual(g.evaluate(28, state(set(done) - {missing})).state, "blocked")
        self.assertEqual(g.evaluate(28, state(done + (163,), (90,))).blocked,
                         ("notActive/1", "notCompleted/1"))
        self.assertEqual(g.evaluate(28, state(done + (90,), (163,))).state, "available")
        self.assertEqual(g.preview(90, "accept", state(done)).decision, "hold")
        self.assertEqual(g.preview(163, "turnIn", state(done, (163,))).decision, "hold")

    def test_unresolved_in_three_valued_logic(self):
        g = graph(rule(4604, "any", 4605, 4606, 2955), rule(28, "all", 27, 2955),
                  rule(5, "notCompleted", 2955))
        self.assertEqual(g.evaluate(4604, state()).state, "unknown")
        self.assertEqual(g.evaluate(4604, state((4605,))).state, "available")
        self.assertEqual(g.evaluate(28, state()).state, "blocked")
        self.assertEqual(g.evaluate(28, state((27,))).state, "unknown")
        self.assertEqual(g.evaluate(5, state()).state, "unknown")
        self.assertEqual(g.evaluate(2955, Snapshot(completed={2955: True})).unknown, ("unresolved",))
        self.assertEqual(g.reverse[2955], (5, 28, 4604))
        with self.assertRaises(ValueError):
            graph(complete=(2955,))

    def test_dispute_omission_and_correction(self):
        a = rule(4604, "any", 4605, 4606)
        b = rule(4604, "any", 4605, 4606, 2955)
        edit = m.Correction(a, replace(b, evidence=replace(PROOF, basis="correction")), "unverified")
        for g in (graph(a, b), graph(b, a), graph(a, corrections=(edit,)),
                  graph(b, rule(4604, "any"))):
            self.assertEqual(g.evaluate(4604, state((4605,))).unknown, ("any/1",))
            self.assertIn(4604, g.reverse[2955])
            self.assertEqual(g.preview(4604, "accept", state((4605,))).decision, "hold")

    def test_order_and_private_history_cannot_become_gates(self):
        observed = m.Fact(m.ObservedOrder(m.Quest(27), m.Quest(28)), "observed", True,
                          replace(PROOF, basis="order", observed_at=1), m.Scope("character", "test"))
        g = graph(observed, complete=())
        self.assertFalse(g.followups)
        self.assertEqual(g.evaluate(28, state()).unknown, ("coverage",))
        self.assertEqual(g.preview(28, "accept", state()).decision, "hold")
        with self.assertRaises(ValueError):
            graph(replace(rule(28, "all", 27), scope=observed.scope))
        with self.assertRaises(ValueError):
            g.preview(27, "automate", state())

    def test_cross_zone_reverse_unlock_no_automatic_completion(self):
        g = graph(field(27, "zone", m.UiMap(1412)), field(28, "zone", m.UiMap(1450)),
                  rule(28, "any", 27), rule(90, "all", 28), field(27, "repeatable", False))
        self.assertEqual((g.zone(27), g.zone(28)), (1412, 1450))
        self.assertEqual(g.followups[27], (28,))
        self.assertEqual(g.affected([27]), (27, 28, 90))
        before, after = state(), state((27,))
        delta = g.changes(before, after)
        self.assertEqual(tuple(delta), (27, 28))
        self.assertEqual([x.state for x in delta[28]], ["blocked", "available"])
        self.assertEqual(g.evaluate(90, after).state, "blocked")
        self.assertEqual(g.changes(after, before)[28], delta[28][::-1])
        self.assertEqual(g.changes(after, after), {})

    def test_structural_cycles_are_not_mutual_exclusions(self):
        g = graph(rule(27, "all", 28), rule(28, "parent", 27),
                  rule(555, "closedBy", 7321), rule(7321, "closedBy", 555))
        self.assertEqual(g.cycles, ((27, 28),))
        self.assertIn("cycle", g.evaluate(27, state((28,))).unknown)
        self.assertEqual(g.affected((27,)), (27, 28))
        self.assertEqual(g.affected((555,)), (555, 7321))
        self.assertFalse(graph(rule(27, "any", 28, 90), rule(28, "all", 27)).cycles)
        self.assertFalse(graph(rule(27, "all", 28), rule(27, "all"), rule(28, "all", 27)).cycles)
        self.assertFalse(graph(rule(27, "any", 28, 2955), rule(28, "all", 27)).cycles)
        self.assertEqual(graph(rule(27, "all", 28, 2955), rule(28, "all", 27)).cycles, ((27, 28),))

    def test_proxy_is_one_way_and_conflicting_observations_stay_unknown(self):
        g = graph(rule(95042, "doneBy", 95111), field(95042, "repeatable", False))
        self.assertFalse(g.followups)
        for witness in (Snapshot(active={95111: True}), Snapshot(completed={95111: True})):
            self.assertEqual(g.evaluate(95042, witness).state, "completed")
        self.assertEqual(g.evaluate(95042, state((95111,))).unknown, ("history",))
        self.assertEqual(g.evaluate(95111, state((95042,))).state, "available")
        self.assertIn(95042, g.changes(state(), state(held=(95111,))))

    def test_completion_proxy_can_close_a_third_quest(self):
        g = graph(rule(95042, "doneBy", 95111), rule(28, "closedBy", 95042))
        before = replace(state(), completed={28: False, 95111: False})
        warning = g.preview(95111, "accept", before)
        self.assertEqual(warning.risks, (Risk(28, "doneBy", True),))
        self.assertEqual(warning.decision, "hold")
        self.assertEqual(g.changes(before, replace(before, active={95111: True, 28: False}))[28][1].state,
                         "blocked")


class Missability(unittest.TestCase):
    def test_either_choice_warns_active_is_temporary_then_confirmed_loss(self):
        g = graph(rule(555, "closedBy", 7321), rule(7321, "closedBy", 555),
                  field(555, "repeatable", False), field(7321, "repeatable", False))
        for a, b in ((555, 7321), (7321, 555)):
            warning = g.preview(a, "accept", state())
            self.assertEqual(warning.decision, "choose")
            self.assertEqual(warning.risks, (Risk(b, "exclusive", False),))
            self.assertEqual(g.evaluate(b, state(held=(a,))).state, "blocked")
            self.assertEqual(g.evaluate(b, state()).state, "available")
            self.assertEqual(g.evaluate(b, state((a,))).state, "missed")
            self.assertEqual(g.evaluate(b, state((a, b))).state, "completed")
            self.assertEqual(g.evaluate(b, state((a,), (b,))).state, "active")
            self.assertEqual(g.evaluate(b, Snapshot(completed={a: True}, active={a: False})).state, "blocked")

    def test_one_way_and_downstream_alternatives(self):
        g = graph(rule(282, "closedBy", 287), rule(27, "all", 282),
                  rule(28, "any", 27, 90), rule(5, "any", 27, 282), field(282, "repeatable", False))
        warning = g.preview(287, "accept", state())
        self.assertEqual(warning.decision, "hold")
        self.assertEqual(warning.risks, (Risk(282, "closedBy", False),))
        self.assertEqual(warning.downstream, (5, 27))
        self.assertEqual(g.preview(282, "accept", state()).decision, "no-known-loss")
        self.assertEqual(g.preview(287, "accept", state((282,))).risks, ())
        self.assertEqual(g.evaluate(282, state((287,))).state, "blocked")  # unknown recurrence

    def test_previously_missed_alternative_cannot_save_a_branch(self):
        g = graph(rule(282, "closedBy", 287), field(287, "repeatable", False),
                  rule(7321, "closedBy", 555), rule(28, "any", 282, 7321))
        self.assertEqual(g.preview(555, "accept", state()).downstream, ())
        self.assertEqual(g.preview(555, "accept", state((287,))).downstream, (28,))

    def test_active_windows_and_parent_handoff(self):
        for predicate, child, parent in (("parent", 535, 533), ("activePre", 2842, 2841)):
            g = graph(rule(child, predicate, parent), field(parent, "repeatable", False))
            self.assertEqual(g.evaluate(child, state()).state, "blocked")
            self.assertEqual(g.preview(parent, "accept", state()).decision, "no-known-loss")
            held = state(held=(parent,))
            self.assertEqual(g.evaluate(child, held).state, "available")
            self.assertEqual(g.preview(parent, "turnIn", held).risks, (Risk(child, predicate, False),))
            self.assertEqual(g.evaluate(child, state((parent,))).state, "missed")

    def test_breadcrumb_not_mandatory_but_held_blocks(self):
        for predicate in ("breadcrumb_all", "breadcrumb_any"):
            g = graph(rule(5, predicate, 163))
            self.assertEqual(g.evaluate(5, state()).state, "available")
            self.assertEqual(g.evaluate(5, state((163,))).state, "available")
            self.assertEqual(g.evaluate(5, state(held=(163,))).state, "blocked")
            self.assertFalse(g.followups)
            self.assertEqual(g.preview(5, "accept", state()).risks, (Risk(163, "breadcrumb", False),))
            self.assertEqual(g.preview(5, "accept", state()).decision, "hold")

    def test_repeat_reset_and_unknown_recurrence(self):
        g = graph(field(16, "repeatable", True), rule(28, "closedBy", 16))
        self.assertEqual(g.evaluate(16, state((16,))).unknown, ("reset",))
        self.assertEqual(g.evaluate(16, state((16,), reset={16: False})).blocked, ("reset",))
        reset = state((16,), reset={16: True})
        self.assertEqual(g.evaluate(16, reset).state, "available")
        self.assertEqual(g.evaluate(28, reset).state, "blocked")
        self.assertEqual(g.evaluate(16, state((16,), (16,))).state, "active")
        self.assertEqual(g.evaluate(27, state((27,))).unknown, ("repeatable",))
        self.assertEqual(tuple(g.changes(state((16,)), reset)), (16,))

    def test_uncertain_sources_and_unknown_loss_must_hold(self):
        a = rule(555, "closedBy", 7321)
        b = replace(rule(7321, "closedBy", 555), evidence=replace(PROOF, confidence="reported"))
        g = graph(a, b, field(555, "repeatable", False))
        self.assertEqual(g.evaluate(7321, state((555,))).state, "blocked")
        for quest in (555, 7321):
            result = g.preview(quest, "accept", state())
            self.assertTrue(result.risks[0].uncertain)
            self.assertEqual(result.decision, "hold")
        self.assertEqual(graph(rule(282, "closedBy")).preview(287, "accept", state()).decision, "hold")
        self.assertEqual(graph(rule(5, "breadcrumb_any")).preview(
            5, "turnIn", state(held=(5,))).decision, "hold")


class GateChecks(unittest.TestCase):
    def test_masks_side_and_real_level_limits(self):
        g = graph(field(2, "races", 8589934770), field(2, "classes", 4), field(2, "side", "H"),
                  field(2, "minLevel", 16), field(2, "maxLevel", 20), field(2, "level", -1),
                  field(28, "races", 0), field(28, "classes", 0), field(28, "side", "both"))
        good = state(level=16, race_bit=1 << 33, class_bit=4, side="H")
        self.assertEqual(g.evaluate(2, good).state, "available")
        self.assertEqual(g.evaluate(2, replace(good, level=20)).state, "available")
        for change in (dict(level=15), dict(level=21), dict(race_bit=1), dict(class_bit=1), dict(side="A")):
            self.assertEqual(g.changes(good, replace(good, **change))[2][1].state, "blocked")
        self.assertEqual(g.evaluate(2, state()).unknown, ("classes", "maxLevel", "minLevel", "races", "side"))
        self.assertEqual(g.evaluate(28, state()).state, "available")

    def test_rank_standing_points_and_missing_data(self):
        g = graph(gate(90, "skill", 185, "minimum", 50),
                  gate(5201, "reputation", 589, "minimum", 4),
                  gate(5201, "reputation", 589, "points", 1500))
        good = state(skills={185: 50}, reputation={589: (4, 1500)})
        for quest in (90, 5201):
            self.assertEqual(g.evaluate(quest, good).state, "available")
            self.assertEqual(g.evaluate(quest, state()).state, "unknown")
        self.assertEqual(g.evaluate(90, state(skills={185: 49})).state, "blocked")
        for rep, status in (((3, 3000), "blocked"), ((4, 1499), "blocked"),
                            ((4, None), "unknown"), ((5, None), "available")):
            self.assertEqual(g.evaluate(5201, state(reputation={589: rep})).state, status)

    def test_world_season_spells_and_server(self):
        g = graph(gate(172, "holiday", 10, "required", True), gate(172, "world", 10, "required", False),
                  gate(90, "requiredSpell", 10, "required", True), gate(90, "excludedSpell", 11, "required", True),
                  m.Fact(m.Availability(m.Quest(28)), "serverDisabled", True, PROOF))
        ok = state(holidays={10: True}, world={10: False}, spells={10: True, 11: False})
        self.assertEqual(g.evaluate(28, ok).blocked, ("serverDisabled",))
        for key, update, quest in (("holidays", {10: False}, 172), ("world", {10: True}, 172),
                                   ("spells", {10: True, 11: True}, 90), ("spells", {10: False}, 90)):
            delta = g.changes(ok, replace(ok, **{key: update}))
            self.assertEqual(tuple(delta), (quest,))
            self.assertEqual([s.state for s in delta[quest]], ["available", "blocked"])
            self.assertEqual(g.evaluate(quest, state()).state, "unknown")

    def test_invalid_inputs_and_immutable_observations(self):
        for field_name, limit in (("minimum", -1), ("maximum", 9)):
            with self.assertRaises(ValueError):
                gate(5201, "reputation", 589, field_name, limit)
        for flags in (dict(active={27: 1}), dict(completed={True: True}), dict(side="X"),
                      dict(level=0), dict(class_bit=3), dict(reputation={589: (9, None)}),
                      dict(skills={185: -1}), dict(world={10: None})):
            with self.assertRaises(ValueError):
                Snapshot(**flags)
        log = {27: True}
        snap = Snapshot(active=log)
        log.clear()
        self.assertTrue(snap.active[27])
        with self.assertRaises(TypeError):
            snap.active[27] = False

    def test_pinned_adapter_missing_predicate_stays_unknown(self):
        facts = assertions(m.Quest(2842), {"codex": {"activePre": [2841]},
                                            "forge": {"all": [2841]}, "questdb": {}},
                           dict.fromkeys(("codex", "forge", "questdb"), PROOF.source))
        g = graph(*facts)
        self.assertEqual(g.evaluate(2842, state(held=(2841,))).unknown, ("all/1",))
        self.assertTrue(g.preview(2841, "turnIn", state(held=(2841,))).risks[0].uncertain)

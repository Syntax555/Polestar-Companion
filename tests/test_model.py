"""Small projections of Phase 05/06 cases. Player, supply, order and travel states are synthetic."""
from dataclasses import FrozenInstanceError, replace
from itertools import permutations
import json
from pathlib import Path
import unittest
from typing import get_args

from tools import model as m
from tools.catalogs import ARCHIVE

CODEX = m.Source("Polestar Codex", ARCHIVE, "1.60.1.70888", "1", "review-only")
QUESTDB = m.Source("Polestar QuestDB", ARCHIVE, None, "2", "review-only")
FIXTURE = m.Source("synthetic", "phase07-test", None, "1", "blocked")
SIM = m.Evidence(FIXTURE, "tests/test_model.py", "mock", "unknown", "supplement")
CHARACTER = m.Scope("character", "fixture")
NATIVE = replace(SIM, basis="native", observed_at=1)


def pack(source, path):
    return m.Evidence(source, f"master.jsonl#{path}", "Phase 05 projection", "reported", "catalog")


class Model(unittest.TestCase):
    def test_versioned_manifest(self):
        manifest = json.dumps(m.schema(), sort_keys=True, indent=2) + "\n"
        self.assertEqual(Path("docs/model-v2.json").read_text(), manifest)
        self.assertEqual(m.VERSION, 2)
        old = json.loads(Path("docs/model-v1.json").read_text())
        self.assertEqual(old["version"], 1)
        for subject, specs in old["fields"].items():
            for field, spec in specs.items():
                self.assertEqual(m.schema()["fields"][subject][field], spec)
        self.assertEqual(set(m.FIELDS), set(get_args(m.Subject)))

    def test_group_dispute_and_trace_are_order_independent(self):
        # Codex alone references 2955. Reordering the group or the input cannot resolve it.
        q, a, b, dangling = map(m.Quest, (4604, 4605, 4606, 2955))
        catalog = m.Catalog(frozenset((q, a, b)), frozenset((dangling,)))
        key = m.Requirement(q, "any")
        left = m.Fact(key, "members", (b, a), pack(QUESTDB, "4604/sources/questdb/any"))
        right = m.Fact(key, "members", (b, dangling, a), pack(CODEX, "4604/sources/codex/any"))
        extra = replace(left, evidence=SIM)
        same = replace(left, value=(a, b))
        finding, = m.review(catalog, [left, same, extra])
        self.assertEqual((finding.state, len(finding.facts)), ("known", 2))
        outputs = {m.canonical(m.review(catalog, facts)) for facts in permutations((left, right, extra))}
        self.assertEqual(len(outputs), 1)
        result, = json.loads(outputs.pop())
        self.assertEqual(result["state"], "conflict")
        self.assertEqual(result["unresolved"], [{"type": "Quest", "id": 2955}])
        self.assertEqual(len(result["facts"]), 3)
        sources = {c["evidence"]["source"]["provider"]: c["evidence"] for c in result["facts"]}
        self.assertIsNone(sources[QUESTDB.provider]["source"]["build"])
        self.assertEqual(sources[CODEX.provider]["source"]["build"], CODEX.build)
        self.assertEqual(sources["synthetic"]["locator"], SIM.locator)
        self.assertEqual(sources["synthetic"]["confidence"], SIM.confidence)
        self.assertEqual(sources["synthetic"]["source"]["revision"], FIXTURE.revision)
        self.assertEqual(sources["synthetic"]["source"]["rights"], "blocked")

    def test_missing_and_observed_order_do_not_create_requirements(self):
        later, earlier = m.Quest(86752), m.Quest(86746)
        catalog = m.Catalog(frozenset((later, earlier)))
        gate = m.Requirement(later, "all")
        required = m.Fact(gate, "members", (earlier,), pack(CODEX, "86752/sources/codex/all"))
        missing = m.Fact(gate, "members", m.Unknown("absent"), pack(QUESTDB, "86752/sources/questdb/all"))
        order = m.Fact(m.ObservedOrder(earlier, later), "observed", True, replace(NATIVE, basis="order"), CHARACTER)
        crumb = m.Fact(m.Requirement(later, "breadcrumb_all"), "members", (earlier,), SIM)
        results = m.review(catalog, [required, missing, order, crumb])
        self.assertEqual(len(results), 3)
        disputed, = [r for r in results if r.facts[0].subject == gate]
        self.assertEqual(disputed.state, "incomplete")
        self.assertEqual(set(disputed.facts), {required, missing})
        for subject in (gate, m.Requirement(later, "any"), m.Requirement(later, "activePre")):
            with self.assertRaisesRegex(ValueError, "order"):
                m.Fact(subject, "members", (earlier,), order.evidence)
        with self.assertRaises(ValueError):
            replace(order, evidence=required.evidence)
        for values in ((), (later,), (earlier, earlier), [earlier], (m.Item(9308),)):
            with self.subTest(values=values), self.assertRaises(ValueError):
                replace(required, value=values)

    def test_typed_references_include_nested_keys(self):
        q, obj = m.Quest(4604), m.Actor("object", 175085)
        item, instance = m.Item(9308), m.Instance("gnomeregan")
        objective = m.Objective(q, 1)
        catalog = m.Catalog(frozenset((q, obj, objective, item, instance)))
        facts = [m.Fact(q, "start", (obj,), pack(CODEX, "4604/sources/codex/start")),
                 m.Fact(objective, "goal", m.Goal("item", item), pack(CODEX, "4604/sources/codex/objectives/0")),
                 m.Fact(instance, "pages", (q,), SIM), m.Fact(item, "questItem", False, SIM)]
        self.assertEqual(len(m.review(catalog, facts)), 4)
        for ref in catalog.known:
            with self.subTest(ref=ref), self.assertRaises(ValueError):
                m.review(m.Catalog(catalog.known - {ref}), facts)
        with self.assertRaisesRegex(ValueError, "undeclared"):
            m.review(catalog, [replace(facts[0], value=(m.Actor("npc", obj.id),))])
        with self.assertRaises(ValueError):
            m.Catalog(catalog.known, frozenset((q,)))
        with self.assertRaises(ValueError):
            m.Fact(q, "end", (item,), SIM)

    def test_event_marker_cannot_resolve_as_actor(self):
        quest = m.Quest(9264)
        objective, npc = m.Objective(quest, 2), m.Actor("npc", 4103)
        marker = m.Fact(objective, "goal", m.Goal("event", m.Event(4103)),
                        pack(CODEX, "9264/sources/codex/objectives/1"))
        catalog = m.Catalog(frozenset((quest, objective)), frozenset((npc,)))
        self.assertEqual(catalog.gaps(marker), set())
        talk = m.Fact(objective, "goal", m.Goal("talk", npc), SIM)
        result, = m.review(catalog, [marker, talk])
        self.assertEqual((result.state, result.unresolved), ("conflict", (npc,)))
        unknown = replace(talk, value=m.Goal("talk", m.Unknown("absent")))
        self.assertEqual(m.review(catalog, [unknown])[0].state, "incomplete")
        no_marker = replace(marker, value=m.Goal("event", m.Event(m.Unknown("absent"))))
        self.assertEqual(m.review(catalog, [marker, no_marker])[0].state, "incomplete")
        self.assertEqual(m.review(catalog, [talk, unknown])[0].state, "incomplete")
        self.assertEqual(m.review(catalog, [marker, unknown])[0].state, "conflict")
        for kind, target in (("event", npc), ("kill", m.Event(4103)), ("object", npc), ("item", npc)):
            with self.assertRaises(ValueError):
                m.Goal(kind, target)

    def test_coordinate_units_frames_and_travel(self):
        a = m.Location.from_percent(1447, "l", 57.7, 21.6)
        b = m.Location.from_percent(1447, "l", 0, 100)
        self.assertAlmostEqual(a.x, 0.577)
        self.assertEqual((b.x, b.y), (0.0, 1.0))
        leg = m.Travel(a, b, "polestar")
        fact = m.Fact(leg, "seconds", m.Unknown("unresolved"), SIM)
        catalog = m.Catalog(frozenset((a.map,)))
        self.assertEqual(m.review(catalog, [fact])[0].state, "unknown")
        zero = replace(fact, value=0.0)
        self.assertEqual(m.canonical(zero), m.canonical(replace(zero, value=-0.0)))
        self.assertEqual(m.review(catalog, [fact, zero])[0].state, "incomplete")
        with self.assertRaises(ValueError):
            m.review(m.Catalog(frozenset()), [fact])
        for bad in (True, -0.01, 1.01, float("nan"), float("inf"), "0.5"):
            with self.assertRaises(ValueError):
                replace(a, x=bad)
        for bad in (True, -1, 101, float("nan"), float("-inf")):
            with self.assertRaises(ValueError):
                m.Location.from_percent(1447, "l", 0, bad)
        with self.assertRaises(ValueError):
            m.Location.from_percent(1447, "world", 0, 0)
        with self.assertRaises(ValueError):
            m.Travel(a, replace(b, frame="era"), "walk")
        with self.assertRaises(ValueError):
            replace(fact, value=-1.0)

    def test_unavailable_unknown_false_and_account_scope(self):
        quest = m.Quest(4604)
        key = m.Availability(quest)
        catalog = m.Catalog(frozenset((quest,)))
        char = m.Fact(key, "completed", False, NATIVE, CHARACTER)
        account = replace(char, scope=m.Scope("account", "fixture"), value=True)
        unavailable = replace(char, field="unavailable", value=m.Unknown("restricted"))
        self.assertEqual(sorted(r.state for r in m.review(catalog, [char, account, unavailable])),
                         ["known", "known", "unknown"])
        self.assertEqual(m.review(catalog, [char, replace(char, value=True)])[0].state, "conflict")
        with self.assertRaises(ValueError):
            replace(char, value=0)
        with self.assertRaises(ValueError):
            replace(char, field="eligibleNow", scope=account.scope)
        with self.assertRaises(ValueError):
            m.Fact(key, "serverDisabled", True, NATIVE)
        with self.assertRaises(ValueError):
            replace(char, field="sessionDisabled")

    def test_evidence_and_contract_validation(self):
        for bad in (0, -1, 1.0, True, "4604"):
            with self.assertRaises(ValueError):
                m.Quest(bad)
        for field in ("provider", "revision", "build", "schema", "rights"):
            with self.assertRaises(ValueError):
                replace(FIXTURE, **{field: " "})
        for field in ("source", "locator", "transform", "confidence", "basis"):
            with self.assertRaises(ValueError):
                replace(SIM, **{field: ""})
        with self.assertRaises(ValueError):
            replace(NATIVE, observed_at=None)
        with self.assertRaises(ValueError):
            m.Scope("character")
        with self.assertRaises(ValueError):
            m.Fact(m.Quest(4604), "repeatable", True, None)
        with self.assertRaises(ValueError):
            m.Fact(m.Quest(4604), "unreviewed", m.Unknown("absent"), SIM)
        with self.assertRaises(FrozenInstanceError):
            SIM.locator = "tampered"

    def test_proposal_retains_the_exact_original(self):
        a, b = m.Actor("npc", 332), m.Actor("npc", 466)
        q = m.Quest(84377)
        original = m.Fact(q, "end", (a, b), pack(CODEX, "84377/sources/codex/end"))
        proposed = replace(original, value=(a,), evidence=replace(SIM, basis="correction"))
        edit = m.Correction(original, proposed, "test the reviewed upstream hand-in discrepancy")
        catalog = m.Catalog(frozenset((q, a, b)))
        result, = m.review(catalog, [original], [edit])
        self.assertEqual((result.state, result.facts, result.corrections), ("conflict", (original,), (edit,)))
        with self.assertRaises(ValueError):
            m.review(catalog, [proposed])
        with self.assertRaises(ValueError):
            m.review(catalog, [replace(original, evidence=SIM)], [edit])
        with self.assertRaises(ValueError):
            replace(edit, rationale="")
        for bad in (replace(proposed, field="start"), replace(proposed, scope=CHARACTER),
                    replace(proposed, evidence=SIM), replace(proposed, value=original.value)):
            with self.assertRaises(ValueError):
                replace(edit, proposed=bad)

    def test_numeric_order_and_independent_groups(self):
        later, a, b = map(m.Quest, (4604, 4605, 4606))
        low = m.Quest(90)
        group = m.Requirement(later, "any")
        candidates = [m.Fact(group, "members", (a,), SIM),
                      m.Fact(replace(group, group=2), "members", (b,), SIM),
                      m.Fact(later, "classes", 0, SIM), m.Fact(low, "classes", 1, SIM)]
        catalog = m.Catalog(frozenset((a, b, low, later)))
        findings = m.review(catalog, candidates)
        self.assertEqual([r.facts[0].subject for r in findings[:2]], [low, later])
        self.assertEqual(len(findings), 4)
        self.assertEqual(findings, m.review(catalog, reversed(candidates)))

    def test_supply_and_profession_gate(self):
        item = m.Item(9308)
        bag = m.Supply(item, "bag")
        gate = m.Gate(m.Quest(90), "skill", 185)
        catalog = m.Catalog(frozenset((gate.quest, gate, item)))
        rank = m.Fact(gate, "minimum", 50, pack(CODEX, "90/sources/codex/rank"))
        stock = m.Fact(bag, "count", 0, NATIVE, CHARACTER)
        self.assertEqual(len(m.review(catalog, [rank, stock])), 2)
        for invalid in (-1, True):
            with self.assertRaises(ValueError):
                replace(rank, value=invalid)
        with self.assertRaises(ValueError):
            replace(stock, scope=m.Scope("catalog"))
        with self.assertRaises(ValueError):
            m.Supply(item, "vendor", m.Actor("object", 175085))
        with self.assertRaises(ValueError):
            m.Supply(item, "container", item)

"""Offline register checks. The full replay needs only the ignored Phase 05 ledgers."""
from collections import Counter
import json
from pathlib import Path
import tempfile
import unittest

from tools import addon, gaps


class Gaps(unittest.TestCase):
    def setUp(self):
        self.document = gaps.REGISTER.read_text(encoding="utf-8")
        self.report = json.loads(gaps.REPORT.read_bytes())

    def test_decisions_cover_the_inventory(self):
        fields = gaps.check_register(self.document, self.report)
        self.assertEqual(Counter(scope for scope, _ in fields),
                         dict(quest=57, objective=13, ledger=9, evidence=22, journal=24,
                              entity=12, gap=4, review=15, live=19))
        self.assertEqual({source for source, _ in fields.values()}, gaps.CLASSES)
        self.assertEqual(fields["quest", "breadcrumb_any"], ("licensed open source", "USE"))
        self.assertEqual(fields["objective", "id"], ("existing accessor", "USE"))
        self.assertEqual(fields["review", "gearDungeonBit"], ("derivable", "OMIT"))

    def test_reject_unreviewed_or_duplicate_fields(self):
        for names in ("level", "level level minLevel", "level minLevel extra"):
            with self.subTest(names=names), self.assertRaises(ValueError):
                gaps.check_register(self.document.replace("level minLevel", names, 1), self.report)
        self.report["fieldCoverage"]["forge"]["objectiveFields"]["extra"] = 1
        with self.assertRaisesRegex(ValueError, "extra"):
            gaps.check_register(self.document, self.report)

    def test_reject_invalid_source_decision_or_provider(self):
        for before, after in (("existing accessor", "guess"), ("| USE |", "| TBD |"),
                              ("| USE | OMIT |", "| USE | USE |"),
                              ("unresolved | DEFER", "unresolved | USE"),
                              ("native API | DEFER", "native API | USE"),
                              ("manual correction | DEFER", "ForeverDB candidate | DEFER")):
            with self.subTest(change=after), self.assertRaises(ValueError):
                gaps.check_register(self.document.replace(before, after, 1), self.report)

    def test_unknowns_stay_open(self):
        fields = gaps.check_register(self.document, self.report)
        for key in ("availability", "serverDisabled"):
            self.assertEqual(fields["ledger", key][1], "DEFER")
            with self.assertRaises(ValueError):
                gaps.check_register(self.document, {**self.report, key: False})
        for key in self.report["gaps"]:
            self.assertEqual(fields["gap", key][1], "DEFER")
        self.assertEqual(fields["live", "sessionDisabled"], ("native API", "DEFER"))

    def test_sightings_do_not_double_count_new_or_removed_quests(self):
        seen = {"observed": ["trusted"]}
        self.assertTrue(gaps.candidate({"sources": {}, "evidence": seen}))
        self.assertFalse(gaps.candidate({"sources": {"codex": {}}, "evidence": seen}))
        for evidence in ({}, {"observed": ["stale"]}, {**seen, "newQuest": [True]},
                         {**seen, "correction": [{"remove": True}]}):
            self.assertFalse(gaps.candidate({"sources": {}, "evidence": evidence}))

    def test_ledger_absence_and_typed_targets(self):
        # Reduced from the pinned ledger. Only Forge records this item objective.
        quest = {"id": 81570, "availability": "unknown", "serverDisabled": "unknown",
                 "sources": {"codex": {}, "questdb": {},
                             "forge": {"objectives": [{"kind": "item", "id": 217281, "count": 1}],
                                       "unresolvedEntities": [["objective", "item", 217281]]}}}
        entity = {"kind": "item", "id": 217281, "sources": {}}
        fields = {("ledger", key): None for key in quest}
        missing, candidates = gaps.measure([quest], [entity], fields)
        self.assertEqual(missing, {"start": 1, "end": 1, "item": 1, "affectedQuests": 1})
        self.assertFalse(candidates)
        quest["serverDisabled"] = False
        with self.assertRaisesRegex(ValueError, "server state"):
            gaps.measure([quest], [entity], fields)

    def test_replay_rejects_modified_inputs(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "master.jsonl").write_text("{}\n")
            with self.assertRaisesRegex(ValueError, "master.jsonl digest"):
                gaps.replay(root, self.report, {})

    def test_packaged_companion_has_no_provider_reference(self):
        # The packaging and Lua suites also run both TOCs without an external service.
        for file in addon.SOURCE.iterdir():
            self.assertNotRegex(file.read_text().lower(), r"forever[-_]?db|x-api-key")

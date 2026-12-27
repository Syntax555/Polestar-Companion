"""Offline inventory regressions. Real IDs and the complete generated files are checked by verify_inventory."""
import json
import tempfile
import unittest
from pathlib import Path

from tools import catalogs as packs, forge, inventory, journal


class CatalogTests(unittest.TestCase):
    def test_strict_rows_and_names(self):
        with self.assertRaises(ValueError):
            packs.entries("86752\trow\nignored")
        with self.assertRaisesRegex(ValueError, "duplicate"):
            packs.entries("86752\trow\n86752\trow")
        with self.assertRaisesRegex(ValueError, "duplicate"):
            forge.decode('{"86752":1,"86752":2}')
        with self.assertRaisesRegex(ValueError, "names"):
            packs.codex(['C.Register("quest", "86752\\tlabel", "86746\\trow", 86746, 86746)'], "quest")
        for value in (0, -1, True, 2.5):
            with self.assertRaises(ValueError):
                packs.positive(value)

    def test_no_silent_chunk_loss(self):
        chunk = 'R("quests", 86752, 86752, [[\n\n86752\t\'fixture\n]])\n'
        header = "if not Q.AddChunk then return end\nlocal R = Q.AddChunk\n"
        self.assertEqual(list(packs.questdb(header + chunk, "quests")), [86752])
        for bad in (chunk + chunk, chunk + "unexpected", chunk.replace("86752,", "86746,", 1)):
            with self.assertRaises(ValueError):
                packs.questdb(header + bad, "quests")

    def test_questdb_typed_endpoints_and_high_bits(self):
        # Reduced 4604 and 2, checked directly in the release.
        q = packs.questdb_quest("'fixture;30;25;;;;-175085;-175085;;{4605,4606;;{2,9308,1".split(";"))
        self.assertEqual(q["start"], [["object", 175085]])
        self.assertEqual(q["any"], [4605, 4606])
        self.assertEqual(q["objectives"][0], {"kind": "item", "id": 9308, "count": 1})
        q = packs.questdb_quest("'fixture;30;20;178;;2;;12696;16305;6383;;;1440;;;;;2;16305".split(";"))
        self.assertEqual(q["races"], 8589934770)
        self.assertEqual(q["start"], [["item", 16305]])
        self.assertEqual(q["end"], [["npc", 12696]])

    def test_event_index_is_not_an_entity(self):
        fields = ["'fixture"] + [""] * 10 + ["{4,1", "", "{1440,0,48.9,69.6"]
        q = packs.questdb_quest(fields)
        self.assertEqual(q["objectives"], [{"kind": "event", "point": [1440, "e", 48.9, 69.6]}])
        self.assertEqual(list(inventory.references(q, "questdb")), [])
        for bad in ("{4,2", "{4,0", "{4", "{7,1"):
            fields[11] = bad
            with self.assertRaises(ValueError):
                packs.questdb_quest(fields)

    def test_codex_distinguishes_requirements(self):
        fields = [""] * 15 + ["r576,4", "G576,4", "n", "l185,", "M0", "R", "y"]
        fields[11] = "86746"
        q = packs.codex_quest("fixture", fields)
        self.assertEqual(q["all"], [86746])
        self.assertEqual(q["acceptGate"], [576, 4])
        self.assertEqual(q["rewardGate"], [576, 4])
        self.assertTrue(q["unseen"] and q["repeatable"] and q["noRep"])
        self.assertNotIn("rank", q)
        self.assertNotIn("seen", q)
        self.assertEqual(q["money"], 0)
        for tag in ("?", "p1440,489,696,e"):
            with self.assertRaises(ValueError):
                packs.codex_quest("fixture", fields + [tag])

    def test_missing_is_distinct_from_zero_or_false(self):
        self.assertEqual(inventory.compare(None, 0), "rightOnly")
        self.assertEqual(inventory.compare(False, None), "leftOnly")
        self.assertEqual(inventory.compare(None, None), "absentBoth")
        self.assertEqual(inventory.compare([4605], [4606]), "different")
        self.assertEqual(inventory.normalized({"any": [4606, 4605]}, "any", "codex"), [4605, 4606])

    def test_ledger_keeps_dangling_and_removed_ids(self):
        a = inventory.Inventory()
        a.reference(4604, "codex.any", 2955)
        a.add(2358, "correction", {"remove": True})
        self.assertEqual(sorted(a.rows), [2358, 2955, 4604])
        self.assertEqual(a.rows[2955]["incoming"], [["codex.any", 4604]])
        self.assertEqual(a.rows[2358]["serverDisabled"], "unknown")
        self.assertEqual(a.rows[2955]["availability"], "unknown")

    def test_forge_breadcrumbs_and_row_loss(self):
        tables = {k: [] for k in forge.TABLES}
        tables["quest"] = [{"id": 86752, "side": 0, "races": 0}]
        tables["quest_prereq"] = [{"quest": 86752, "mode": "all", "pre": 86746, "breadcrumb": True}]
        qs, entities = forge.forge_records(tables)
        self.assertNotIn("all", qs[86752])
        self.assertEqual(qs[86752]["breadcrumb_all"], [86746])
        self.assertEqual(qs[86752]["races"], 0)
        a = inventory.Inventory()
        a.report["forge"] = {"counts": {k: len(v) for k, v in tables.items()}}
        a.entities = {"forge": entities}
        a.frame_count = 0
        a.search = set()
        a.primary("forge", qs)
        qs[86752].pop("breadcrumb_all")
        with self.assertRaisesRegex(ValueError, "row loss in quest_prereq"):
            a.balance({"forge": qs})

    def test_map_units_missing_spawns_and_outliers(self):
        frame = {"ui_map": 1440, "left": 100, "right": 0, "top": 100, "bottom": 0}
        self.assertEqual(forge.project([frame], {"x": 20, "y": 70}), [1440, "l", 30, 80])
        self.assertIsNone(forge.project([frame], {"x": 120, "y": 70}))
        o = packs.codex_entity("object", ["", "", "1440,e,489,696"])
        self.assertEqual(o["points"], [[1440, "e", 48.9, 69.6]])
        self.assertEqual(inventory.spatial({"points": []})["points"], 0)
        self.assertEqual(inventory.spatial({"points": [[1440, "l", -1, 0]]})["outside"], 1)

    def test_journal_is_data_only(self):
        self.assertEqual(journal.literal('{chain={[4604]={id=4604}}}')["chain"][4604]["id"], 4604)
        for text in ('{id=4604,id=4605}', '{id=run()}', '{}; run()'):
            with self.assertRaises(ValueError):
                journal.literal(text)

    def test_bad_digest_writes_nothing(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "Polestar-0.5.1.zip").write_bytes(b"fixture")
            with self.assertRaisesRegex(ValueError, "digest"):
                inventory.generate(root, root / "out")
            self.assertFalse((root / "out").exists())

    def test_coverage_baseline(self):
        report = json.loads(inventory.REPORT.read_bytes())
        self.assertEqual(report["polestarCommit"], packs.RELEASE)
        self.assertEqual(report["zipSha256"], packs.ARCHIVE)
        self.assertEqual(report["ledgerRows"], sum(report["membership"].values()))
        self.assertEqual(report["ledgerRows"], 6593)
        self.assertEqual(report["indicators"]["noPrimaryRecord"], 396)
        self.assertEqual(report["indicators"]["removedByForge"], 83)
        self.assertEqual(report["indicators"]["omittedFromSearch"], 140)
        self.assertEqual(report["supplementary"]["gear"], {"dungeonBit": 0, "codexDungeonOrRaid": 406})
        self.assertEqual(report["journal"]["distinctPageQuests"], 820)
        self.assertEqual(report["unresolvedQuestReferences"], {"codex.any": 1})
        self.assertEqual(report["serverDisabled"], "unknown")
        for name, (read, kept) in report["inputAndAccounted"].items():
            self.assertEqual(read, kept, name)
        for stats in report["comparison"].values():
            for field, counts in stats.items():
                if field != "shared":
                    self.assertEqual(sum(counts.values()), stats["shared"], field)

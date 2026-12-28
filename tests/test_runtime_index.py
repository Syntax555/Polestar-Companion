"""Small, verified dependency examples with synthetic rejection cases."""
from copy import deepcopy
import json
from pathlib import Path
import tempfile
import unittest

from tools import addon, catalogs, inventory, runtime_index as ri


def quest(q, codex=None, questdb=None):
    return {"id": q, "sources": {"codex": codex or {}, "questdb": questdb or {}}}


def fixture():
    return [quest(4604, {"any": [2955, 4605, 4606]}, {"any": [4605, 4606]}),
            quest(4605), quest(4606), {"id": 2955, "sources": {}},
            quest(86752, {"all": [86746]}), quest(86746),
            quest(535, {"parent": 533}), quest(533),
            quest(2842, {"activePre": [2841]}), quest(2841)]


class RuntimeIndex(unittest.TestCase):
    def test_only_missing_edges_with_predicate_and_unresolved_member(self):
        rows = fixture()
        edges, counts = ri.delta(rows)
        self.assertEqual(edges, [(533, 535, 3), (2841, 2842, 4), (2955, 4604, 1), (86746, 86752, 2)])
        self.assertEqual((counts["sharedEdgesOmitted"], counts["unresolvedKeys"]), (2, 1))
        self.assertEqual(ri.delta(reversed(rows)), (edges, counts))
        rows[0]["sources"]["codex"]["any"].reverse()
        self.assertEqual(ri.delta(rows), (edges, counts))

    def test_same_id_other_predicate_remains_distinct(self):
        rows = [quest(535, {"parent": 533}, {"any": [533]}), quest(533)]
        edges, counts = ri.delta(rows)
        self.assertEqual(edges, [(533, 535, ri.TAGS["parent"])])
        self.assertEqual(counts["questdbOnly"], 1)
        self.assertEqual(ri.delta([quest(555)])[0], [])

    def test_identical_numeric_and_binary_values(self):
        edges, _ = ri.delta(fixture())
        files = ri.encode(edges)
        packed = files["Reverse.bin"]
        self.assertEqual(len(packed), 7 * len(edges))
        self.assertEqual([(int.from_bytes(packed[i:i+3]), int.from_bytes(packed[i+3:i+6]), packed[i+6])
                          for i in range(0, len(packed), 7)], edges)
        lines = files["Reverse.lua"].decode().splitlines()[1:-1]
        self.assertEqual([tuple(map(int, row.rstrip(",").split(","))) for row in lines], edges)

    def test_invalid_facts_and_lost_references(self):
        for rows in ([quest(535, {"parent": 533})], [quest(533), quest(533)],
                     [quest(535, {"all": [535]})], [quest(535, {"activePre": [533, 533]}), quest(533)],
                     [quest(535, {"all": 533})], [{"id": 535, "sources": {"codex": {}}}],
                     [quest(True)], [quest(533)] + [quest(q, {"parent": 533}) for q in (535, 555, 282, 287, 4604)]):
            with self.subTest(rows=rows), self.assertRaises(ValueError):
                ri.delta(rows)

    def test_invalid_tags_overflow_and_nondeterministic_order(self):
        for edges in ([(533, 535, 5)], [(0x1000000, 535, 3)], [(533, -1, 3)],
                      [(533, 535, 3)] * 2, [(2841, 2842, 4), (533, 535, 3)]):
            with self.assertRaises(ValueError):
                ri.encode(edges)

    def test_input_hash_checked_before_generation(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory / "master.jsonl").write_text("{}")
            with self.assertRaisesRegex(ValueError, "master digest"):
                ri.build(directory, directory)
            self.assertEqual(list(directory.iterdir()), [directory / "master.jsonl"])

    def test_manifest_and_ignored_candidates(self):
        manifest = json.loads(ri.MANIFEST.read_bytes())
        self.assertEqual(ri.render(manifest).encode(), ri.MANIFEST.read_bytes())
        self.assertEqual(manifest["polestar"]["revision"], catalogs.RELEASE)
        self.assertEqual(manifest["polestar"]["archiveSha256"], catalogs.ARCHIVE)
        self.assertIsNone(manifest["polestar"]["questdb"]["clientBuild"])
        self.assertFalse(manifest["clientReference"]["liveVerified"])
        self.assertEqual(manifest["counts"]["edges"], 78)
        self.assertEqual(manifest["localOnly"]["Reverse.bin"]["bytes"], 78 * 7)
        self.assertFalse(set(manifest["localOnly"]) & set(addon.FILES))
        for tool in ("runtime_index.py", "Reverse.lua"):
            self.assertEqual(manifest["tools"][tool], inventory.digest(Path("tools") / tool))

    def test_reader_and_distribution_gate_fail_closed(self):
        manifest = json.loads(ri.MANIFEST.read_bytes())
        files = addon.sources(addon.SOURCE)
        for key in ("bundleDelta", "publish", "upstreamData"):
            modified = deepcopy(manifest)
            modified["licenseGate"][key] = True
            with self.assertRaisesRegex(ValueError, "license gate"):
                addon.check_readers(files, modified)
        for invalid in ({}, None, {"schema": True}, {"schema": 1, "licenseGate": None}):
            with self.assertRaises(ValueError):
                addon.check_readers(files, invalid)
        files["QuestData.lua"] += b"-- source drift"
        with self.assertRaisesRegex(ValueError, "data reader"):
            addon.check_readers(files, manifest)

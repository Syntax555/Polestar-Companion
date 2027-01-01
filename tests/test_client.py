"""Offline checks for the Phase 02 probe and its pinned API evidence."""
import re
import tempfile
import unittest
from pathlib import Path

from verify_client import MATRIX, PIN, PROBE, index, inventory, render, targets


class ClientEvidence(unittest.TestCase):
    def test_probe_manifests(self):
        matrix = MATRIX.read_text()
        self.assertIn(PIN, matrix)
        self.assertIn("build 70790 • interface 16001", matrix)
        for suffix, marker in (("", "Base"), ("_Camelot", "Camelot")):
            toc = PROBE / (PROBE.name + suffix + ".toc")
            lines = toc.read_text().splitlines()
            self.assertIn("## Interface: 16001", lines)
            self.assertIn("## Title: Polestar Companion Probe", lines)
            self.assertIn("## SavedVariables: PolestarCompletionistProbeDB", lines)
            files = [line for line in lines if line and not line.startswith("#")]
            self.assertEqual(files, [marker + ".lua", "Targets.lua", "Probe.lua"])
            for name in files:
                self.assertTrue((PROBE / name).is_file(), name)
            self.assertIn(f'ns.variant = "{marker}"', (PROBE / files[0]).read_text())

    def test_target_coverage(self):
        topics = ("Client Character History Objectives Inventory Bank Professions Recipes "
                  "Reputation Auctions Maps Transport Group Lockouts Timing Profiling").split()
        groups = targets()
        self.assertEqual([topic for topic, _, _ in groups], topics)
        sections = MATRIX.read_text().split("\n## ")[1:]
        self.assertEqual(len(sections), len(groups))
        seen = set()
        for (topic, calls, events), section in zip(groups, sections):
            with self.subTest(topic=topic):
                self.assertEqual(section.splitlines()[0], topic)
                self.assertEqual(re.findall(r"^\| `([\w.]+)", section, re.M), calls)
                self.assertEqual(re.findall(r"^- `(\w+)\(", section, re.M), events)
                for name in calls + events:
                    self.assertNotIn(name, seen)
                    seen.add(name)

    def test_unreviewed_export_rejected_before_parsing(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "docs").mkdir()
            (root / "docs/api.json").write_bytes(b"modified")
            with self.assertRaisesRegex(ValueError, "unreviewed input docs/api.json"):
                render(root)

    def test_presence_is_separate_from_a_signature(self):
        raw = {"Global": "function", "C_Test": ["Read"]}
        self.assertTrue(inventory(raw, "Global"))
        self.assertTrue(inventory(raw, "C_Test.Read"))
        self.assertFalse(inventory(raw, "C_Test"))
        self.assertFalse(inventory(raw, "C_Test.Missing"))
        matrix = MATRIX.read_text()
        self.assertIn("| `GetProfessions` | — | — | yes |", matrix)
        self.assertIn("| `GetItemCount` | — | — | — |", matrix)

    def test_homonyms_preserve_system_and_line(self):
        systems = [{"name": source, "functions": [{"name": "Read"}], "events": []}
                   for source in ("Clock", "Widget")]
        api = {"globals": {}, "systems": systems}
        lua = "-- embedded\rcontrol\n" + "function Read() end\n" * 2
        names, _ = index(api, lua, '"Enum"')
        self.assertEqual([(s, line) for s, _, line in names["Read"]],
                         [("Clock", 2), ("Widget", 3)])
        for broken in (lua.replace("Read", "Write"), ""):
            with self.assertRaisesRegex(ValueError, "differs from definition"):
                index(api, broken, '"Enum"')

    def test_conflicting_payloads_rejected(self):
        systems = [{"name": "Signal", "functions": [],
                    "events": [{"literalName": "CHANGED", "payload": payload}]}
                   for payload in ([], [{"name": "count", "type": "number"}])]
        with self.assertRaisesRegex(ValueError, "ambiguous payload for CHANGED"):
            index({"globals": {}, "systems": systems}, "", '"Enum"')

"""Offline-only Phase 35 save fixtures. The pinned-engine replay supplies the generated case."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from tools import migrate


OWNER = "Player-1-0000ABCD"
DATA = b"""PolestarCompletionistCharDB = {
    ["owner"] = "Player-1-0000ABCD",
    ["version"] = 2,
    ["turnedIn"] = { [257] = 1700000000, },
    ["completedAt"] = {
        nil, -- [1]
        1700000001, -- [2]
        [555] = 1700000002,
    },
    ["bank"] = { [733] = {count = 7, at = 1700000003}, },
    ["settings"] = { version = 1, budget = 1234, ah = false, group = "allow", pvp = "defer",
        scope = 1429, performance = "low", stability = "steady",
        destination = {kind = "travel", map = 1429, x = 0.3, y = 8e-1}
    },
}
"""
EXPECTED = DATA.replace(b"PolestarCompletionistCharDB", b"PolestarCompanionCharDB")


class CharacterMigration(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.folder = self.root / "Test" / "SavedVariables"
        self.folder.mkdir(parents=True)
        self.source = self.folder / "PolestarCompletionist.lua"
        self.target = self.folder / "PolestarCompanion.lua"
        self.source.write_bytes(DATA)

    def apply(self):
        return migrate.migrate(self.folder, OWNER, apply=True)

    def test_apply_retry_and_rollback_preserve_originals(self):
        for other in ("Polestar.lua", "PolestarCompletionist.lua.bak"):
            (self.folder / other).write_bytes(b"untouched")
        originals = {p: p.read_bytes() for p in self.folder.iterdir()}
        self.assertIn("Validated", migrate.migrate(self.folder, OWNER))
        self.assertEqual(set(self.folder.iterdir()), originals.keys())
        self.apply()
        self.assertEqual(self.target.read_bytes(), EXPECTED)
        parsed = migrate.parse(EXPECTED, "PolestarCompanionCharDB")
        self.assertEqual(parsed["completedAt"], {2: 1700000001, 555: 1700000002})
        self.assertEqual(parsed["settings"]["destination"]["y"], 0.8)
        before = self.target.stat()
        self.assertIn("Already migrated", self.apply())
        after = self.target.stat()
        self.assertEqual((after.st_ino, after.st_mtime_ns), (before.st_ino, before.st_mtime_ns))
        # Rehearse manual rollback with a newer target. No reverse import.
        changed = EXPECTED.replace(b"1234", b"1235")
        self.target.write_bytes(changed)
        backup = self.root / "after-test.lua"
        self.target.rename(backup)
        self.assertEqual(backup.read_bytes(), changed)
        self.assertEqual({p: p.read_bytes() for p in self.folder.iterdir()}, originals)
        self.apply()
        self.assertEqual(self.target.read_bytes(), EXPECTED)

    def test_character_isolation_and_byte_preservation(self):
        other = self.root / "Alt" / "SavedVariables"
        other.mkdir(parents=True)
        alt = "Player-1-0000ABCE"
        raw = b"\xef\xbb\xbf\r\n" + DATA.replace(OWNER.encode(), alt.encode()).replace(b"\n", b"\r\n")
        (other / self.source.name).write_bytes(raw)
        with self.assertRaisesRegex(ValueError, "owner"):
            migrate.migrate(other, OWNER, apply=True)
        self.assertFalse((other / self.target.name).exists())
        migrate.migrate(other, alt, apply=True)
        self.assertFalse(self.target.exists())
        self.apply()
        self.assertEqual(self.target.read_bytes(), EXPECTED)
        self.assertEqual((other / self.target.name).read_bytes(), raw.replace(b"Completionist", b"Companion", 1))

    def test_refuse_newer_foreign_or_modified_destination(self):
        for other in (EXPECTED.replace(b'"version"] = 2', b'"version"] = 3'),
                      EXPECTED.replace(OWNER.encode(), b"private-alt"), b"", b"truncated", EXPECTED + b"\n"):
            self.target.write_bytes(other)
            with self.assertRaisesRegex(ValueError, "destination"):
                self.apply()
            self.assertEqual(self.target.read_bytes(), other)
            self.assertEqual(self.source.read_bytes(), DATA)
        backup = self.target.with_suffix(".lua.bak")
        self.target.rename(backup)
        with self.assertRaisesRegex(ValueError, "backup"):
            self.apply()
        self.assertFalse(self.target.exists())
        self.assertEqual(backup.read_bytes(), other)

    def test_linked_inputs_and_outputs_are_rejected(self):
        real = self.root / "private.lua"
        self.source.rename(real)
        try:
            self.source.symlink_to(real)
        except OSError as exc:
            self.skipTest(f"symlink unavailable: {exc}")
        with self.assertRaises(ValueError):
            self.apply()
        self.source.unlink()
        self.source.write_bytes(DATA)
        self.target.symlink_to(real)
        with self.assertRaises(ValueError):
            self.apply()
        self.assertEqual(real.read_bytes(), DATA)

    def test_interrupt_and_retry_never_publish_partial_files(self):
        for op in ("fsync", "link"):
            with patch("tools.migrate.os." + op, side_effect=OSError("interrupted")), self.assertRaises(OSError):
                self.apply()
            self.assertEqual(list(self.folder.iterdir()), [self.source])
            self.assertEqual(self.source.read_bytes(), DATA)
        # A forced shutdown may leave staging debris. Never treat it as a save.
        orphan = self.folder / ".polestar-orphan.tmp"
        orphan.write_bytes(b"partial")
        self.apply()
        self.assertEqual(self.target.read_bytes(), EXPECTED)
        self.assertEqual(orphan.read_bytes(), b"partial")

    def test_concurrent_change_never_overwrites(self):
        link = os.link

        def race(temp, target):
            target.write_bytes(b"another save")
            link(temp, target)

        with patch("tools.migrate.os.link", side_effect=race), self.assertRaises(FileExistsError):
            self.apply()
        self.assertEqual(self.target.read_bytes(), b"another save")
        self.assertEqual(self.source.read_bytes(), DATA)

    def test_intervening_source_change_cancels_publication(self):
        def change(_):
            self.source.write_bytes(b"changed while staging")

        with patch("tools.migrate.os.fsync", side_effect=change), self.assertRaisesRegex(ValueError, "Source"):
            self.apply()
        self.assertEqual(self.source.read_bytes(), b"changed while staging")
        self.assertFalse(self.target.exists())

    def test_optional_sections_and_bank_bound(self):
        base = b'PolestarCompletionistCharDB={version=2,owner="Player-1-0000ABCD",turnedIn={},bank={'
        sample = b"{count=0,at=1700000000},"
        self.source.write_bytes(base + sample * 129 + b"}}")
        with self.assertRaises(ValueError):
            self.apply()
        self.assertFalse(self.target.exists())
        minimal = base + sample * 128 + b"}}"
        self.source.write_bytes(minimal)
        self.apply()
        self.assertEqual(self.target.read_bytes(), minimal.replace(b"Completionist", b"Companion"))

    def test_malformed_schema_is_held_without_partial_transfer(self):
        for old, new in ((b'"version"] = 2', b'"version"] = 3'), (b"version = 1", b"version = 2"),
                         (b"ah = false", b"ah = 1"), (b"1234", b"2147483648"), (b"x = 0.3", b"x = 2"),
                         (b"1700000000", b"false"), (b"1700000001", b"0"), (b"1700000003", b"9007199254740991"),
                         (b"count = 7", b"count = -1"), (b"[257]", b"[0]"), (b"[555]", b"[2]"),
                         (b"[733]", b"[2147483648]"), (b"allow", b"unknown"),
                         (b"scope = 1429", b"scope = 1, risk = true"), (b"count = 7", b"count=7, count=7")):
            with self.subTest(field=old):
                raw = DATA.replace(old, new)
                self.assertNotEqual(raw, DATA)
                self.source.write_bytes(raw)
                with self.assertRaises(ValueError):
                    self.apply()
                self.assertEqual(self.source.read_bytes(), raw)
                self.assertFalse(self.target.exists())

    def test_reject_executable_or_ambiguous_syntax_and_excess_input(self):
        for raw in (DATA + b"print(1)", DATA + DATA, DATA.replace(b"1234", b"(function() return 1 end)()"),
                    DATA.replace(b"1234", b"1+1"), DATA.replace(b"-- [1]", b"--[["),
                    DATA.replace(b"[257]", b"[tonumber(257)]"), DATA[:-4], EXPECTED,
                    DATA + b" " * migrate.LIMIT, DATA.replace(b"1234", b"{" * 10000)):
            with self.assertRaises(ValueError):
                migrate.parse(raw, "PolestarCompletionistCharDB")

    def test_cli_dry_run_and_redaction(self):
        command = [sys.executable, "-B", "tools/migrate.py", self.folder, "--owner"]
        for owner, code in ((OWNER, 0), ("private-alt", 1)):
            run = subprocess.run([*command, owner], capture_output=True, text=True)
            self.assertEqual(run.returncode, code)
            self.assertNotIn(owner, run.stdout + run.stderr)
            self.assertNotIn(OWNER, run.stdout + run.stderr)
            self.assertFalse(self.target.exists())

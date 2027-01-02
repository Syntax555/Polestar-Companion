"""Only disposable directories and byte-verified private preview archives."""
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import stat
import subprocess
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZIP_STORED, ZipFile

from tools import addon, preview


class PrivatePreview(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        dist = patch.object(addon, "DIST", self.root / "dist")
        dist.start()
        self.addCleanup(dist.stop)

    def test_exact_archive_and_review(self):
        path = preview.build()
        original = path.read_bytes()
        self.assertEqual(preview.build().read_bytes(), original)
        self.assertEqual(path.name, "PolestarCompanion-0.22.0-preview.1.zip")
        self.assertEqual(original, preview.verify(path))
        review = json.loads(preview.REVIEW.read_bytes())
        self.assertEqual(review["asset"]["sha256"], sha256(original).hexdigest())
        self.assertEqual(review["supportedLiveBuilds"], [])
        self.assertEqual(review["proposedTag"], "v0.22.0-preview.1")
        self.assertEqual(review["release"], {
            "prerelease": True, "latest": False, "url": None, "published": False,
            "distributionApproved": False, "ownerApproved": False, "playableAlpha": "BLOCKED",
            "developerPreview": "PENDING", "speed": False,
        })
        shared = ["Adapters.lua", "QuestData.lua", "Choices.lua", "Diagnostics.lua"]
        markers = ["Field_standard.lua", "Field_Camelot.lua"]
        names = [f"PolestarCompanion/{n}" for n in [*shared, *markers, *addon.TOCS]]
        with ZipFile(path) as archive:
            self.assertIsNone(archive.testzip())
            self.assertFalse(archive.comment)
            self.assertCountEqual(archive.namelist(), names)
            self.assertCountEqual(review["asset"]["files"], names)
            for info in archive.infolist():
                self.assertEqual(info.compress_type, ZIP_STORED)
                self.assertEqual(info.external_attr >> 16, stat.S_IFREG | 0o644)
                self.assertFalse(info.flag_bits or info.extra or info.comment)
                self.assertEqual(info.date_time, (1980, 1, 1, 0, 0, 0))
                data = archive.read(info)
                self.assertEqual(review["asset"]["files"][info.filename],
                                 {"bytes": len(data), "sha256": sha256(data).hexdigest()})
            for toc, marker in zip(addon.TOCS, markers, strict=True):
                text = archive.read("PolestarCompanion/" + toc).decode()
                self.assertNotIn("SavedVariables", text)
                self.assertIn("## Title: Polestar Companion (Developer Preview)\n", text)
                self.assertIn("## Version: 0.22.0-preview.1\n", text)
                self.assertIn("## Interface: 16001\n", text)
                self.assertIn("## OptionalDeps: Polestar\n", text)
                self.assertEqual([x for x in text.splitlines() if x and not x.startswith("##")],
                                 [marker, *shared])

    def test_reject_substitution_before_extraction(self):
        path = preview.build()
        data = path.read_bytes()
        self.assertEqual(len(data), 48409)
        other = self.root / "source.zip"
        other.write_bytes(data)
        with self.assertRaises(ValueError):
            preview.verify(other)
        for replacement in (data[:-1], data + b"x", data.replace(b"16001", b"16002"),
                            addon.package(), addon.package(field=True)):
            with self.subTest(length=len(replacement)):
                path.write_bytes(replacement)
                with self.assertRaises(ValueError):
                    preview.verify(path)
                with self.assertRaises(ValueError):
                    preview.build()
                self.assertEqual(path.read_bytes(), replacement)
        link = self.root / preview.ASSET
        link.symlink_to(other)
        with self.assertRaises(ValueError):
            preview.verify(link)

    def test_reject_changed_recipe_notes_or_source(self):
        for label in ("NOTES", "REVIEW"):
            with patch.object(preview, label, Path(__file__)):
                with self.assertRaisesRegex(ValueError, "review manifest"):
                    preview.build()
        with patch.object(addon, "package", return_value=addon.package()):
            with self.assertRaisesRegex(ValueError, "37B diagnostic input"):
                preview.build()
        self.assertFalse(addon.DIST.exists())

    def test_disposable_install_restart_and_rollback(self):
        addons = self.root / "Interface" / "AddOns"
        addons.mkdir(parents=True)
        old = addons / addon.LEGACY
        old.mkdir()
        (old / "placeholder").write_bytes(b"old folder")
        saves = self.root / "WTF" / "Fixture" / "SavedVariables"
        saves.mkdir(parents=True)
        for name in (addon.LEGACY, addon.NAME, "Polestar"):
            (saves / f"{name}.lua").write_bytes(b"fixture only, never execute")
        before = {p.name: p.read_bytes() for p in saves.iterdir()}
        with self.assertRaises(FileExistsError):
            addon.check_install(addons)
        old.rename(self.root / "backup")
        self.assertIsNone(addon.check_install(addons))
        with ZipFile(BytesIO(preview.verify(preview.build()))) as archive:
            archive.extractall(addons)
        target = addon.check_install(addons)
        self.assertEqual(target, addons / "PolestarCompanion")
        subprocess.run(["luac5.1", "-p", *sorted(target.glob("*.lua"))], check=True)
        for _ in range(2):
            subprocess.run(["lua5.1", "tests/field.lua", target, "preview"], cwd=addon.ROOT, check=True)
        target.rename(self.root / "disabled")
        self.assertIsNone(addon.check_install(addons))
        (self.root / "backup").rename(old)
        self.assertEqual(list(addons.iterdir()), [old])
        self.assertEqual((old / "placeholder").read_bytes(), b"old folder")
        self.assertEqual({p.name: p.read_bytes() for p in saves.iterdir()}, before)

"""Offline checks for the one production directory, ZIP and fresh installation."""
from io import BytesIO
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from zipfile import ZipFile

from tools import addon


class Scaffold(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.source = shutil.copytree(addon.SOURCE, self.root / addon.NAME)
        self.addons = self.root / "Interface" / "AddOns"
        self.addons.mkdir(parents=True)

    def test_archive_reproducibility_and_exact_scope(self):
        archive = addon.package()
        for path in self.source.iterdir():
            os.utime(path, (1000000000, 1000000000))
            path.chmod(0o644)
        self.assertEqual(addon.package(self.source), archive)
        with ZipFile(BytesIO(archive)) as z:
            self.assertIsNone(z.testzip())
            reviewed = ["Actions.lua", "Adapters.lua", "Character.lua", "Choices.lua", "City.lua", "Dashboard.lua", "Diagnostics.lua", "Dungeons.lua", "Future.lua", "Guide.lua", "Ledger.lua",
                        "Materials.lua", "Objectives.lua", "Observations.lua", "Planner.lua", "PolestarCompletionist.toc",
                        "PolestarCompletionist_Camelot.toc", "QuestData.lua", "Readiness.lua", "Recovery.lua", "Scheduler.lua", "Settings.lua",
                        "Spike.lua", "Status.lua", "Travel.lua"]
            self.assertEqual(z.namelist(), [f"PolestarCompletionist/{f}" for f in reviewed])
            for name in z.namelist():
                self.assertEqual(z.read(name), (self.root / name).read_bytes())
            self.assertIn(b"## OptionalDeps: Polestar\n", z.read(f"{addon.NAME}/{addon.TOCS[0]}"))
            for toc in addon.TOCS:
                self.assertIn(b"## Version: 0.22.0-dev\n", z.read(f"{addon.NAME}/{toc}"))
                self.assertIn(b"## SavedVariablesPerCharacter: PolestarCompletionistCharDB\n",
                              z.read(f"{addon.NAME}/{toc}"))

    def test_unreviewed_files_fail_closed(self):
        for name in (".env", "private.key", "QuestDB.lua", "Reverse.lua", "Status.lua.bak"):
            extra = self.source / name
            extra.write_text("test data")
            with self.assertRaisesRegex(ValueError, "reviewed list"):
                addon.package(self.source)
            extra.unlink()
        (self.source / "Adapters.lua").unlink()
        with self.assertRaisesRegex(ValueError, "reviewed list"):
            addon.package(self.source)

    def test_manifests_reject_drift_and_unsafe_inputs(self):
        base, variant = (self.source / name for name in addon.TOCS)
        source = base.read_text()
        variant.write_text(source + "\n")
        with self.assertRaisesRegex(ValueError, "disagree"):
            addon.package(self.source)
        for before, after in (("16001", "11303"), ("OptionalDeps", "Dependencies"),
                              ("SavedVariablesPerCharacter", "SavedVariables"),
                              ("PolestarCompletionistCharDB", "PolestarDB"),
                              ("Status.lua", "../Status.lua"), ("Adapters.lua", "Status.lua"),
                              ("## Notes:", "## Interface: 1\n## Notes:")):
            with self.subTest(after=after):
                for toc in (base, variant):
                    toc.write_text(source.replace(before, after), newline="\n")
                with self.assertRaises(ValueError):
                    addon.package(self.source)

    def test_fresh_deployment_matches_archive_and_preserves_previous_files(self):
        neighbor = self.addons / "Polestar"
        neighbor.mkdir()
        (neighbor / "untouched").write_text("original")
        target = addon.deploy(self.addons)
        with ZipFile(BytesIO(addon.package())) as z:
            self.assertEqual({f.name for f in target.iterdir()}, set(addon.FILES))
            for path in target.iterdir():
                self.assertEqual(path.read_bytes(), z.read(f"{addon.NAME}/{path.name}"))
        (target / "Status.lua").write_text("local edits")
        with self.assertRaises(FileExistsError):
            addon.deploy(self.addons)
        self.assertEqual((target / "Status.lua").read_text(), "local edits")
        self.assertEqual((neighbor / "untouched").read_text(), "original")
        with self.assertRaises(ValueError):
            addon.deploy(self.root)

    def test_deploy_rejects_case_collision(self):
        (self.addons / addon.NAME.lower()).mkdir()
        with self.assertRaises(FileExistsError):
            addon.deploy(self.addons)

    def test_linked_source_or_deployment(self):
        module = self.source / "Status.lua"
        module.unlink()
        try:
            module.symlink_to(addon.SOURCE / "Status.lua")
        except OSError as exc:
            self.skipTest(f"no symlink support: {exc}")
        with self.assertRaisesRegex(ValueError, "link"):
            addon.package(self.source)
        (self.addons / addon.NAME).symlink_to(self.root / "absent", target_is_directory=True)
        with self.assertRaises(FileExistsError):
            addon.deploy(self.addons)
        link = self.root / "AddOns"
        link.symlink_to(self.addons, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, "link"):
            addon.deploy(link)

    def test_sensitive_paths_are_ignored(self):
        subprocess.run(["git", "init", "-q"], cwd=self.root, check=True)
        shutil.copyfile(addon.ROOT / ".gitignore", self.root / ".gitignore")
        hidden = [".env", ".env.local", "addon/dev.key", "test.pem", "WTF/Account/data.lua",
                  "SavedVariables/test.lua", "PolestarCompletionistProbe.lua", "secrets.json",
                  "private/notes", "dist/package.zip"]
        result = subprocess.run(["git", "-c", "core.excludesfile=" + os.devnull, "check-ignore",
                                 "--stdin"], input="\n".join(hidden + ["addon/Status.lua"]) + "\n",
                                cwd=self.root, text=True, capture_output=True, check=True)
        self.assertEqual(result.stdout.splitlines(), hidden)

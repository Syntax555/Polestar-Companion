"""Offline checks for the one production directory, ZIP and fresh installation."""
from io import BytesIO
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch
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

    def test_diagnostic_archive_has_no_gameplay_or_save_declaration(self):
        blob = addon.package(self.source, field=True)
        self.assertEqual(blob, addon.package(field=True))
        self.assertNotEqual(blob, addon.package(self.source))
        modules = ["Adapters.lua", "QuestData.lua", "Choices.lua", "Diagnostics.lua"]
        markers = ["Field_standard.lua", "Field_Camelot.lua"]
        with ZipFile(BytesIO(blob)) as archive:
            self.assertCountEqual(archive.namelist(), [f"{addon.NAME}/{n}" for n in
                                  [*addon.TOCS, *markers, *modules]])
            for toc, marker in zip(addon.TOCS, markers, strict=True):
                manifest = archive.read(f"{addon.NAME}/{toc}").decode()
                self.assertNotIn("SavedVariables", manifest)
                self.assertIn("## Interface: 16001", manifest)
                self.assertEqual([x for x in manifest.splitlines() if x and not x.startswith("##")],
                                 [marker, *modules])
        with patch.object(addon, "DIST", self.root / "dist"):
            full = addon.build()
            old = full.read_bytes()
            special = addon.build(field=True)
            self.assertEqual(special.name, "PolestarCompanion-Field.zip")
            self.assertEqual(special.read_bytes(), blob)
            self.assertEqual(full.read_bytes(), old)

    def test_archive_reproducibility_and_exact_scope(self):
        archive = addon.package()
        with patch.object(addon, "DIST", self.root / "dist"):
            artifact = addon.build()
            self.assertEqual(artifact.name, "PolestarCompanion.zip")
            self.assertEqual(artifact.read_bytes(), archive)
        for path in self.source.iterdir():
            os.utime(path, (1000000000, 1000000000))
            path.chmod(0o644)
        self.assertEqual(addon.package(self.source), archive)
        with ZipFile(BytesIO(archive)) as z:
            self.assertIsNone(z.testzip())
            reviewed = ["Actions.lua", "Adapters.lua", "Alpha.lua", "Character.lua", "Choices.lua", "City.lua", "Controls.lua", "Dashboard.lua", "Diagnostics.lua", "Dungeons.lua", "Future.lua", "Guide.lua", "Ledger.lua",
                        "Materials.lua", "Objectives.lua", "Observations.lua", "Planner.lua", "PolestarCompanion.toc",
                        "PolestarCompanion_Camelot.toc", "Policies.lua", "Provider.lua", "QuestData.lua", "Readiness.lua", "Recovery.lua", "Scheduler.lua", "Settings.lua",
                        "Spike.lua", "Status.lua", "Travel.lua"]
            self.assertEqual(z.namelist(), [f"PolestarCompanion/{f}" for f in reviewed])
            for name in z.namelist():
                self.assertEqual(z.read(name), (self.root / name).read_bytes())
            self.assertIn(b"## OptionalDeps: Polestar\n", z.read(f"{addon.NAME}/{addon.TOCS[0]}"))
            for toc in addon.TOCS:
                self.assertIn(b"## Title: Polestar Companion\n", z.read(f"{addon.NAME}/{toc}"))
                for key in ("Notes", "Notes-deDE"):
                    self.assertIn(f"## {key}: Completionist".encode(), z.read(f"{addon.NAME}/{toc}"))
                self.assertIn(b"## Version: 0.22.0-dev\n", z.read(f"{addon.NAME}/{toc}"))
                self.assertIn(b"## SavedVariablesPerCharacter: PolestarCompanionCharDB\n",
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
                              ("Polestar Companion", "Polestar Completionist"),
                              ("SavedVariablesPerCharacter", "SavedVariables"),
                              ("PolestarCompanionCharDB", "PolestarCompletionistCharDB"),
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
        self.assertIsNone(addon.check_install(self.addons))
        target = addon.deploy(self.addons)
        self.assertEqual(addon.check_install(self.addons), target)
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

    def test_legacy_or_misnamed_folder_alone_or_alongside_current_install(self):
        for name in ("PolestarCompletionist", "polestarCOMPLETIONIST", "Polestar Completionist", "Polestar Companion"):
            with self.subTest(name=name), tempfile.TemporaryDirectory() as work:
                addons = Path(work) / "AddOns"
                other = addons / name
                other.mkdir(parents=True)
                marker = other / (name + ".toc")
                marker.write_text("local copy")
                current = addons / addon.NAME
                for installed in (False, True):
                    if installed:
                        shutil.copytree(addon.SOURCE, current)
                    for op in (addon.check_install, addon.deploy):
                        with self.assertRaisesRegex(FileExistsError, "duplicate or misnamed"):
                            op(addons)
                    self.assertEqual(current.exists(), installed)
                    self.assertEqual(marker.read_text(), "local copy")
                other.rename(Path(work) / "backup")
                self.assertEqual(addon.check_install(addons), current)
                with self.assertRaises(FileExistsError):
                    addon.deploy(addons)
                self.assertEqual((current / addon.TOCS[0]).read_bytes(), (addon.SOURCE / addon.TOCS[0]).read_bytes())

    def test_install_check_rejects_nested_missing_and_mixed_manifests(self):
        folder = self.addons / addon.NAME
        shutil.copytree(addon.SOURCE, folder / addon.NAME)
        with self.assertRaisesRegex(FileExistsError, "nested"):
            addon.check_install(self.addons)
        (folder / addon.NAME).rename(self.root / "backup")
        for toc in addon.TOCS:
            with self.assertRaisesRegex(FileExistsError, "both TOCs"):
                addon.check_install(self.addons)
            (folder / toc).touch()
        self.assertEqual(addon.check_install(self.addons), folder)
        (folder / "PolestarCompletionist.toc").touch()
        with self.assertRaisesRegex(FileExistsError, "both TOCs"):
            addon.check_install(self.addons)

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
                  "SavedVariables/test.lua", "PolestarCompletionistProbe.lua", "PolestarCompletionist.lua",
                  "Polestar.lua", "PolestarCompanion.lua", ".polestar-test.tmp", "secrets.json",
                  "private/notes", "dist/package.zip"]
        result = subprocess.run(["git", "-c", "core.excludesfile=" + os.devnull, "check-ignore",
                                 "--stdin"], input="\n".join(hidden + ["addon/Status.lua"]) + "\n",
                                cwd=self.root, text=True, capture_output=True, check=True)
        self.assertEqual(result.stdout.splitlines(), hidden)

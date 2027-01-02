"""One offline build path for development, CI and a fresh local installation."""
import argparse
import hashlib
from io import BytesIO
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
NAME = "PolestarCompanion"
LEGACY = "PolestarCompletionist"
PRODUCT = "Polestar Companion"
SOURCE = ROOT / "addon" / NAME
TOCS = (NAME + ".toc", NAME + "_Camelot.toc")
MODULES = ("Adapters.lua", "QuestData.lua", "Scheduler.lua", "Character.lua", "Observations.lua",
           "Status.lua", "Spike.lua", "Choices.lua", "Ledger.lua", "Actions.lua", "Settings.lua", "Readiness.lua", "Dungeons.lua",
           "Materials.lua", "Future.lua", "Travel.lua", "City.lua", "Policies.lua", "Planner.lua", "Objectives.lua", "Recovery.lua", "Guide.lua", "Dashboard.lua", "Diagnostics.lua", "Provider.lua", "Alpha.lua", "Controls.lua")
FILES = TOCS + MODULES
DIST = ROOT / "dist"
RUNTIME_MANIFEST = ROOT / "docs" / "runtime-manifest.json"


def plain(path):
    if path.is_symlink() or path.is_junction():
        raise ValueError(f"refusing link or junction: {path}")
    return path


def check_readers(files, manifest):
    """Data access is read-only. Re-review changes to either private adapter."""
    if not isinstance(manifest, dict) or type(manifest.get("schema")) is not int or manifest["schema"] != 1:
        raise ValueError("unrecognized runtime manifest")
    gate = manifest.get("licenseGate")
    if not isinstance(gate, dict) or gate.get("upstreamData") != "local-review-only" or (
            gate.get("bundleDelta") is not False or gate.get("publish") is not False):
        raise ValueError("unrecognized runtime license gate")
    readers = {name: hashlib.sha256(files[name]).hexdigest() for name in ("Choices.lua", "QuestData.lua")}
    if manifest.get("readers") != readers:
        raise ValueError("data reader differs from the reviewed runtime manifest")


def sources(folder):
    plain(folder.parent)
    if {entry.name for entry in plain(folder).iterdir()} != set(FILES):
        raise ValueError("addon files differ from the reviewed list")
    files = {}
    for name in sorted(FILES):
        path = plain(folder / name)
        if not path.is_file():
            raise ValueError(f"expected regular file: {path}")
        data = path.read_bytes()
        if not data.strip() or b"\0" in data or b"\r" in data:
            raise ValueError(f"expected nonempty LF text: {path}")
        data.decode("utf-8")
        files[name] = data
    if files[TOCS[0]] != files[TOCS[1]]:
        raise ValueError("TOCs disagree")
    lines = files[TOCS[0]].decode().splitlines()
    headers = [line for line in lines if line.startswith("##")]
    required = ("## Interface: 16001", f"## Title: {PRODUCT}", "## OptionalDeps: Polestar",
                "## SavedVariablesPerCharacter: PolestarCompanionCharDB")
    if any(line not in headers for line in required) or not any(
            h.startswith("## Version: ") and h.partition(":")[2].strip() for h in headers):
        raise ValueError("invalid interface, title, version or optional host")
    keys = [line.partition(":")[0] for line in headers]
    if len(keys) != len(set(keys)) or set(keys) != {
        "## Interface", "## Title", "## Notes", "## Notes-deDE", "## Author", "## Version", "## OptionalDeps",
        "## SavedVariablesPerCharacter"
    }:
        raise ValueError("unexpected or repeated TOC metadata")
    if [line for line in lines if line and not line.startswith("##")] != list(MODULES):
        raise ValueError("unexpected TOC file or load order")
    check_readers(files, json.loads(RUNTIME_MANIFEST.read_bytes()))
    return files


def field_sources(files):
    """Diagnostic-only subset. No event frame, save declaration, worker or host writer."""
    modules = ("Adapters.lua", "QuestData.lua", "Choices.lua", "Diagnostics.lua")
    output = {module: files[module] for module in modules}
    for toc, variant in zip(TOCS, ("standard", "Camelot"), strict=True):
        marker = f"Field_{variant}.lua"
        output[marker] = f'local _, ns = ...\nns.FieldReadOnly = "{variant}"\n'.encode()
        keep = ("## Interface: ", "## Author: ", "## Version: ", "## OptionalDeps: ")
        entries = [line for line in files[toc].decode().splitlines() if line.startswith(keep)]
        entries.extend([f"## Title: {PRODUCT} (Diagnostics only)",
                        "## Notes: Private read-only check with /pcdiag. No gameplay or character saves.",
                        "## Notes-deDE: Private Diagnose mit /pcdiag. Kein Spielbetrieb oder Speichern.",
                        "", marker, *modules, ""])
        output[toc] = "\n".join(entries).encode()
    return output


def package(folder=SOURCE, *, field=False):
    files = sources(folder)
    if field:
        files = field_sources(files)
    buffer = BytesIO()
    with ZipFile(buffer, "w") as archive:
        for name, data in files.items():
            # ZipInfo fixes the timestamp at 1980-01-01. Store without host-specific compression.
            entry = ZipInfo(f"{NAME}/{name}")
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, data)
    return buffer.getvalue()


def build(*, field=False):
    data = package(field=field)
    plain(DIST).mkdir(exist_ok=True)
    target = DIST / (NAME + ("-Field.zip" if field else ".zip"))
    with tempfile.TemporaryDirectory(dir=DIST) as stage:
        output = Path(stage) / target.name
        output.write_bytes(data)
        output.replace(target)
    return target


def check_install(addons):
    """Inspect known folder names and TOCs without touching game data."""
    if plain(addons).name.lower() != "addons" or not addons.is_dir():
        raise ValueError("choose an existing AddOns directory")
    names = {NAME.casefold(), PRODUCT.casefold(), LEGACY.casefold(), "polestar completionist"}
    found = sorted(p.name for p in addons.iterdir() if p.name.casefold() in names)
    if not found:
        return None
    if found != [NAME]:
        raise FileExistsError(f"duplicate or misnamed install: {', '.join(found)}. Keep only {NAME}")
    target = addons / NAME
    if target.is_symlink() or target.is_junction() or not target.is_dir():
        raise FileExistsError(f"unexpected file or link: {target}")
    entries = list(target.iterdir())
    if any(p.name.casefold() in names for p in entries):
        raise FileExistsError(f"nested installation in {target}")
    manifests = {p.name for p in entries if p.suffix.lower() == ".toc"}
    if manifests != set(TOCS) or not all(plain(target / toc).is_file() for toc in TOCS):
        raise FileExistsError(f"check existing install and both TOCs in {target}")
    return target


def deploy(addons):
    """Build from reviewed sources only. Never accept a ZIP or overwrite an install."""
    if check_install(addons) is not None:
        raise FileExistsError(f"existing installation: {addons / NAME}")
    target = addons / NAME
    with ZipFile(BytesIO(package())) as archive:
        target.mkdir()
        for name in FILES:
            with (target / name).open("xb") as dest:
                dest.write(archive.read(f"{NAME}/{name}"))
    return target


def check():
    def run(*args):
        subprocess.run(args, cwd=ROOT, check=True)

    run("luacheck", "addon", "tools", "tests")
    run("luac5.1", "-p", *(str(path) for parent in ("addon", "tools", "tests")
                          for path in sorted((ROOT / parent).rglob("*.lua"))))
    run(sys.executable, "-B", "-m", "unittest", "discover", "-s", "tests", "-v")
    run("lua5.1", "tests/client_probe.lua")
    field = build(field=True)
    with tempfile.TemporaryDirectory() as tmp:
        with ZipFile(field) as archive:
            archive.extractall(tmp)
        run("lua5.1", "tests/field.lua", str(Path(tmp) / NAME))
    artifact = build()
    with tempfile.TemporaryDirectory() as tmp:
        with ZipFile(artifact) as archive:
            archive.extractall(tmp)
        run("lua5.1", "tests/identity.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/scaffold.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/diagnostics.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/spike.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/settings.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/localization.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/dashboard.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/guide.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/controls.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/alpha.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/gate37b.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/gate_profile.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/presentation.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/alpha_dungeons.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/choices.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/quest_data.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/scheduler_bursts.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/scheduler.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/character.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/ledger.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/actions.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/readiness.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/dungeons.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/materials.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/future.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/travel.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/planner.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/policies.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/policy_scheduler.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/fairness.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/simulator.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/objectives.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/performance.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/recovery.lua", str(Path(tmp) / NAME))
    return artifact


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("check", help="lint, test, build and smoke-test the packaged addon")
    commands.add_parser("field", help="create the private read-only diagnostic ZIP")
    commands.add_parser("build", help="create the development ZIP in dist")
    commands.add_parser("check-install", help="check for duplicate folders and TOC names").add_argument(
        "addons", type=Path)
    commands.add_parser("deploy", help="install into a new addon folder").add_argument("addons", type=Path)
    args = parser.parse_args()
    try:
        if args.command == "check-install":
            print(check_install(args.addons) or "No known Polestar Companion installation")
        elif args.command == "deploy":
            print(deploy(args.addons))
        else:
            print(check() if args.command == "check" else build(field=args.command == "field"))
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"Failed: {error}")

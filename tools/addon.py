"""One offline build path for development, CI and a fresh local installation."""
import argparse
from io import BytesIO
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
NAME = "PolestarCompletionist"
SOURCE = ROOT / "addon" / NAME
TOCS = (NAME + ".toc", NAME + "_Camelot.toc")
MODULES = ("Adapters.lua", "Status.lua", "Spike.lua", "Choices.lua")
FILES = TOCS + MODULES
DIST = ROOT / "dist"


def plain(path):
    if path.is_symlink() or path.is_junction():
        raise ValueError(f"refusing link or junction: {path}")
    return path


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
    required = ("## Interface: 16001", "## Title: Polestar Completionist", "## OptionalDeps: Polestar")
    if any(line not in headers for line in required) or not any(
            h.startswith("## Version: ") and h.partition(":")[2].strip() for h in headers):
        raise ValueError("invalid interface, title, version or optional host")
    keys = [line.partition(":")[0] for line in headers]
    if len(keys) != len(set(keys)) or set(keys) != {
        "## Interface", "## Title", "## Notes", "## Notes-deDE", "## Author", "## Version", "## OptionalDeps"
    }:
        raise ValueError("unexpected or repeated TOC metadata")
    if [line for line in lines if line and not line.startswith("##")] != list(MODULES):
        raise ValueError("unexpected TOC file or load order")
    return files


def package(folder=SOURCE):
    buffer = BytesIO()
    with ZipFile(buffer, "w") as archive:
        for name, data in sources(folder).items():
            # ZipInfo fixes the timestamp at 1980-01-01. Store without host-specific compression.
            entry = ZipInfo(f"{NAME}/{name}")
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, data)
    return buffer.getvalue()


def build():
    data = package()
    plain(DIST).mkdir(exist_ok=True)
    target = DIST / (NAME + ".zip")
    with tempfile.TemporaryDirectory(dir=DIST) as stage:
        output = Path(stage) / target.name
        output.write_bytes(data)
        output.replace(target)
    return target


def deploy(addons):
    """Build from reviewed sources only. Never accept a ZIP or overwrite an install."""
    if plain(addons).name.lower() != "addons" or not addons.is_dir():
        raise ValueError("choose an existing AddOns directory")
    target = addons / NAME
    if any(path.name.casefold() == NAME.casefold() for path in addons.iterdir()):
        raise FileExistsError(f"existing installation or link: {target}")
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
    artifact = build()
    with tempfile.TemporaryDirectory() as tmp:
        with ZipFile(artifact) as archive:
            archive.extractall(tmp)
        run("lua5.1", "tests/scaffold.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/spike.lua", str(Path(tmp) / NAME))
        run("lua5.1", "tests/choices.lua", str(Path(tmp) / NAME))
    return artifact


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("check", help="lint, test, build and smoke-test the packaged addon")
    commands.add_parser("build", help="create the development ZIP in dist")
    commands.add_parser("deploy", help="install into a new addon folder").add_argument("addons", type=Path)
    args = parser.parse_args()
    try:
        if args.command == "deploy":
            print(deploy(args.addons))
        else:
            print(check() if args.command == "check" else build())
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"Failed: {error}")

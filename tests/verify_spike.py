"""Exercise the packaged worker, saves and optional Phase 35 upgrade on both pinned engines."""
import argparse
import hashlib
from io import BytesIO
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from tools import addon
from verify_upstreams import NEXT, RELEASE

PHASE35 = "542e531cb39ad19f6e948ecfe5469a272606a54ba780faa4b7feacc76a4ae1f8"
INPUTS = (
    "tests/lua/wow_stub.lua", "tests/lua/stub_world.lua",
    "addon/Polestar/Core", "addon/Polestar/Nav", "addon/Polestar/Lookup", "addon/Polestar/Quests/QuestDB.lua",
    "addon/Polestar/Theme/House.lua", "addon/Polestar/Theme/Theme.lua", "addon/Polestar/Theme/Widgets.lua",
    "addon/Polestar/UI/UI.lua", "addon/Polestar/UI/Picker.lua",
    "addon/Polestar_FreeMode/Order.lua", "addon/Polestar_FreeMode/Free.lua",
)


def round_trip(work, label, candidate, previous, toc):
    def session(folder, scenario, action, second=None):
        suffix = toc.removeprefix(addon.NAME)
        args = ["lua5.1", ROOT / "tests/replay_spike.lua", folder, f"{label}/{scenario}", folder.name + suffix, action]
        if second:
            args.extend([second, second.name + suffix])
        elif action == "alpha":
            args.append(ROOT / "tests")
        subprocess.run(args, cwd=work, check=True)

    saves = work / "SavedVariables"
    saves.mkdir()
    with ZipFile(candidate) as companion:
        companion.extractall(work)
    current = work / addon.NAME
    if previous is None:
        session(current, "reload", "save")
        session(current, "reload", "reload")
        # Do not mix the simulated authority or reader doubles with the
        # save/upgrade exercises, or carry session consent into another run.
        session(current, "worker", "alpha")
        return

    # Each upgrade process loads a single writer. The pre-upgrade host snapshot
    # stays separate from the character file passed to the actual CLI.
    with ZipFile(BytesIO(previous)) as companion:
        companion.extractall(work / "previous")
    old = work / "previous" / addon.LEGACY
    session(old, "upgrade35", "save")
    # Both pinned stub_world.lua files supply this synthetic character GUID.
    cli = [sys.executable, "-B", ROOT / "tools/migrate.py", saves, "--owner", "Player-1-0000ABCD"]
    subprocess.run(cli, check=True)
    if (saves / (addon.NAME + ".lua")).exists():
        raise RuntimeError("dry run wrote a character file")
    subprocess.run([*cli, "--apply"], check=True)
    subprocess.run([*cli, "--apply"], check=True)
    session(current, "upgrade35", "reload")
    session(old, "rollback35", "reload")
    # No saved variables are supplied to the duplicate-install controls.
    session(old, "old-first", "duplicate", current)
    session(current, "new-first", "duplicate", old)


def replay(repo, pin, label, candidate, previous):
    # Ignore edits in the upstream working tree. Never modify or package these sources.
    source = subprocess.check_output(["git", "-C", repo, "archive", "--format=tar", pin, *INPUTS])
    for baseline in ([None, previous] if previous is not None else [None]):
        for toc in addon.TOCS:
            with tempfile.TemporaryDirectory() as work:
                with tarfile.open(fileobj=BytesIO(source)) as files:
                    files.extractall(work, filter="data")
                round_trip(Path(work), label, candidate, baseline, toc)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path, help="path to the Polestar repository")
    parser.add_argument("--phase35", type=Path, help="also load a save produced by the Phase 35 development ZIP")
    args = parser.parse_args()
    previous = None
    if args.phase35:
        # Execute only the exact archive recorded in docs/phases/35.md.
        previous = args.phase35.read_bytes()
        if hashlib.sha256(previous).hexdigest() != PHASE35:
            parser.error("Phase 35 ZIP hash mismatch")
    candidate = addon.build()
    for revision, name in ((RELEASE, "release"), (NEXT, "next")):
        replay(args.repo, revision, name, candidate, previous)

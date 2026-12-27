"""Optional replay of the built companion with Polestar's engine and its own client stubs."""
from io import BytesIO
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
from zipfile import ZipFile

from verify_upstreams import NEXT, RELEASE

ROOT = Path(__file__).resolve().parents[1]
NAME = "PolestarCompletionist"
INPUTS = (
    "tests/lua/wow_stub.lua", "tests/lua/stub_world.lua",
    "addon/Polestar/Core", "addon/Polestar/Nav", "addon/Polestar/Lookup",
    "addon/Polestar_FreeMode/Order.lua", "addon/Polestar_FreeMode/Free.lua",
)


def replay(repo, pin, label):
    # Ignore edits in the upstream working tree. Never modify or package these sources.
    source = subprocess.check_output(["git", "-C", repo, "archive", "--format=tar", pin, *INPUTS])
    with tempfile.TemporaryDirectory() as work:
        with tarfile.open(fileobj=BytesIO(source)) as files:
            files.extractall(work, filter="data")
        with ZipFile(ROOT / "dist" / (NAME + ".zip")) as companion:
            companion.extractall(work)
        subprocess.run(["lua5.1", ROOT / "tests/replay_spike.lua", Path(work) / NAME, label],
                       cwd=work, check=True)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python3 -B tests/verify_spike.py PATH_TO_POLESTAR_REPOSITORY")
    subprocess.run([sys.executable, "-B", ROOT / "tools/addon.py", "build"], check=True)
    for revision, name in ((RELEASE, "release"), (NEXT, "next")):
        replay(Path(sys.argv[1]), revision, name)

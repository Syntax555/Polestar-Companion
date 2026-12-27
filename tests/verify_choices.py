"""Replay the packaged slash command against the pinned local reader and language helpers."""
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, catalogs
from tools.catalogs import ARCHIVE, require


def expectations(archive, path):
    chunks = [archive.read(f"Polestar_Codex/Quests{i}.lua").decode() for i in (1, 2)]
    quests = {q: catalogs.codex_quest(*row) for q, row in catalogs.codex(chunks, "quest").items()}
    with path.open("w", encoding="ascii") as output:
        for q, row in quests.items():
            blockers = sorted(row.get("closedBy", ()))
            mutual, incoming = [], []
            for other in blockers:
                target = mutual if q in quests[other].get("closedBy", ()) else incoming
                target.append(str(other))
            held = row.get("parent") or row.get("activePre", [""])[0]
            print(q, 1 + len(blockers), ", ".join(mutual), ", ".join(incoming), held, sep="\t", file=output)


def verify(path):
    release = path.read_bytes()
    require(sha256(release).hexdigest() == ARCHIVE, "expected the pinned Polestar 0.5.1 ZIP")
    with tempfile.TemporaryDirectory() as tmp:
        with ZipFile(BytesIO(release)) as archive:
            expectations(archive, Path(tmp) / "expected.tsv")
            for name in ("Polestar/Core/LuaChunks.lua", "Polestar/Core/Names.lua",
                         "Polestar/Lookup/Codex.lua", "Polestar_Codex/Meta.lua",
                         "Polestar_Codex/Quests1.lua", "Polestar_Codex/Quests2.lua"):
                archive.extract(name, tmp)
        with ZipFile(BytesIO(addon.package())) as archive:
            archive.extractall(tmp)
        subprocess.run(["lua5.1", "tests/choices.lua", str(Path(tmp) / addon.NAME), tmp],
                       cwd=addon.ROOT, check=True)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python3 -B tests/verify_choices.py /path/to/Polestar-0.5.1.zip")
    verify(Path(sys.argv[1]))

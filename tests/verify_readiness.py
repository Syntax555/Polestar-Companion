"""Verify the Elwynn mine fixtures and replay every pinned area without player evidence."""
from collections import Counter
from io import BytesIO
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, clusters
from tools.catalogs import require


# Minimum level, singleton prerequisite, pickup NPC and ordered objective targets.
MINES = {
    "mine/57": {
        47: (4, None, 241, [("item", 773)]),
        60: (3, None, 253, [("item", 772)]),
        62: (4, None, 240, [("event", None)]),
        87: (5, 84, 247, [("item", 981)]),
        91775: (1, 91772, 240, [("item", 248002), ("item", 248001)]),
    },
    "mine/54": {
        76: (4, 62, 240, [("event", None)]),
        91723: (6, None, 248242, [("kill", 476)]),
        91732: (6, None, 248266, [("item", 247816)]),
    },
}


def verify_mines(index, directory):
    with (directory / "master.jsonl").open(encoding="utf-8") as source:
        ids = set().union(*MINES.values())
        records = {r["id"]: r["sources"] for r in map(json.loads, source) if r["id"] in ids}
    for area, quests in MINES.items():
        expected = set()
        for quest, (level, pre, npc, targets) in quests.items():
            require(records[quest].keys() == {"codex", "forge", "questdb"}, f"missing catalog for {quest}")
            for name, row in records[quest].items():
                require(row["minLevel"] == level and row["start"] == [["npc", npc]]
                        and not row.get("all") and row.get("any", []) == ([pre] if pre else []),
                        f"changed {name} gate for {quest}")
                actual = [(o.get("n", i), o["kind"], o.get("id")) for i, o in enumerate(row["objectives"], 1)]
                require(actual == [(i, *target) for i, target in enumerate(targets, 1)],
                        f"changed {name} objectives for {quest}")
            expected.update((quest, slot) for slot in range(1, len(targets) + 1))
        require({(w.quest, w.slot) for w in index.by_area[area]} == expected, f"changed {area} membership")
    extras = clusters.inspect(index, "mine/54")["possibleDrops"]
    require({(x["work"]["quest"], x["work"]["slot"]) for x in extras}
            == {(47, 1), (60, 1), (91777, 1), (91777, 2)}, "changed optional drops")


def verify(root, directory):
    index = clusters.load(root, directory)
    verify_mines(index, directory)
    with tempfile.TemporaryDirectory() as work:
        folder = Path(work)
        with ZipFile(BytesIO(addon.package())) as package:
            package.extractall(folder)
        # A Work set already coalesces identical assertions. Retain the number
        # of different readings for each slot, without adding incidental drops.
        data = folder / "areas.tsv"
        with data.open("w", encoding="ascii") as output:
            for area, works in sorted(index.by_area.items()):
                group = Counter((w.quest, w.slot) for w in works if w.slot is not None)
                if not group:
                    print(area, 0, 0, 0, sep="\t", file=output)
                for (quest, slot), count in sorted(group.items()):
                    print(area, quest, slot, count, sep="\t", file=output)
        subprocess.run(["lua5.1", "tests/readiness_replay.lua", folder / addon.NAME, data],
                       cwd=addon.ROOT, check=True)


if __name__ == "__main__":
    verify(*map(Path, sys.argv[1:]))

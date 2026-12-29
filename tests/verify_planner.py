"""Verify Phase 21 route fixtures against the pinned quest, spawn and map evidence."""
import json
from pathlib import Path
import subprocess
import sys
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, clusters, inventory, spatial
from tools.catalogs import ARCHIVE, require
from tools.model import Actor


def verify(root, directory):
    master, archive = directory / "master.jsonl", root / "Polestar-0.5.1.zip"
    report = json.loads(inventory.REPORT.read_bytes())
    require(inventory.digest(master) == report["sha256"]["master.jsonl"], "ledger digest changed")
    require(inventory.digest(archive) == ARCHIVE, "archive digest changed")
    expected = {298, 301, 302, 2040, 2041, 3448, 3449, 3461}
    controls = {16, 363, 364, 533, 535, 1282, 1284, 1302}
    with master.open(encoding="utf-8") as stream:
        rows = {r["id"]: r["sources"] for r in map(json.loads, stream) if r["id"] in expected or r["id"] in controls}
    require(rows[16]["codex"]["repeatable"] and rows[535]["codex"]["parent"] == 533, "repeat and hold")
    for name in ("codex", "questdb"):
        require(rows[363][name]["races"] == 16 and rows[364][name]["races"] == 8589934770 and
                rows[363][name]["closedBy"] == [364], "race-specific closure")
        require(rows[1282][name]["closedBy"] == [1302] and rows[1302][name]["closedBy"] == [1282]
                and rows[1284][name]["any"] == [1282, 1302], "exclusive group")
    with ZipFile(archive) as z:
        actors, _, _ = spatial.read(z)
        regions = clusters.regions(z, root / "polestar")
    world = {1432: 0, 1453: 0, 1455: 0, 1447: 1}
    facts = subprocess.run(["lua5.1", "tests/planner.lua", addon.SOURCE, "--facts"],
                           cwd=addon.ROOT, check=True, text=True, capture_output=True)
    for line in facts.stdout.splitlines():
        q, level, before, blocker, start, end, start_map, end_map = map(int, line.split("\t"))
        require(q in expected, f"duplicate or unexpected fixture {q}")
        expected.remove(q)
        require(rows[q].keys() == {"codex", "forge", "questdb"}, f"missing catalog for {q}")
        for name, row in rows[q].items():
            require(row["side"] == "A" and row["races"] == 4294967373 and not row.get("classes")
                    and row["minLevel"] == level, f"{name} character gates for {q}")
            require(row.get("any", []) == ([before] if before else [])
                    and not any(row.get(k) for k in ("all", "activePre", "parent")), f"{name} prerequisites for {q}")
            require(row["start"] == [["npc", start]] and row["end"] == [["npc", end]], f"{name} endpoints for {q}")
            # Forge records the optional breadcrumb on its destination. The
            # two addon catalogs put the one-way closure on the at-risk quest.
            if name == "forge":
                require(row.get("breadcrumb_all", []) == ([2041] if q == 2040 else []), f"breadcrumb for {q}")
            else:
                require(row.get("closedBy", []) == ([blocker] if blocker else []), f"{name} closure for {q}")
        # A quest's reporting map need not be the map of either endpoint.
        for npc, zone in ((start, start_map), (end, end_map)):
            points = actors[Actor("npc", npc)].points
            places = {(p.location.map.id, regions[p.location.frame, p.location.map.id]) for p in points}
            require(places == {(zone, world[zone])}, f"quest {q} NPC {npc} zone and region")
    require(not expected, "missing planner fixtures")
    print("PASS: eight Alliance quests, three catalogs, two return chains, 2041 closure, four zones and two regions")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 -B tests/verify_planner.py UPSTREAM_ROOT PHASE05")
    verify(Path(sys.argv[1]), Path(sys.argv[2]))

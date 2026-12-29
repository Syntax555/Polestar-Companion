"""Replay the Phase 20 Lua facts against the local Polestar release and quest inventory."""
import json
from pathlib import Path
import subprocess
import sys
from zipfile import ZipFile

from verify_upstreams import source
from tools import addon, inventory, spatial
from tools.catalogs import ARCHIVE, RELEASE, require
from tools.model import Actor


def check_journey(parts, data):
    kind, start, end, seconds, origin, destination, spell, reagent, count, race, bind = parts
    require(end == "1453", f"{kind} city")
    if kind == "flight":
        # The directed edge has a path length. The mock fare and ETA are independent.
        for node, area in ((origin, start), (destination, end)):
            row, = [line for line in data if line.startswith("{" + node + ",0,") and ',"' in line]
            require(row.split(",")[4] == area, f"node {node}")
        require(any(line.startswith(f"{origin},{destination},") for line in data), "flight direction")
    elif kind in ("boat", "tram", "portal"):
        key = {"boat": "boat-stormwind-auberdine", "tram": "tram-stormwind-ironforge",
               "portal": "portal-skyborne-stormwind"}[kind]
        line, = [line for line in data if f'id="{key}"' in line and line.startswith("{a=")]
        a, b = line.split("b={")
        maps = (a.split(",")[4], b.split(",")[4])
        require("faction=1," in line, f"{kind} faction")
        if kind == "portal":
            require(maps == (start, end) and f'race="{race}",seconds={seconds}}}' in line, "portal gates")
        else:
            require(maps == (end, start) and f"ba={seconds}," in line, f"{kind} direction and ride")
    elif kind == "teleport":
        line, = [line for line in data if f"spell={spell},to=" in line]
        require(f"cast={seconds}," in line and f"reagents={{{reagent},{count}}}" in line and
                line.split("to={")[1].split(",")[4] == end, "teleport reagent and destination")
    elif kind == "hearth":
        require(any(f'map={end},names={{"{bind}"}},npc=6740,' in line for line in data), "inn")


def verify(root, directory):
    archive, master = root / "Polestar-0.5.1.zip", directory / "master.jsonl"
    require(inventory.digest(archive) == ARCHIVE, "archive digest changed")
    manifest = json.loads(inventory.REPORT.read_bytes())
    require(inventory.digest(master) == manifest["sha256"]["master.jsonl"], "ledger digest changed")
    with ZipFile(archive) as z:
        actors, _, _ = spatial.read(z)
        raw = z.read("Polestar/Nav/TravelData.lua")
    require(raw == source(root / "polestar", RELEASE, "addon/Polestar/Nav/TravelData.lua"), "transport drift")
    data = [line.strip() for line in raw.decode().splitlines()]
    with master.open(encoding="utf-8") as stream:
        rows = {r["id"]: r["sources"] for r in map(json.loads, stream)}
    facts = subprocess.run(["lua5.1", "tests/travel.lua", addon.SOURCE, "--facts"],
                           cwd=addon.ROOT, check=True, text=True, capture_output=True)
    links = {"boat", "tram", "portal", "hearth", "teleport", "flight"}
    quests = {373, 389, 391, 392, 387, 388}
    for line in facts.stdout.splitlines():
        parts = line.split("\t")
        if parts[0] != "quest":
            links.remove(parts[0])
            check_journey(parts, data)
            continue
        q, start, end, before, level = map(int, parts[1:])
        quests.remove(q)
        require(rows[q].keys() == {"codex", "forge", "questdb"}, f"catalogs {q}")
        for name, row in rows[q].items():
            first = ["item", 2874] if q == 373 else ["npc", start]
            require(row["start"] == [first] and row["end"] == [["npc", end]] and row["side"] == "A"
                    and row["minLevel"] == level and not row.get("all") and
                    row.get("any", []) == ([before] if before else []), f"{name} endpoints and gates for {q}")
        for npc in (start, end):
            if npc:
                require(any(p.location.map.id == 1453 for p in actors[Actor("npc", npc)].points),
                        f"missing Stormwind NPC {npc}")
    require(not quests and not links, "missing scenarios")
    print("PASS: six Stormwind quests in three catalogs, city actors, directed flight, boat, tram, portal, inn and spell")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 -B tests/verify_travel.py UPSTREAM_ROOT PHASE05")
    verify(Path(sys.argv[1]), Path(sys.argv[2]))

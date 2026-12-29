"""Check the mechanic scenarios against the pinned inventory and release sources."""
import json
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, forge, inventory
from tools.catalogs import require


def verify(root, directory):
    master = directory / "master.jsonl"
    report = json.loads(inventory.REPORT.read_bytes())
    require(inventory.digest(master) == report["sha256"]["master.jsonl"], "ledger digest changed")
    expected = {257: "timed", 155: "escort", 1689: "summon", 123: "starter", 654: "starter",
                5344: "pvp", 484: "reputation", 1468: "seasonal", 1068: "patrol", 81838: "rare"}
    with master.open(encoding="utf-8") as stream:
        rows = {r["id"]: r for r in map(json.loads, stream) if r["id"] in expected}
    repo = root / "polestar"
    guide = forge.read(repo, "guides/forever/horde/04-the-barrens.guide").decode().splitlines()
    schema = forge.decode(forge.read(repo, "forever-db/schema/npc.schema.json"))
    require("4 rare" in schema["properties"]["rank"]["description"], "rare rank meaning changed")
    npcs = forge.read(repo, "forever-db/data/npc.jsonl")
    facts = subprocess.run(["lua5.1", "tests/recovery.lua", addon.SOURCE, "--facts"],
                           cwd=addon.ROOT, check=True, text=True, capture_output=True)
    for line in facts.stdout.splitlines():
        q, kind, a, b = line.split("\t")
        q, a, b = int(q), int(a), int(b)
        require(expected.pop(q, None) == kind, f"duplicate or unexpected fixture {q} {kind}")
        sources = rows[q]["sources"]
        require(sources.keys() == {"codex", "forge", "questdb"}, f"missing catalog for {q}")
        codex, db, publication = sources["codex"], sources["questdb"], sources["forge"]
        mechanics = publication.get("mechanics", [])
        # Verify the reviewed timer fields independently of the primary mechanic.
        # Missing catalog data alone cannot clear an in-game deadline.
        timer = {257: 900, 654: 7200}.get(q)
        require(db.get("timeLimit") == timer and ("timed" in mechanics) == bool(timer)
                and not codex.get("timedObjective"), f"timer fields for {q}")
        if kind in ("timed", "summon", "patrol", "rare"):
            target = b if kind == "timed" else a
            slot = b if kind == "patrol" else 1
            require(slot == (2 if kind == "patrol" else 1), f"objective slot for {q}")
            for name, row in sources.items():
                obj = row["objectives"][slot - 1]
                require(obj["kind"] == "kill" and obj["id"] == target and obj.get("n", slot) == slot
                        and obj["count"] == (6 if kind == "timed" else 1), f"{name} kill for {q}")
        if kind == "timed":
            require(a == timer and all(r["start"] == [["npc", 1187]] for r in sources.values()), "timed start")
        elif kind == "starter":
            require(b == (timer or 0) and all(r["start"] == [["item", a]] for r in sources.values()),
                    f"item starter or timer for {q}")
        elif kind in ("escort", "pvp"):
            require(b == 0 and all(r["start"] == [["npc", a]] for r in sources.values()), f"giver for {q}")
            if kind == "escort":
                require(rows[q]["evidence"]["escort"] == [True] and "escort" in mechanics, "escort evidence")
            else:
                require(codex["kind"] == "pvp", "PvP classification")
        elif kind == "summon":
            require(codex["objectives"][0]["summon"] == [b] and b in db["handsOver"]
                    and "summon-by-item" in mechanics, "summoning item")
        elif kind == "patrol":
            require("XT:9 patrols" in guide[410] and f"kill {a} quest {q}.{b}" in guide[411], "patrol guide")
        elif kind == "rare":
            require(b == 4 and [r.get("rank") for r in map(forge.decode, npcs.splitlines()) if r["id"] == a] == [b]
                    and codex["unseen"] and ["objective", "npc", a] in codex["unresolvedEntities"],
                    "rare classification or missing location evidence")
        elif kind == "reputation":
            require(codex["acceptGate"] == [a, b] == codex["rewardGate"], "reputation gates")
        elif kind == "seasonal":
            require(b == 0 and db["holiday"] == a and codex["kind"] == "event", "seasonal gate")
    require(not expected, "missing recovery fixture")
    print("PASS: ten quests, nine mechanics, two timers, a timed item starter and an unresolved rare target")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 -B tests/verify_recovery.py UPSTREAM_ROOT PHASE05")
    verify(Path(sys.argv[1]), Path(sys.argv[2]))

"""Verify the offline simulator's two starting areas and early XP curve against pinned inputs."""
import json
from pathlib import Path
import re
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, forge, inventory
from tools.catalogs import require


def simulate(option):
    return subprocess.check_output(["lua5.1", "tools/simulate.lua", option], cwd=addon.ROOT, text=True).splitlines()


def verify(root, directory):
    source = forge.read(root / "polestar", "rust/crates/forge-sim/src/xp.rs").decode()
    curve = re.search(r"pub const LEVEL_XP: \[f64; 60\] = \[([^\]]+)\]", source)
    require(curve, "Forge level curve missing")
    costs = [float(n) for n in curve[1].split(",")[:4]]
    require(costs == [0, 400, 900, 1400] and list(map(int, simulate("--xp")[0].split("\t"))) == costs[1:],
            "level 1–3 XP costs changed")

    master = directory / "master.jsonl"
    report = json.loads(inventory.REPORT.read_bytes())
    require(inventory.digest(master) == report["sha256"]["master.jsonl"], "ledger digest changed")
    expected = {7, 15, 18, 33, 783, 5261, 787, 788, 789, 790, 804, 4402, 4641}
    with master.open(encoding="utf-8") as stream:
        rows = {r["id"]: r["sources"] for r in map(json.loads, stream) if r["id"] in expected}
    for line in simulate("--facts"):
        side, zone, q, level, before, blocker, start, end, kind, target, count, xp, copper = line.split("\t")
        q, before, blocker = int(q), int(before), int(blocker)
        require(q in expected, f"duplicate or unexpected fixture {q}")
        expected.remove(q)
        require(rows[q].keys() == {"codex", "forge", "questdb"}, f"missing catalog for {q}")
        require(rows[q]["codex"]["logMap"] == int(zone), f"reporting map for {q}")
        objective = (kind, int(target), int(count))
        for name, row in rows[q].items():
            label = f"{name} quest {q}"
            require(row["side"] == side and row["minLevel"] == int(level), f"{label} eligibility")
            require(row["start"] == [["npc", int(start)]] and row["end"] == [["npc", int(end)]], f"{label} NPCs")
            require(row.get("any", []) == ([before] if before else [])
                    and not row.get("parent") and not row.get("activePre"), f"{label} prerequisite")
            slots = [(o["kind"], o["id"], o["count"]) for o in row.get("objectives", [])]
            require(slots == ([] if objective == ("none", 0, 0) else [objective]), f"{label} objective")
            if name != "questdb":
                require(row["xp"] == int(xp) and row.get("money", 0) == int(copper), f"{label} rewards")
            # Forge treats 787 as mandatory for 788. Both addon catalogs record a loss risk instead.
            required = [787] if name == "forge" and q == 788 else []
            require(row.get("all", []) == required, f"{label} mandatory gates")
            if name == "forge":
                require(row.get("breadcrumb_all", []) == {33: [5261], 788: [4641]}.get(q, []), f"{label} breadcrumbs")
            else:
                require(row.get("closedBy", []) == ([blocker] if blocker else []), f"{label} closure")
    require(not expected, f"missing fixtures {sorted(expected)}")
    print("PASS: 13 quests, two starting areas, three catalogs, 787 gate discrepancy and three Forge XP costs")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 -B tests/verify_simulator.py UPSTREAM_ROOT PHASE05")
    verify(Path(sys.argv[1]), Path(sys.argv[2]))

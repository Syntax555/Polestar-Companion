"""Verify Phase 22 objective slots, alternative sources and reported rates offline."""
import json
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, clusters, forge, item_sources
from tools.catalogs import require
from tools.model import Actor


# Percentages are separate assertions in Codex, QuestDB and Forge order.
# A missing Forge row supplies no rate for the Mining Tools object.
RATES = {
    (773, 476): (9.09, 9.1, 50),
    (772, 476): (22.59, 22.6, 66),
    (773, 327): (15.66, 15.7, 50),
    (772, 327): (24.62, 24.6, 66),
    (981, 327): (58.75, 58.8, 100),
    (247816, 562114): (100, 100, None),
}


def verify_rates(index):
    for (item, source), rates in RATES.items():
        channel, kind = ("object", "object") if source == 562114 else ("drop", "npc")
        methods = [m for m in index.methods[item] if m.channel == channel and m.via == Actor(kind, source)]
        actual = [(m.locator.split("/")[0], m.percent) for m in methods]
        expected = [(name, rate) for name, rate in zip(("codex", "questdb", "forge"), rates) if rate is not None]
        require(sorted(actual) == sorted(expected) and all(not m.requires for m in methods),
                f"source evidence changed for {item} from {source}")


def verify(root, directory):
    # Both loaders verify the release archive and the Phase 05 ledger digests.
    verify_rates(item_sources.load(root, directory))
    geo = clusters.load(root, directory)
    expected = {(91723, 476), (47, 476), (60, 476), (47, 327), (60, 327),
                (87, 327), (76, 0), (91732, 562114), (91772, 563442), (97045, 267678)}
    with (directory / "master.jsonl").open(encoding="utf-8") as stream:
        ids = {q for q, _ in expected}
        records = {r["id"]: r["sources"] for r in map(json.loads, stream) if r["id"] in ids}
    guide = forge.read(root / "polestar", "guides/forever/alliance/human/01-elwynn-forest.guide").decode()
    require(any("complete 76 @" in line and "Walk into the mine" in line for line in guide.splitlines()),
            "missing Jasperlode exploration evidence")
    facts = subprocess.run(["lua5.1", "tests/objectives.lua", addon.SOURCE, "--facts"],
                           cwd=addon.ROOT, check=True, text=True, capture_output=True)
    for line in facts.stdout.splitlines():
        q, slot, kind, target, need, actor, source = line.split("\t")
        q, slot, target, need, source = map(int, (q, slot, target, need, source))
        require(slot == 1 and (q, source) in expected, f"duplicate or unexpected fixture {q}.{slot} at {source}")
        expected.remove((q, source))
        require(records[q].keys() == {"codex", "questdb", "forge"}, f"missing catalog for {q}")
        role = {"explore": "event", "interact": "talk", "kill": "kill", "drop": "drop",
                "object": "loot" if q == 91732 else "object"}[kind]
        objective = "item" if role in ("drop", "loot") else role
        if objective == "item":
            require((target, source) in RATES, f"unverified item source for {q}")
        for name, record in records[q].items():
            obj = record["objectives"][slot - 1]
            count = None if q == 76 and name == "questdb" else need
            require(obj["kind"] == objective and obj.get("n", slot) == slot
                    and obj.get("id", 0) == target and obj.get("count") == count,
                    f"{name} target or quantity changed for {q}.{slot}")
        if q == 76:
            require(actor == "none" and source == target == 0, "invented exploration target")
            continue
        via = Actor(actor, source)
        require(any(w.quest == q and w.slot == slot for w in geo.by_actor[via][role]),
                f"missing typed source for {q}.{slot}")
        require({p.location.map.id for p in geo.actors[via].points} == {1429}, f"Elwynn placement for {via}")
    require(not expected, "missing source alternatives")
    for mine, quests in (("mine/54", {76, 91723, 91732}), ("mine/57", {47, 60, 87})):
        require(quests <= {w.quest for w in geo.by_area[mine] if w.slot == 1} and geo.doors[mine],
                f"changed guide work or entrance for {mine}")
    require(any(len(p.spots) == 9 for w in geo.quests[91732] for p in geo.places[w]
                if p.via == Actor("object", 562114) and "mine/54" in p.areas), "Mining Tools alternatives")
    print("PASS: eight objectives, ten fixture rows, two mines, nine tool spots and five disputed drop rates")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 -B tests/verify_objectives.py UPSTREAM_ROOT PHASE05")
    verify(Path(sys.argv[1]), Path(sys.argv[2]))

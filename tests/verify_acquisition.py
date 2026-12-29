"""Replay all Phase 10 lookups against the local, pinned Phase 05 inputs."""
from collections import Counter
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, item_sources
from tools.catalogs import require
from tools.graph import Snapshot
from tools.model import Actor, Quest


def verify(root, directory):
    index = item_sources.load(root, directory)
    ids = index.records.keys() | index.methods.keys() | index.uses.keys()
    require((len(index.quests), len(index.codex), len(index.records), len(ids)) ==
            (6593, 25371, 26154, 26156), "record loss")
    require(len(index.quest_items) == sum(index.quest_items.values()) == 3697, "quest flags")
    require(len(index.trainers) == 425 and sum(map(len, index.recipes.values())) == 2551, "recipe links")
    require(sum(map(len, index.crafts.values())) == 600, "craft goals")

    channels, uses, origins, totals = Counter(), Counter(), Counter(), Counter()
    disputed = set()
    for item in sorted(ids):
        result = index.listing(item).lookup()
        require(result["bank"] is result["bags"] is result["deficit"] is None, "invented stock")
        require(result["exchange"].state != "candidate" and not result["offers"], "invented market")
        require(len(result["methods"]) == len(index.methods.get(item, ())), "dropped alternative")
        uses.update(u.role for u in result["uses"])
        objective = any(u.role == "objective" for u in result["uses"])
        totals["objective"] += objective
        totals["unresolved"] += objective and result["sources"] == "unknown"
        totals["unknown"] += result["sources"] == "unknown"
        methods = [entry["source"] for entry in result["methods"]]
        totals["alternatives"] += (any(r.channel == "craft" for r in methods)
                                   and any(r.channel in ("vendor", "reward") and not r.skill for r in methods))
        for row in methods:
            channels[row.channel] += 1
            origins[row.locator.split("/")[0].split("#")[0]] += 1
            if row.disputed_standing:
                disputed.add(item)
                require(not row.faction and len(row.joins) >= 2, "lost standing alternatives")
            if row.channel == "reward":
                require(row.via.id in index.quests and row.choice is not None, "unresolved reward")
            if row.chance is not None and row.percent is None:
                totals["zero" if row.chance == 0 else "outlier"] += 1
    require(origins == dict(codex=137727, questdb=6855, forge=38105, Polestar_Guides=396,
                            data=90, **{"master.jsonl": 6466}), origins)
    require(channels == dict(drop=131553, collect=2, vendor=18147, object=16135, reward=9922, world=4480,
                             container=4298, craft=2025, reputation=1109, pvp=959, gather=693,
                             disenchant=132, skinning=93, fishing=89, gift=2), channels)
    require(uses == dict(objective=13413, handsOver=1582, start=1383, reagent=1158, madeFrom=40,
                         use=30, summon=20, bring=3, spent=2, endItem=1), uses)
    require(totals == dict(objective=2841, unresolved=268, unknown=6802, alternatives=115,
                           zero=1556, outlier=8), totals)
    require(disputed == {17348, 17349, 17351, 17352}, "seller conflicts")

    def methods(item, channel):
        return [r for r in index.listing(item).methods if r.channel == channel]

    # Phase 19 consumable scenarios. A collectible objective is evidence of
    # quantity only. Only explicit spend events establish actual destruction.
    trace = subprocess.run(["lua5.1", "tests/materials.lua", addon.SOURCE, "--facts"],
                           cwd=addon.ROOT, check=True, text=True, capture_output=True)
    expected = {(768, 1), (769, 1), (769, 2), (8513, 1), (8511, 1), (1582, 1), (87, 1), (96018, 2), (96018, 3)}
    for line in trace.stdout.splitlines():
        q, slot, item, count = map(int, line.split())
        expected.remove((q, slot))
        if q == 96018:
            require(index.quests[q]["objectives"][slot-1]["reagent"][:2] == [item, count], "spent reagent")
            continue
        locations = {u.locator for u in index.uses[item] if u.quest == Quest(q)
                     and u.role == "objective" and u.count == count}
        require(locations == {f"master.jsonl#{q}/sources/{reader}/objectives/{slot-1}"
                              for reader in ("codex", "questdb", "forge")}, f"material claim {q}/{slot}")
    require(not expected, "missing material claims")
    other = index.quests[537]["objectives"][0]
    require((other["kind"], other["id"], other["count"]) == ("kill", 2318, 4), "NPC/item collision")
    for item, rank in ((2318, 1), (2319, 50)):
        require(any(m.skill == 393 and m.rank == rank for m in methods(item, "skinning")), f"gather {item}")
    for item, npc, copper in ((2319, 14846, 200), (2320, 66, 10)):
        require(any(m.via == Actor("npc", npc) and len(m.price) == 1 and m.price[0].kind == "copper"
                    and m.price[0].amount == copper for m in methods(item, "vendor")), f"vendor {item}")
    for item, spell, rank, inputs in ((4239, 3756, 40, ((2318, 3), (2320, 2))), (2318, 2881, 1, ((2934, 3),))):
        require(any(m.skill == 165 and m.spell == spell and m.rank == rank for m in methods(item, "craft"))
                and {costs for _, costs in index.crafts[spell]} == {inputs}, f"recipe {spell}")
    print("PASS: seven material objectives, two spend slots, Skinning, two vendors and nested Leatherworking")

    require({r.percent for r in methods(981, "drop")} == {58.75, 58.8, 100.0} and
            index.listing(981).lookup()["exchange"].state == "blocked", "quest-only drop")
    require([r.requires for r in methods(16790, "drop")] == [(Quest(6563),)] * 3, "missing source gate")
    require(any(r.after == Quest(7003) and r.via == Actor("npc", 14637)
                for r in methods(2880, "vendor")), "vendor unlock")
    require(index.listing(8586).status == "retired" and index.listing(6291).status == "noSource", "status")
    require(index.listing(217281).uses[0].quest == Quest(81570) and not index.listing(217281).records,
            "unresolved objective")
    require(len([u for u in index.listing(255667).uses if u.quest == Quest(96018)
                 and u.count == 4 and u.consumed]) == 2, "per-use reagent")
    stew = index.inspect(733)
    require(stew["recipes"][2543]["items"] == [728] and
            any(r.via == Quest(38) and r.count == 3 and not r.choice for r in methods(733, "reward")),
            "Westfall Stew alternatives")
    require(index.crafts[21143][0][1] == ((6889, 1), (17194, 1)), "recipe quantities")
    require(index.crafts[7752][0][1] == ((6303, 1),) and
            any(r.spell == 7752 and r.skill == 185 and r.rank == 1 for r in methods(787, "craft")) and
            any(r.via == Actor("npc", 1678) for r in methods(787, "vendor")), "action supply fixtures")
    require(any(r.via == Actor("object", 176589) and r.skill == 182 and r.rank == 300
                for r in methods(13468, "gather")), "action gathering fixture")
    require(any(r.via == Quest(6) and r.choice for r in methods(60, "reward")), "choice")
    player = Snapshot(side="A", skills={185: 0, 182: 0, 333: 0, 393: 0, 356: 0})
    for item, channel in ((787, "craft"), (13468, "gather"), (10940, "disenchant"),
                          (2318, "skinning"), (16968, "fishing")):
        rows = index.listing(item).lookup(player)["methods"]
        require(any(r["source"].channel == channel and "skill" in r["gates"].blocked for r in rows),
                f"missing {channel} gate")
        if item in (787, 13468, 10940):
            require(any(r["source"].channel == "vendor" and r["gates"].state == "candidate" for r in rows),
                    f"lost independent seller for {item}")
    require(any(r.band and r.band.inferred for r in methods(10978, "disenchant")), "inferred bands")
    print(f"PASS: {len(ids)} items, {sum(channels.values())} source assertions, {sum(uses.values())} uses")
    print(f"PASS: {dict(totals)}, disputed standings on {sorted(disputed)}")


if __name__ == "__main__":
    verify(*(Path(arg) for arg in sys.argv[1:]))

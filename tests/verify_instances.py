"""Replay Phase 11 against local Polestar 0.5.1 and the Phase 05 master."""
from collections import Counter
from dataclasses import asdict
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import forge, graph_audit, instances, visits
from tools.catalogs import require
from tools.graph import Snapshot
from tools.model import Actor


def coverage(index):
    summary = index.coverage()
    require(summary["journal"] == {"dungeon": 28, "raid": 7}, "journal totals")
    require((summary["quests"], summary["pageQuests"], len(summary["flaggedOffPage"]),
             len(summary["withoutJournalOrWork"])) == (6593, 820, 51, 34), "off-page coverage")
    totals, roles, links, skills = Counter(), Counter(), Counter(), set()
    for key, counts in summary["instances"].items():
        instance = index.inspect(key)
        json.dumps(instance, default=asdict, allow_nan=False, sort_keys=True)
        require(instance["lockout"] == "unknown" and counts["doors"] > 0, "door or lockout")
        require(instance["journal"].keys() <= instance["conditions"].keys(), "missing conditions")
        roles.update(link["role"] for group in instance["journal"].values() for link in group)
        links.update(q["how"] for boss in instance["bosses"] for q in boss["quests"])
        totals.update({k: n for k, n in counts.items() if k not in ("map", "kind")})
        totals["extraBoss"] += len(instance["additionalBossFlags"])
        totals["forever"] += bool(instance.get("forever"))
        totals["steps"] += sum(len(g["steps"] or []) for g in instance["gates"])
        totals["compiled"] += sum(g["steps"] is not None for g in instance["gates"])
        totals["changed"] += any(instance["authoringEntrance"][f] != index.summaries[key]["entrance"][f]
                                 for f in ("map", "x", "y"))
        for q in instance["pages"]:
            codex = instance["conditions"][q]["codex"]
            totals["classes"] += bool(codex.get("classes"))
            if "skill" in codex:
                skills.add((q, codex["skill"], codex.get("rank")))
    require(totals == dict(pages=894, bossRows=408, encounters=300, wings=9, doors=49, npc=1209, objects=197,
                           inside=148, gates=20, reentry=11, handoffs=78, extraBoss=16, forever=9, steps=80,
                           compiled=18, changed=13, classes=413), f"coverage changed {totals}")
    require(roles == dict(boss=1757, mark=1624, chain=640, page=894, attunementStep=65, attunementGoal=13)
            and links == dict(kill=52, item=1488, starts=217), "journal roles")
    require(len({q for i in index.links.values() for q in i}) == 1216, "linked quests")
    require(skills == {(4083, 186, 230), (5127, 164, 270), (5305, 164, 250), (5306, 164, 250),
                       (5307, 164, 250), (8869, 164, None)}, "skills")
    hyjal, barrow = index.inspect("hyjal-summit"), index.inspect("the-barrow-deeps")
    require(hyjal["map"] is barrow["map"] is None and (hyjal["reportedBosses"], barrow["reportedBosses"])
            == (13, 8) and barrow["gates"][0]["item"] == 277136, "guide-only raids")
    require(Path("docs/instance-coverage.md").read_text() == instances.report(index) + "\n", "report drift")
    print("PASS 35 journal instances, 2 guide leads, 894 page quests, 408 boss rows, 21 access rules")


def audit(index, graph, root):
    dm = index.inspect("deadmines")
    stock = index.inspect("stormwind-stockade")
    runs = forge.decode(forge.read(root / "polestar", "data/dungeon-runs.json"))["runs"]
    for instance, route, name, objectives, omitted in (
            (dm, runs[0], "The Deadmines", [214, 166], {167, 168, 1654, 1806, 2040, 92753}),
            (stock, runs[1], "The Stockade", [387, 377, 391], {378, 386, 388})):
        require(route["dungeon"] == name and route["faction"] == "Alliance", "route scope")
        require(route["run"]["objectives"] == objectives and set(map(int, route["leftOut"])) == omitted,
                "guide subset changed")
        starters = {s["quest"] for s in route["run"].get("itemStarts", [])}
        require({q for q, r in instance["pages"].items() if r["faction"] == "A"} ==
                set(objectives) | starters | omitted, "missing Alliance work")
        require(not instance["visits"]["reentry"], "unexpected forced re-entry")

    def chain(instance, *path):
        for before, after in zip(path, path[1:]):
            require(before in visits.mandatory(index.rows[after]["sources"])
                    and after in instance["followups"][before], f"chain {before}/{after}")

    def via(instance, quest):
        return {w["via"].id for w in instance["pages"][quest]["work"]}

    for last in (166, 214):
        chain(dm, 65, 132, 135, 141, 142, 155, last)
    chain(dm, 92752, 92753, 92819)
    require(index.parents[92752] == {92749, 92751} and index.parents[92745] == {92742, 92744}, "event forks")
    require(via(dm, 166) == via(dm, 373) == {639} and via(dm, 2040) == {642} and
            via(dm, 1654) == via(dm, 95036) == {641} and len(via(dm, 214)) == 10, "Deadmines targets")
    require(runs[0]["run"]["itemStarts"] == [{"quest": 373, "item": 2874}] and
            dm["pages"][373]["startItem"]["id"] == 2874, "letter")
    for q, item, npcs in ((167, 1875, {626}), (168, 1894, {623, 624, 625})):
        sources = {s.actor for s in index.geo.supplies[item]}
        require(not via(dm, q) and sources == {Actor("npc", n) for n in npcs} and
                all(index.geo.actors[a].instance is None and index.geo.actors[a].points for a in sources),
                "mine work incorrectly sent inside")
    result = visits.readiness(dm, graph, Snapshot(side="A", class_bit=1, active={166: True, 214: True}))
    require(result["inLogTogether"] == [166, 214] and result["quests"][373]["preparation"] == "itemUnknown",
            "carried Deadmines work")
    require("classes" in result["quests"][1654]["check"].blocked and
            "side" in result["quests"][95036]["check"].blocked, "class or side")
    require(any(r.quest == 2041 for r in result["quests"][2040]["risks"]) and not index.parents[2040],
            "lost breadcrumb or forced prerequisite")
    chain(stock, 373, 389, 391, 392, 393, 350, 2745, 2746, 434, 394, 395, 396)
    chain(stock, 303, 378)
    dusk = stock["pages"][377]
    require(dusk["start"] == dusk["finish"] and (dusk["start"]["id"], dusk["start"]["map"]) == (270, 1431)
            and via(stock, 377) == {1663} and not index.parents[377] and not index.children[377], "Duskwood")
    require(via(stock, 387) == {1706, 1711, 1715} < via(stock, 388) and via(stock, 391) == {1716}
            and set(stock["trashCandidates"]["kills"]) == via(stock, 387), "Stockade overlap")
    result = visits.readiness(stock, graph, Snapshot(side="A", active=dict.fromkeys(stock["pages"], True)),
                              save=visits.Save(34, 1, 10, 20, True, {2760: True}), difficulty=1, now=11)
    require(result["inLogTogether"] == [377, 378, 386, 387, 388, 391] and
            result["quests"][391]["encounters"] == {2760: True} and
            result["liveReadiness"] == "unknown", "six concurrent quests and recorded kill")
    result = visits.readiness(stock, graph, Snapshot(side="H"))
    require(all("side" in q["check"].blocked for q in result["quests"].values()), "Alliance-only pages")
    print("PASS Deadmines and Stockade, Duskwood, Stormwind, guide subsets, class and loss checks")


def preparation(index, graph):
    data = index.instances
    brd = data["blackrock-depths"]
    proof = next(p for p in brd["visits"]["reentry"] if p["quests"] == (4081, 4082))
    require(proof["outside"] == (4081, "finish", "npc", 9077) and
            proof["from"] == ("kill", "npc", 8891) and proof["to"] == ("kill", "npc", 8894), "return trip")
    require((2200, 2201) in data["uldaman"]["visits"]["indoorHandoffs"], "inside handoff")
    require(not data["gnomeregan"]["visits"]["reentry"], "assumed reset for Gnomeregan")
    miner = visits.readiness(brd, graph, Snapshot(skills={186: 229}))
    require("skill/186" in miner["quests"][4083]["check"].blocked, "profession gate")
    require(data["stratholme"]["pages"][5305]["wings"] == ["live"] and
            data["stratholme"]["pages"][5307]["wings"] == ["undead"], "wing split")
    smith = visits.readiness(data["stratholme"], graph, Snapshot(active={5305: True, 5307: True}), wing="live")
    require(smith["inLogTogether"] == [5305], "work from another wing")
    require(not data["blackrock-spire"]["gates"] and data["blackrock-spire"]["removed"][0]["item"] == 12344,
            "removed seal reinstated")
    require(data["city-of-dalaran"]["doors"]["instance/city-of-dalaran"][1].faction == "A", "faction door")
    require(visits.readiness(data["dire-maul"], graph, Snapshot(), entered={429: False})["entryChecks"]
            == {5527: False}, "quest outside journal needs entry")
    ony = data["onyxias-lair"]
    require(next(g for g in ony["gates"] if g["faction"] == "A")["links"][6501]["preAny"] == [6403, 99435],
            "Onyxia alternatives")
    review = visits.readiness(ony, graph, Snapshot(side="A", completed={6502: True}), carried={16309: 0})
    require(review["gates"]["drakefire-a"]["personalGoal"] == "met" and
            review["gates"]["drakefire-a"]["state"] == "missing" and
            review["gates"]["drakefire-h"]["state"] == "otherFaction", "necklace in bags")
    require(all(g["steps"] is None and g["open"] is False for g in data["molten-core"]["gates"]),
            "source-only attunements")
    print("PASS 11 conditional returns, 78 indoor handoffs, entry, profession, key and attunement fixtures")


if __name__ == "__main__":
    root, directory = map(Path, sys.argv[1:])
    index = instances.load(root, directory)
    coverage(index)
    graph, _ = graph_audit.load(directory)
    audit(index, graph, root)
    preparation(index, graph)

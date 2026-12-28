"""Independent checks for the pinned geographic indexes and reviewed mine report."""
import json
from pathlib import Path
import sys
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import clusters, forge, inventory, model as m, walks
from tools.catalogs import require
from tools.spatial import Spot


def verify(root, directory):
    g = clusters.load(root, directory)
    report = json.loads(inventory.REPORT.read_bytes())
    totals = clusters.summary(g)
    expected = sum(sum(stats["objectives"].get(k, 0) for k in ("kill", "talk", "object", "event", "item"))
                   for stats in report["fieldCoverage"].values())
    require(totals["objectiveAssertions"] == expected == 18348, "objective count")
    require((len(g.quests), len(g.unresolved), len(g.actors)) == (6593, 396, 12167), "inventory")
    require(sum(len(a.points) for a in g.actors.values()) == 24352, "spawn count")
    require(totals["quarantinedSpawns"] == len(g.actors[m.Actor("npc", 8964)].outside) == 1, "outlier")
    require(totals["corrections"] == {"annotation": 18, "at": 230, "path": 71}, "place loss")
    require(g.unmapped == {("live", 947), ("era", 2548)}, "review missing region joins")
    require(not g.walks, "path inferred without mesh evidence")

    def tasks(area):
        return {(w.quest, w.slot) for w in g.by_area[area]}

    def links(kind, number, verb):
        return {w.quest for w in g.by_actor[m.Actor(kind, number)][verb]}

    require(tasks("mine/57") == {(47, 1), (60, 1), (62, 1), (87, 1), (91775, 1), (91775, 2)}, "Fargodeep")
    require(tasks("mine/54") == {(76, 1), (91723, 1), (91732, 1)}, "Jasperlode")
    require(tasks("mine/54") | tasks("mine/57") <= tasks("zone/1429") <= tasks("region/0"), "geography")
    require(tasks("floor/57/ground") == {(87, 1)} and tasks("floor/87/upstairs") == {(5623, None)}, "floors")
    require((62, None) in tasks("hub/87") and (62, 1) not in tasks("hub/87"), "endpoint leakage")
    require((218, 1) in tasks("cave/1426/218") and (85, None) in tasks("farm/63")
            and (5545, 1) in tasks("camp/88"), "guide groups")
    require(62 in links("npc", 240, "pickup") and 54 in links("npc", 240, "turnin"), "Marshal Dughan")
    require(91723 in links("npc", 476, "kill") and {47, 60} <= links("npc", 476, "drop"), "shared mob")
    require({47, 60, 87} <= links("npc", 327, "drop"), "Goldtooth")
    require(91732 in links("object", 562114, "loot") and 37 in links("object", 55, "turnin"), "objects")
    require(any(len(p.spots) == 9 for w in g.quests[91732] for p in g.places[w] if "mine/54" in p.areas),
            "alternative Mining Tools spots")
    require((7481, 1) in tasks("wing/dire-maul/west"), "object wing")
    for slot, wing in enumerate(("cathedral", "cathedral", "armory", "library"), 1):
        key = f"wing/scarlet-monastery/{wing}"
        require((1053, slot) in tasks(key) and g.doors[key], "wrong wing or missing entrance")
    for area in g.by_area:
        if area.startswith("wing/"):
            require(area in g.doors and all(not p.spots for w in g.by_area[area] for p in g.places[w]
                                            if area in p.areas), "outdoor spawn inside wing")

    # Compare compiled coordinates with independent guide authoring inputs.
    raw = forge.read(root / "polestar", "guides/forever/alliance/human/01-elwynn-forest.guide").decode()
    for area, name, x, y in (("mine/57", "Fargodeep", 39.5, 82.4), ("mine/54", "Jasperlode", 61.6, 54.1)):
        require(f'goto {x},{y} "{name} Mine"' in raw, "source guide mouth")
        require(g.doors[area] == (Spot(m.Location.from_percent(1429, "e", x, y)),), "compiled mouth")
    with ZipFile(root / "Polestar-0.5.1.zip") as archive:
        require(len(list(walks._files(archive))) == 47, "router inputs")
    results = walks.verify(root)
    for quest, result in results.items():
        g.attach_walk(quest, result)
    require({(w.quest, w.slot) for w in g.walks} == {(47, 1), (60, 1), (62, 1), (87, 1), (91775, 2),
                                                     (91723, 1)}, "wrong walk association")
    text = clusters.mine_report(g) + "\n"
    require(text == (inventory.REPORT.parent / "cluster-inspection.md").read_text(), "mine report drift")
    print("PASS", json.dumps(clusters.summary(g), sort_keys=True))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: python3 -B tests/verify_clusters.py /path/to/inputs /path/to/phase05")
    verify(Path(sys.argv[1]), Path(sys.argv[2]))

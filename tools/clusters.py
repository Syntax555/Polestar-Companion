"""Inspect attributed Polestar clusters using only local, pinned Phase 05 inputs."""
import argparse
from collections import Counter
from dataclasses import asdict
import json
from pathlib import Path
import re
from zipfile import ZipFile

from . import catalogs, forge, inventory, journal, model as m, spatial
from .catalogs import positive, require
from .geography import Geography, Placement, Work
from .spatial import Spot

GUIDE = "Polestar_Guides_Alliance/Guides.lua"
# Reviewed goal lines, not step-wide matches. For example, 21098 is a vineyard
# collection and 21119 an outdoor optional item, both adjacent to mine work.
GROUPS = {
    "mine/57": (21099, 21100, 21101, 21109, 21110, 21118),
    "mine/54": (21300, 21301, 21302),
    "cave/1426/218": (18086,),
    "hub/87": (20798, 20799, 20800, 20803, 20804, 21127, 21133, 21135, 21137),
    "farm/63": (21057, 21058, 21059, 21060, 21083),
    "camp/88": (21258, 21259, 21260, 21261, 21262),
}
FLOORS = {21118: "floor/57/ground", 21110: "floor/57/lower-tunnels", 20804: "floor/87/upstairs"}
MOUTHS = {"mine/57": 21117, "mine/54": 21293, "cave/1426/218": 18079}


def regions(archive, repo):
    """UI map and frame to world map. Zero is Eastern Kingdoms."""
    result = {}
    for line in forge.read(repo, "forever-db/data/ui_map.jsonl").splitlines():
        row = forge.decode(line)
        result["live", row["ui_map"]] = row["map"]
    raw = archive.read("Polestar_Guides/MapFrames.lua").decode()
    for zone, world in re.findall(r"\[(\d+)\] = \{ c = (\d+),", raw):
        result["era", int(zone)] = int(world)
    return result


def goal(line):
    """Parse only the literal table on one reviewed line, never load the addon."""
    compact = re.sub(r'"(?:[^"\\]|\\.)*"|\s+', lambda token: token[0] if token[0][0] == '"' else "", line)
    return journal.literal(compact.removesuffix(","))


def point(row):
    return Spot(m.Location.from_percent(row["map"], row.get("f") or "l", row["x"], row["y"]), row.get("z"))


def guide_work(index, row):
    verb = row["t"]
    if verb in ("accept", "turnin"):
        work = Work(row["quest"], "pickup" if verb == "accept" else "turnin", None, m.Actor("npc", row["npc"]))
    elif verb == "complete":
        # These two scout quests each have just one event. Never guess a slot
        # for a bare completion line with several objectives.
        events = [w for w in index.quests[row["quest"]] if w.slot is not None]
        require(len(events) == 1 and events[0].role == "event", "ambiguous completion")
        work, = events
    elif verb == "collect":
        work = Work(row["quest"], "item", row["oi"], m.Item(row["item"]))
    else:
        require(verb == "kill", "unsupported guide goal")
        work = Work(row["quest"], "kill", row["oi"], m.Actor("npc", row["npc"]))
    require(work in index.origins, f"guide goal absent from ledger {work}")
    if "fromId" in row:
        actor = m.Actor(row["fromKind"], row["fromId"])
        require(any(s.actor == actor for s in index.supplies[work.target.id]), "item source changed")
    return work


def add_guide(index, lines):
    for area, n in MOUTHS.items():
        row = goal(lines[n-1])
        require(row["t"] == "goto", "expected a door")
        if area.startswith("mine/"):
            require(area == f"mine/{row['area']}", "wrong mine door")
        index.doors[area] = (point(row),)
    for area, numbers in GROUPS.items():
        for n in numbers:
            row = goal(lines[n-1])
            work = guide_work(index, row)
            areas = (area, FLOORS[n]) if n in FLOORS else (area,)
            spot = point(row)
            if area in MOUTHS:
                door, = index.doors[area]
                require(door.location.map == spot.location.map, "wrong door map")
            index.place(work, Placement(f"{GUIDE}:{n}", (spot,), areas))
            # The Mining Tools record explicitly identifies a single object
            # and nine alternative spots. Other packed lists span several camps.
            if n == 21300:
                alternatives = []
                for item in row["spotsPacked"].split(";"):
                    x, y, z, radius = item.split(",")
                    require(radius == "0", "expected a point, not a spread")
                    loc = m.Location.from_percent(row["map"], row["f"], float(x), float(y))
                    alternatives.append(Spot(loc, float(z) if z else None))
                require(spot in alternatives, "missing primary object spot")
                index.place(work, Placement(f"{GUIDE}:{n}/spotsPacked", tuple(alternatives), areas,
                                            m.Actor("object", row["fromId"])))


def load(root, directory):
    manifest = json.loads(inventory.REPORT.read_bytes())
    master = directory / "master.jsonl"
    archive = root / "Polestar-0.5.1.zip"
    repo = root / "polestar"
    require(inventory.digest(master) == manifest["sha256"]["master.jsonl"], "ledger digest changed")
    require(inventory.digest(archive) == catalogs.ARCHIVE, "archive digest changed")
    with ZipFile(archive) as z:
        index = Geography(regions(z, repo), *spatial.read(z))
        with master.open(encoding="utf-8") as stream:
            for line in stream:
                index.add(json.loads(line))
        require(len(index.quests) == manifest["ledgerRows"], "quest loss")
        add_guide(index, z.read(GUIDE).decode().splitlines())
    index.corrections(forge.decode(forge.read(repo, "data/places.json"))["places"])
    return index


def describe(spot):
    p = spot.location
    result = {"uiMap": p.map.id, "frame": p.frame, "x": p.x, "y": p.y, "z": spot.z}
    if spot.faction:
        result["faction"] = spot.faction
    return result


def task(index, work, area=None):
    places = index.places.get(work, ())
    named = {a for p in places for a in p.areas}
    selected = [p for p in places if area is None or area in p.areas]
    result = asdict(work)
    result["sources"] = sorted(index.origins[work])
    result["areas"] = sorted(named)
    result["placements"] = [
        {"source": p.source, "spots": [describe(s) for s in p.spots],
         "via": asdict(p.via) if p.via else None, "requires": p.requires}
        for p in sorted(selected, key=lambda p: p.source)]
    route = index.walks.get(work)
    result["walk"] = route if route and (area is None or area in named) else None
    return result


def summary(index):
    counts = Counter(k.partition("/")[0] for k, works in index.by_area.items() if works)
    relations = Counter()
    for groups in index.by_actor.values():
        relations.update({verb: len(tasks) for verb, tasks in groups.items()})
    return {
        "quests": len(index.quests), "noPrimary": len(index.unresolved), "work": len(index.origins),
        "objectiveAssertions": sum(len(origins) for w, origins in index.origins.items() if w.slot),
        "noPoint": sum(not any(p.spots for p in index.places.get(w, ())) for w in index.origins),
        "areasWithWork": dict(counts), "byRelation": dict(relations),
        "noWorldMap": sorted(index.unmapped),
        "actorsWithoutRecord": len(index.by_actor.keys() - index.actors.keys()),
        "corrections": dict(Counter(e.kind for edits in index.edits.values() for e in edits)),
        "quarantinedSpawns": sum(len(d.outside) for d in index.actors.values()),
        "replayedGoals": len(index.walks),
    }


def inspect(index, area):
    works = index.by_area.get(area, set())
    # Broad membership is candidate coverage, not an instruction to walk to a spawn.
    broad = area.startswith(("zone/", "region/"))
    # A kill can also yield quest items. These are possibilities at the actor,
    # not assertions that this is where the other tasks must be performed.
    extras = []
    if not broad:
        for actor in sorted({w.target for w in works if w.role == "kill" and w.target}, key=lambda a: a.id):
            for other in sorted(index.by_actor[actor].get("drop", set()) - works, key=Work.key):
                extras.append({"npc": actor.id, "work": asdict(other),
                               "sources": sorted(p.source for p in index.places[other] if p.via == actor)})
    return {"area": area, "known": bool(works or area in index.doors), "possibleDrops": extras,
            "entranceLine": MOUTHS.get(area),
            "entrances": [describe(s) for s in index.doors.get(area, ())],
            "work": [asdict(w) if broad else task(index, w, area) for w in sorted(works, key=Work.key)]}


def inspect_quest(index, q):
    positive(q)
    edits = []
    for edit in sorted(index.edits.get(q, ()), key=lambda e: e.key):
        edits.append({"source": "data/places.json#" + edit.key, "objective": edit.objective,
                      "kind": edit.kind, "faction": edit.faction, "points": [describe(p) for p in edit.points],
                      "matches": [asdict(w) for w in index.matches(edit)]})
    return {"quest": q, "inLedger": q in index.quests,
            "primary": q in index.quests and q not in index.unresolved, "proposals": edits,
            "work": [task(index, w) for w in sorted(index.quests.get(q, ()), key=Work.key)]}


def inspect_actor(index, actor):
    groups = index.by_actor.get(actor, {})
    data = index.actors.get(actor)

    def link(work):
        links = sorted((p for p in index.places[work] if p.via == actor), key=lambda p: p.source)
        return {**asdict(work), "sources": sorted(index.origins[work]),
                "links": [{"source": p.source, "requires": p.requires} for p in links]}

    return {"actor": asdict(actor), "known": data is not None,
            "spawns": [describe(p) for p in data.points] if data else [],
            "outside": data.outside if data else (), "relations": {
        verb: [link(w) for w in sorted(tasks, key=Work.key)] for verb, tasks in groups.items()}}


def mine_report(index):
    """Small, reproducible inspection of the two reviewed entrance clusters."""
    def coords(spot):
        loc = spot.location
        require(loc.map.id == 1429 and loc.frame == "era", "changed mine frame")
        return f"{100 * loc.x:g}, {100 * loc.y:g}"

    lines = ["# Elwynn mine clusters", "",
             "Polestar 0.5.1 • UI map 1429 • Era map percentages • heights and walks in yards.",
             "Each walk starts at the listed entrance. Walks are independent and cannot be summed into a route.",
             "The guide omits the starting heights. A successful replay verifies a mesh path under the "
             "Alliance profile. Actual player position and quest eligibility remain unknown."]
    for area, name in (("mine/57", "Fargodeep"), ("mine/54", "Jasperlode")):
        door, = index.doors[area]
        lines += ["", f"## {name} • {area}", "",
                  f"Entrance at **{coords(door)}** from compiled guide line {MOUTHS[area]}.", "",
                  "| Quest.slot | Objective | Guide point | Height | Walk | Vertices | Guide line |",
                  "|---|---|---|---:|---:|---:|---:|"]
        routes = []
        for w in sorted(index.by_area[area], key=Work.key):
            anchor, = [p for p in index.places[w] if area in p.areas and p.source.startswith(GUIDE)
                       and not p.source.endswith("/spotsPacked")]
            spot, = anchor.spots
            walk = index.walks.get(w)
            if walk:
                routes.append((w, walk))
            distance, vertices = (f"{walk['yards']:.1f}", walk['points']) if walk else ("unknown", "—")
            label = w.role + (f" {w.target.id}" if isinstance(w.target, (m.Item, m.Actor)) else "")
            height = "unknown" if spot.z is None else f"{spot.z:g}"
            lines.append(f"| {w.quest}.{w.slot} | {label} | {coords(spot)} | {height} | "
                         f"{distance} | {vertices} | {anchor.source.split(':')[-1]} |")
        if area == "mine/57":
            lines += ["", "47.1, 60.1 and 91775.2 share one walk. The 87.1 target is on the mine floor. "
                      "The hill overhead is a different destination."]
        else:
            drops = inspect(index, area)["possibleDrops"]
            ids = ", ".join(f"{d['work']['quest']}.{d['work']['slot']}" for d in drops if d["npc"] == 476)
            lines += ["", f"NPC 476 also has possible drops for {ids}. These links leave other locations open.",
                      "The guide lists nine Mining Tools spots for object 562114. Its selected point and "
                      "the scout target lack heights, so both walks remain unknown."]
        start_z, = {walk["start_z"] for _, walk in routes}
        lines += ["", f"The mesh selected a starting height of {start_z:g} yards at the guide entrance."]
        for work, route in routes:
            for other in route.get("chokepoints", ()):
                lines += ["", f"An independent start from `Chokepoints.lua` line {other['line']} "
                          f"at height {other['start'][2]:g} reached {work.quest}.{work.slot} in "
                          f"{other['yards']:.1f} yards over {other['points']} vertices. "
                          "Keep these two starts separate."]
            for rejected in route.get("rejected_chokepoints", ()):
                lines += ["", f"Rejected `Chokepoints.lua` line {rejected['line']} as an exact start. "
                          f"The router shifted the first point by {rejected['offset']:.3f} yards horizontally."]
    lines += ["", "See [Phase 09](phases/09.md) for reproduction and the source pins. "
              "Guide lines refer to `Polestar_Guides_Alliance/Guides.lua` in the pinned ZIP."]
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="directory with Polestar-0.5.1.zip and polestar checkout")
    parser.add_argument("directory", type=Path, help="Phase 05 ledger directory")
    selection = parser.add_mutually_exclusive_group()
    selection.add_argument("--area")
    selection.add_argument("--quest", type=int)
    selection.add_argument("--npc", type=int)
    selection.add_argument("--object", type=int)
    selection.add_argument("--report", action="store_true", help="replay and print the mine inspection in Markdown")
    parser.add_argument("--walks", action="store_true", help="replay the four pinned mine paths in Lua 5.1")
    args = parser.parse_args()
    index = load(args.root, args.directory)
    if args.walks or args.report:
        from .walks import verify
        for q, result in verify(args.root).items():
            index.attach_walk(q, result)
    if args.report:
        print(mine_report(index))
        raise SystemExit
    if args.quest is not None:
        report = inspect_quest(index, args.quest)
    elif args.npc is not None:
        report = inspect_actor(index, m.Actor("npc", args.npc))
    elif args.object is not None:
        report = inspect_actor(index, m.Actor("object", args.object))
    else:
        report = {"summary": summary(index), "clusters": [
            inspect(index, a) for a in ([args.area] if args.area else ("mine/57", "mine/54"))]}
    report["release"] = catalogs.RELEASE
    report["archive"] = catalogs.ARCHIVE
    print(json.dumps(report, sort_keys=True, indent=2, allow_nan=False))

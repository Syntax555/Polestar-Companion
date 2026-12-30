"""Build a local, non-executable regional input from pinned Polestar evidence."""
import argparse
from collections import defaultdict
from pathlib import Path
import re
import subprocess
from zipfile import ZipFile

from . import addon, clusters, forge, instances
from .catalogs import require
from .model import Actor, Location

MAPS = {1429, 1436, 1433, 1431, 1453}
# Same-land city endpoints. These do not enlarge the reporting denominator.
CITIES = {1429: 1453, 1426: 1455, 1411: 1454, 1412: 1456, 1420: 1458}
DUNGEONS = {"deadmines": 36, "stormwind-stockade": 34}
MINES = {"mine/57": 57, "mine/54": 54}
# Reporting areas and encounter membership, never a sequence of actions.
PROFILES = {
    "warrior": (1, {}), "skinner": (1, {393: 1, 185: 50}), "paladin": (2, {}),
    "hunter": (4, {}), "rogue": (8, {}), "priest": (16, {}), "mage": (128, {}),
    "warlock": (256, {}), "enchanter": (128, {333: 1}), "crafter": (1, {171: 1, 202: 1}),
    "solo": (1, {}),
}


def frames(repo, archive):
    bounds = {}
    for line in forge.read(repo, "forever-db/data/ui_map.jsonl").splitlines():
        p = forge.decode(line)
        bounds["live", p["ui_map"]] = tuple(p[k] for k in ("left", "right", "top", "bottom"))
    text = archive.read("Polestar_Guides/MapFrames.lua").decode()
    for line in text.splitlines():
        match = re.fullmatch(r"\s*\[(\d+)\] = \{ c = \d+, left = (.*), right = (.*), top = (.*), bottom = (.*) \},", line)
        if match:
            bounds["era", int(match[1])] = tuple(map(float, match.groups()[1:]))
    return bounds


def project(bounds, loc):
    """Match the coordinate frame before projecting to common world yards."""
    left, right, top, bottom = bounds[loc.frame, loc.map.id]
    return (loc.map.id, round(left + loc.x * (right - left)), round(top + loc.y * (bottom - top)))


def numbers(ids):
    return ",".join(map(str, sorted(ids))) or "-"


def line(*fields):
    require(all(re.fullmatch(r"[a-zA-Z0-9_,/-]+", str(f)) for f in fields), "invalid regional field")
    return "\t".join(map(str, fields))


def restriction(sources, region, in_journal, side, horizon, shared=False):
    q, db = sources["codex"], sources["questdb"]
    if q["side"] in ("A", "H") and q["side"] != side:
        return "faction"
    if q.get("minLevel") is None:
        return "unknownLevel"
    if q["minLevel"] > horizon or q["level"] > horizon + 5:
        return "laterLevel"
    if q.get("repeatable") or q.get("kind") in ("event", "raid", "repeatable"):
        return "specialScope"
    if q.get("kind") == "dungeon" and not in_journal:
        return "otherInstance"
    if q["side"] != side and not q.get("races") and not shared:
        return "unknownSide"
    if any(q.get(k) != db.get(k) for k in ("minLevel", "classes", "races", "skill", "any", "all", "closedBy")):
        return "disputedGate"
    if any(q.get(k) or db.get(k) for k in (
            "parent", "activePre", "acceptGate", "rewardGate", "holiday", "doneBy",
            "requiredSpell", "excludedSpells", "talkBefore", "enterFirst", "timedObjective")):
        return "specialGate"
    if any(o.get(k) for o in q.get("objectives", ()) for k in ("use", "summon", "tame")):
        return "specialObjective"
    if q.get("skill") and not q.get("rank"):
        return "unknownRank"
    source = sources.get("forge", {})
    if any(set(source.get(k, ())) - set(q.get(k, ())) for k in ("any", "activePre")):
        return "disputedGate"
    if q.get("any") and not region.intersection(q["any"]) or not region.issuperset(q.get("all", ())):
        return "outsidePrerequisite"
    if not q.get("start") or not q.get("end"):
        return "unknownEndpoint"
    return "-"


class Region:
    def __init__(self, root, directory, *, journals=True):
        index = instances.load(root, directory)  # checks the archive and master digests
        self.geo = index.geo
        self.rows = {i: row["sources"] for i, row in index.rows.items() if "codex" in row["sources"]}
        self.quests = {i: r["codex"] for i, r in self.rows.items()}
        repo = root / "polestar"
        with ZipFile(root / "Polestar-0.5.1.zip") as archive:
            guide = archive.read(clusters.GUIDE).decode().splitlines()
            clusters.add_guide(self.geo, guide)
            self.bounds = frames(repo, archive)
        src = forge.read(repo, "rust/crates/forge-sim/src/xp.rs").decode()
        raw = re.search(r"pub const LEVEL_XP: \[f64; 60\] = \[([^\]]+)\]", src)
        self.xp = [int(float(n)) for n in raw[1].split(",")[1:41]]
        require(len(self.xp) == 40 and self.xp[:3] == [400, 900, 1400], "XP curve changed")
        self.mine_npcs = defaultdict(set)
        for key, area in MINES.items():
            for n in clusters.GROUPS[key]:
                row = clusters.goal(guide[n-1])
                if row.get("fromKind") == "npc":
                    self.mine_npcs[area].add(row["fromId"])
        self.ready = {}
        self.journal, self.doors, self.indoor, self.actors = {}, {}, {}, defaultdict(set)
        for key, area in MINES.items():
            self.doors[area] = project(self.bounds, self.geo.doors[key][0].location)
            for work in self.geo.by_area[key]:
                self.indoor[work.quest, work.slot] = area
        if not journals:
            return
        for key, area in DUNGEONS.items():
            dungeon = index.instances[key]
            require(dungeon["map"] == area and not dungeon["gates"], "check instance access")
            self.ready[area] = dungeon["minLevel"]
            self.doors[area] = project(self.bounds, self.geo.doors["instance/" + key][0].location)
            for i, page in dungeon["pages"].items():
                self.journal[i] = area
                for work in page["work"]:
                    if work["via"]:
                        self.actors[i, work["slot"] or 0].add(work["via"])
        self.select(MAPS, "A", 1, (1429, 823), 26, city=1453)

    def select(self, maps, side, race, origin, horizon, *, city=0, shared=()):
        """Select one surface region. Never interpolate a walk between continents."""
        require(side in ("A", "H") and race > 0 and race.bit_count() == 1, "unknown identity")
        require(origin[0] in maps and 1 <= horizon < len(self.xp), "invalid start")
        require(maps == MAPS or len(maps) == 1, "unverified regional connections")
        require(not city or CITIES.get(origin[0]) == city, "unverified city connection")
        self.surface = maps | ({city} if city else set())
        self.maps, self.side, self.race, self.origin = maps, side, race, origin
        self.horizon, self.city, self.shared = horizon, city, shared
        require(not self.journal or maps == MAPS, "journal outside regional scope")
        self.ids = {i for i, q in self.quests.items() if q.get("logMap") in maps or q.get("zone") in maps}
        self.ids.update(self.journal)
        # Keep incoming protection edges even if the primer is outside this route.
        self.guards = defaultdict(list)
        for i, q in self.quests.items():
            for dest in q.get("closedBy", ()):
                if dest in self.ids and i not in self.ids:
                    self.guards[dest].append(i)

    def point(self, actors, preferred):
        candidates = []
        for actor in actors:
            record = self.geo.actors.get(actor)
            if record and not record.instance:
                for pos in record.points:
                    loc = pos.location
                    if loc.map.id in self.surface and (loc.frame, loc.map.id) in self.bounds:
                        candidates.append((loc.map.id != preferred, loc.frame != "live", actor.kind,
                                           actor.id, project(self.bounds, loc)))
        if candidates:
            _, _, kind, number, place = min(candidates)
            return (*place, 0, kind, number)

    def sources(self, item):
        return [s for s in self.geo.supplies.get(item, ()) if not s.requires]

    def endpoint(self, q, field, home):
        items = [number for kind, number in q[field] if kind == "item"]
        if not items:
            return self.point([Actor(*a) for a in q[field]], home)
        if len(q[field]) == 1:
            sources = self.sources(items[0])
            for s in sources:
                if s.instance in DUNGEONS and self.journal:
                    area = DUNGEONS[s.instance]
                    return (*self.doors[area], area, s.actor.kind, s.actor.id)
            return self.point([s.actor for s in sources if s.instance is None], home)

    def objective(self, i, slot, o, home):
        kind, target = o["kind"], o.get("id", 0)
        if (i, slot) in self.indoor:
            area = self.indoor[i, slot]
        elif i in self.journal and self.actors[i, slot]:
            area = self.journal[i]
        else:
            area = 0
        via = set()
        if kind == "item":
            for s in self.sources(target):
                if s.actor.kind == "npc" and s.actor.id in self.mine_npcs.get(area, ()) and s.instance is None:
                    via.add(s.actor)
                elif area in DUNGEONS.values() and s.actor in self.actors[i, slot] and DUNGEONS.get(s.instance) == area:
                    via.add(s.actor)
        if area:
            return (*self.doors[area], area), via
        # The quest's own point takes precedence over a global item source.
        other = self.rows[i]["questdb"].get("objectives", [])
        alt = other[slot - 1] if slot <= len(other) else {}
        for record in (o, alt):
            p = record.get("point")
            if p and p[0] in self.surface:
                return (*project(self.bounds, Location.from_percent(*p)), 0), via
        if kind in ("kill", "talk", "object") and target:
            actor = Actor("object" if kind == "object" else "npc", target)
            value = self.point([actor], home)
            if value:
                return value[:4], via
        if kind == "item":
            # Neither continent-scale map identifies an exact site. A
            # specific remote objective must not become a local supplier.
            if any(row.get("point") and row["point"][0] not in (1414, 1415) for row in (o, alt)):
                return None, via
            actors = [s.actor for s in self.sources(target) if not s.instance]
            value = self.point(actors, home)
            if value:
                return value[:4], {Actor(*value[4:])}
        return None, via

    def records(self):
        yield line("xp", *self.xp)
        yield line("identity", self.side, self.race, self.horizon, self.city)
        zone, npc = self.origin
        origin = self.point([Actor("npc", npc)], zone)
        require(origin and origin[0] == zone, f"missing start NPC {npc} on {zone}")
        yield line("origin", *origin[:3])
        for area, minimum in sorted(self.ready.items()):
            yield line("party", area, minimum)
        for i in sorted(self.ids):
            q, src = self.quests[i], self.rows[i]
            home = q.get("logMap") if q.get("logMap") in self.maps else q.get("zone", 0)
            hold = restriction(src, self.ids, i in self.journal, self.side, self.horizon, i in self.shared)
            # If Forge adds mandatory steps, require the conjunction of the
            # readings without changing the catalog or turning OR into AND.
            mandatory = set(q.get("all", ())) | set(src.get("forge", {}).get("all", ()))
            if hold == "-" and not self.ids.issuperset(mandatory):
                hold = "outsidePrerequisite"
            tasks = []
            if hold == "-":
                for field in ("start", "end"):
                    pos = self.endpoint(q, field, home)
                    if not pos:
                        hold = "unplaced" + field.title()
                        break
                    starter = next((v for k, v in q[field] if k == "item"), 0)
                    tasks.append(line(field, i, *pos, starter))
            if hold == "-":
                other = src["questdb"].get("objectives", [])
                goals = q.get("objectives", [])
                if len(other) != len(goals):
                    hold = "disputedSlots"
                for slot, (o, b) in enumerate(zip(goals, other), 1):
                    if any(o.get(k) != b.get(k) for k in ("kind", "id", "count") if o["kind"] != "event" or k == "kind"):
                        hold = "disputedSlot"
                        break
                    pos, sources = self.objective(i, slot, o, home)
                    if not pos or not (o.get("count") or o["kind"] == "event"):
                        hold = "unknownObjective/" + str(slot)
                        break
                    tasks.append(line("goal", i, *pos, o["kind"], o.get("id", 0), o.get("count", 1),
                                      numbers(a.id for a in sources if a.kind == "npc")))
            yield line("quest", i, home, q.get("logArea", 0), self.journal.get(i, 0), q.get("minLevel", "-"),
                       q["level"], q.get("xp", "-"), q.get("races", 0), q.get("classes", 0),
                       q.get("skill", 0), q.get("rank", 0), numbers(q.get("any", ())),
                       numbers(mandatory), numbers(q.get("closedBy", ())), hold, q.get("kind") or "normal", q["side"])
            if hold == "-":
                yield from tasks
            for guard in sorted(self.guards[i]):
                g = self.quests[guard]
                if (g["side"] not in ("A", "H") or g["side"] == self.side) and (
                        not g.get("races") or g["races"] & self.race):
                    yield line("guard", i, guard, g.get("classes", 0))


def replay(records, profile, character=None):
    cls, skills = character or PROFILES[profile]
    args = ["lua5.1", "tools/regional.lua", addon.SOURCE, profile, str(cls),
            "solo" if profile == "solo" else "group"]
    for skill, rank in sorted(skills.items()):
        args.extend([str(skill), str(rank)])
    return subprocess.run(args, cwd=addon.ROOT, check=True, input="\n".join(records) + "\n",
                          stdout=subprocess.PIPE, encoding="ascii", timeout=180).stdout


def main():
    from .regional import Audit, write_reports

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("upstream", type=Path)
    parser.add_argument("inventory", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--profile", choices=PROFILES)
    options = parser.parse_args()
    records = list(Region(options.upstream, options.inventory).records())
    audit = Audit(records)
    for profile in [options.profile] if options.profile else PROFILES:
        audit.check(profile, *PROFILES[profile], replay(records, profile))
    write_reports(audit, options.out)


if __name__ == "__main__":
    main()

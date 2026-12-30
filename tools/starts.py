"""Source-checked level-one starts, including independent observed arrivals."""
import argparse
from dataclasses import dataclass
from pathlib import Path

from . import alliance, forge
from .catalogs import require
from .regional import Audit, EVENT, reverse_blocks, tsv


@dataclass(frozen=True)
class Start:
    side: str
    race: str
    bit: int
    home: int
    alternate: int
    classes: tuple


# Reporting regions and separate observed-arrival tests. No implied transport.
ZONES = {1429: "elwynn-forest", 1426: "dun-morogh", 1438: "teldrassil", 1411: "durotar",
         1412: "mulgore", 1420: "tirisfal-glades", 2521: "zephras-isle"}
STARTS = (
    Start("A", "Human", 1, 1429, 1426, (1, 2, 3, 4, 5, 8, 9)),
    Start("A", "Dwarf", 4, 1426, 1429, (1, 2, 3, 4, 5, 7)),
    Start("A", "Gnome", 64, 1426, 1429, (1, 4, 5, 8, 9)),
    Start("A", "NightElf", 8, 1438, 1429, (1, 3, 4, 5, 11)),
    Start("A", "Skyborne", 1 << 32, 2521, 1438, (1, 3, 4, 8, 11)),
    Start("H", "Orc", 2, 1411, 1420, (1, 3, 4, 7, 8, 9)),
    Start("H", "Troll", 128, 1411, 1412, (1, 3, 4, 5, 7, 8, 9)),
    Start("H", "Tauren", 32, 1412, 1411, (1, 3, 7, 11)),
    Start("H", "Scourge", 16, 1420, 1411, (1, 2, 4, 5, 8, 9)),
    Start("H", "Skyborne", 1 << 33, 2521, 1412, (1, 3, 4, 7, 11)),
)
CLASSES = {1: "Warrior", 2: "Paladin", 3: "Hunter", 4: "Rogue", 5: "Priest",
           7: "Shaman", 8: "Mage", 9: "Warlock", 11: "Druid"}
FACTIONS = {"A": "Alliance", "H": "Horde"}


def guide(repo, start):
    label = "Undead" if start.race == "Scourge" else start.race
    side = FACTIONS[start.side]
    path = f"guides/forever/{side.lower()}/{label.lower()}/01-{ZONES[start.home]}.guide"
    lines = forge.read(repo, path).decode().splitlines()
    require(f"race {label}" in lines and f"faction {side}" in lines and
            any(s.startswith("levels 1-") for s in lines), f"check guide {path}")
    return [int(s.split()[1]) for s in lines if s.startswith("  accept ")]


def allowed(start, zone, cls):
    require(start in STARTS and cls in start.classes, "unsupported race, side or class")
    require(any(s.side == start.side and s.home == zone for s in STARTS), "opposing region")
    require(zone != 2521 or start.race == "Skyborne", "island access")


def scenarios():
    for start in STARTS:
        for cls in start.classes:
            yield start, cls, start.home, "native", {}, None
        yield start, 1, start.alternate, "alternate", {}, None
        # Separate experimental characters. A replacement happens only after
        # the old profession's quest has actually been delivered.
        if start.race == "Human":
            yield start, 1, start.home, "trained", {393: 1, 333: 1}, None
            yield start, 1, start.home, "changed", {393: 1}, (91751, 393, 333, 1)
        if start.race == "Orc":
            yield start, 1, start.home, "trained", {333: 1, 165: 1}, None
            yield start, 1, start.home, "changed", {333: 1}, (96873, 333, 165, 1)


def run(root, inventory, out, reverse=False):
    region = alliance.Region(root, inventory, journals=False)
    guides = {s: guide(root / "polestar", s) for s in STARTS}
    origins = {}
    for start, quests in guides.items():
        first = region.quests[quests[0]]
        (kind, actor), = first["start"]
        require(first.get("logMap", first["zone"]) == start.home and kind == "npc"
                and origins.setdefault(start.home, actor) == actor, "inconsistent starting point")
    # No faction assertion in either addon catalog is insufficient on its own.
    common = set.intersection(*(set(g) for s, g in guides.items() if s.home == 2521))
    shared = {i for i in common if region.rows.get(i, {}).get("forge", {}).get("side") == "both"}
    projected, summary = {}, []
    events = [tsv("step", *EVENT, "xp")]
    coverage = [tsv("profile", "quest", "side", "races", "classes", "skill", "rank", "any", "all",
                    "closedBy", "outcome")]
    for start, cls, zone, case, skills, change in scenarios():
        allowed(start, zone, cls)
        name = f"{start.side}-{start.race}-{CLASSES[cls]}-{case}"
        key = start, zone
        if key not in projected:
            region.select({zone}, start.side, start.bit, (zone, origins[zone]), 12,
                          city=alliance.CITIES.get(zone, 0), shared=shared if zone == 2521 else ())
            projected[key] = list(region.records())
        rows = projected[key]
        if change:
            rows = [alliance.line("change", *change), *rows]
        if reverse:
            rows = reverse_blocks(rows)
        audit = Audit(rows)
        character = 1 << (cls - 1), skills
        trace = alliance.replay(rows, name, character)
        audit.check(name, *character, trace)
        events.extend(audit.events)
        result = audit.results[name]
        for i, q in sorted(audit.quests.items()):
            coverage.append(tsv(name, i, audit.sides[i], q.races, q.classes, q.skill, q.rank,
                                q.any, q.all, q.closedBy, result[i]))
        credit = [int(e.split("\t")[3]) for e in audit.events if e.split("\t")[2] == "turnin"]
        metrics = audit.summary[0]
        summary.append(dict(profile=name, map=zone, first=int(audit.events[0].split("\t")[3]),
                            total=len(result), credited=len(credit), held=len(result)-len(credit),
                            classQuests=alliance.numbers(i for i in credit if audit.quests[i].classes == character[0]),
                            professionQuests=alliance.numbers(i for i in credit if audit.quests[i].skill),
                            **{k: metrics[k] for k in ("level", "extraXP", "travelSeconds", "events",
                                                       "missed", "unexplained")}))
    out.mkdir(parents=True, exist_ok=True)
    for name, lines in (("starts", [tsv(*summary[0]), *(tsv(*row.values()) for row in summary)]),
                        ("events", events), ("coverage", coverage)):
        (out / f"{name}.tsv").write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"{len(summary)} profiles, {len(events)-1} events, {len(coverage)-1} outcomes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("upstream", type=Path)
    parser.add_argument("inventory", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--reverse", action="store_true")
    args = parser.parse_args()
    run(args.upstream, args.inventory, args.out, args.reverse)

"""Spatial fields from the caller's digest-checked Polestar 0.5.1 archive."""
from dataclasses import dataclass
from math import isfinite
from urllib.parse import unquote

from . import catalogs, journal
from .catalogs import positive, require
from .model import Actor, Location


@dataclass(frozen=True, slots=True)
class Spot:
    location: Location
    z: float | None = None  # World yards. A missing height cannot select a floor.
    faction: str | None = None

    def __post_init__(self):
        require(isinstance(self.location, Location), "expected UI location")
        require(self.z is None or type(self.z) in (float, int) and isfinite(self.z), "invalid height")
        require(self.faction in (None, "A", "H"), "invalid door faction")


@dataclass(frozen=True, slots=True)
class ActorData:
    points: tuple[Spot, ...]
    instance: str | None = None
    wing: str | None = None
    # Raw outliers stay outside the normalizable map points, with their spawn offset.
    outside: tuple[tuple[int, int, str, float, float, float | None], ...] = ()
    boss: bool = False
    elite: bool = False


@dataclass(frozen=True, slots=True)
class Source:
    actor: Actor
    requires: tuple[int, ...]  # held or completed for each ID
    index: int  # zero-based field in the original item record, including non-sources
    instance: str | None


def actor_data(kind, fields):
    row = catalogs.codex_entity(kind, fields)
    tail = fields[7 if kind == "npc" else 2:]
    heights = [field[1:] for field in tail if field.startswith("z")]
    wings = [field[1:] for field in tail if field.startswith("w")]
    require(len(heights) <= 1 and len(wings) <= 1, "duplicate spatial field")
    wing = unquote(wings[0]) if wings else None
    if wings:
        require(wing and row.get("instance") and tail[-1] == "w" + wings[0], "invalid wing")
    zs = heights[0].split(",") if heights else [""] * len(row["points"])
    points, outside = [], []
    for i, ((key, frame, x, y), height) in enumerate(zip(row["points"], zs, strict=True)):
        z = float(height) if height else None
        require(isfinite(x) and isfinite(y) and (z is None or isfinite(z)), "non-finite spawn")
        if 0 <= x <= 100 and 0 <= y <= 100:
            points.append(Spot(Location.from_percent(key, frame, x, y), z))
        else:
            outside.append((i, key, frame, x, y, z))
    flags = fields[3] if kind == "npc" else ""
    return ActorData(tuple(points), row.get("instance"), wing, tuple(outside), "b" in flags, "e" in flags)


def item_sources(fields):
    """Keep availability gates on their own source. Vendors cannot establish a drop."""
    for index, field in enumerate(fields[7:], 7):
        tag, parts = field[:1], field[1:].split(",")
        require(tag and tag in "vdoqgcrpnw", "unknown item source")
        if tag not in "do":
            continue
        offset = 4 if tag == "d" else 3
        require(offset <= len(parts) <= 5, "unexpected item source fields")
        actor = Actor("npc" if tag == "d" else "object", int(parts[0]))
        requires = unquote(parts[offset]) if len(parts) > offset else ""
        instance = parts[2] if tag == "d" else parts[4] if len(parts) == 5 else ""
        yield Source(actor, tuple(map(positive, catalogs.numbers(requires))), index, unquote(instance) or None)


def entrances(field):
    """Decode the primary and optional Alliance triplet. Exclude approximate corpse points."""
    if not field:
        return
    parts = field.split(",")
    require(len(parts) in (4, 5, 6, 8, 9), "invalid entrance")
    flag = parts[4] if len(parts) >= 5 else ""
    require(flag in ("", "a"), "unknown entrance flag")
    if not flag:
        key, x, y, frame = parts[:4]
        height = parts[-1] if len(parts) in (6, 9) else ""
        yield Spot(Location.from_percent(int(key), frame or "l", float(x)/10, float(y)/10),
                   float(height) if height else None)
    if len(parts) >= 8:
        key, x, y = parts[5:8]
        yield Spot(Location.from_percent(int(key), "l", float(x)/10, float(y)/10), faction="A")


def read(z):
    """Return actor data, item-to-source candidates and instance/wing doors, in pack order."""
    def records(kind, count):
        files = [z.read(f"Polestar_Codex/{kind.title()}s{i}.lua").decode() for i in range(1, count + 1)]
        return catalogs.codex(files, kind)

    actors = {Actor(kind, i): actor_data(kind, fields)
              for kind, count in (("npc", 3), ("object", 1))
              for i, (_, fields) in records(kind, count).items()}
    supplies = {i: tuple(item_sources(fields)) for i, (_, fields) in records("item", 6).items()}
    summaries, _, _ = journal.pages(z.read("Polestar_Codex/Dungeons1.lua").decode())
    instances = records("instance", 1)
    require(instances.keys() == summaries.keys(), "journal instance mismatch")
    doors = {}
    for key, (_, fields) in instances.items():
        require(summaries[key]["map"] == int(fields[3]), "journal map mismatch")
        main = f"instance/{key}"
        doors[main] = list(entrances(fields[4]))
        for door in summaries[key].get("entrance", {}).get("doors", []):
            if door.get("approx"):
                continue
            area = f"wing/{key}/{door['wing']}" if door.get("wing") else main
            loc = Location.from_percent(door["map"], door.get("f") or "l", door["x"], door["y"])
            doors.setdefault(area, []).append(Spot(loc, door.get("z")))
    return actors, supplies, {area: tuple(points) for area, points in doors.items()}

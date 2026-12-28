"""Offline reverse indexes for attributed quest work. No routing or player state."""
from collections import defaultdict
from dataclasses import dataclass
from math import isfinite

from . import model as m
from .catalogs import ENTITIES, positive, require
from .spatial import Spot


@dataclass(frozen=True, slots=True)
class Work:
    quest: int
    role: str
    slot: int | None
    target: m.Actor | m.Item | m.Event | None

    def __post_init__(self):
        positive(self.quest)
        if self.role in ("pickup", "turnin"):
            require(self.slot is None and (isinstance(self.target, m.Actor)
                    or self.role == "pickup" and isinstance(self.target, m.Item)), "invalid endpoint")
        else:
            positive(self.slot)
            m.Goal(self.role, self.target if self.target is not None else m.Unknown("absent"))

    def key(self):
        target = self.target
        kind = target.kind if isinstance(target, m.Actor) else type(target).__name__
        number = target.marker if isinstance(target, m.Event) else getattr(target, "id", None)
        return self.quest, self.slot or 0, self.role, kind, number if type(number) is int else 0


@dataclass(frozen=True, slots=True)
class Placement:
    """One source assertion. Spawn alternatives are independent of guide destinations."""
    source: str
    spots: tuple[Spot, ...]
    areas: tuple[str, ...] = ()
    via: m.Actor | None = None
    requires: tuple[int, ...] = ()


@dataclass(frozen=True, slots=True)
class Correction:
    """A proposed anchor or ordered search path. Never overwrite the original placement."""
    key: str
    quest: int
    objective: int | str
    faction: str | None
    kind: str
    points: tuple[Spot, ...]

    @classmethod
    def read(cls, row):
        require(row["id"] and row["note"] and row["source"], "unattributed place")
        sources = row["source"] if isinstance(row["source"], list) else [row["source"]]
        require(all(s["kind"] and s["ref"] for s in sources), "missing place reference")
        faction = row.get("faction")
        require(faction in (None, "Alliance", "Horde"), "unknown faction")
        objective = row["objective"]
        if objective not in ("giver", "ender", "complete"):
            positive(objective)
        kinds = row.keys() & {"at", "path"}
        require(len(kinds) <= 1, "ambiguous place")
        kind, points = "annotation", ()
        if kinds:
            kind, = kinds
            spec = row[kind]
            frame = spec["frame"]
            require(frame in ("era", "live"), "unknown place frame")
            coords = spec["points"] if kind == "path" else [(spec["x"], spec["y"])]
            require(kind != "path" or len(coords) >= 2, "short search path")
            points = tuple(Spot(m.Location.from_percent(spec["map"], frame[0], x, y)) for x, y in coords)
        return cls(row["id"], positive(row["quest"]), objective, faction, kind, points)


def target(kind, number):
    if kind == "event":
        return m.Event(number if number is not None else m.Unknown("absent"))
    if number is None:
        return None
    return m.Item(number) if kind == "item" else m.Actor(kind, number)


class Geography:
    """Index each task once while preserving disagreements and every locator."""

    def __init__(self, regions, actors, supplies, doors):
        self.regions = regions  # (frame, UI map) -> world map, including zero
        self.actors, self.supplies, self.doors = actors, supplies, dict(doors)
        self.quests = {}
        self.by_actor = defaultdict(lambda: defaultdict(set))
        self.by_area = defaultdict(set)
        self.origins = defaultdict(set)
        self.places = defaultdict(set)
        self.edits = defaultdict(list)
        self.walks = {}
        self.unresolved = set()
        self.unmapped = set()

    def place(self, work, placement):
        require(work in self.origins and placement.source, "placement without a known task or source")
        self.places[work].add(placement)
        for area in placement.areas:
            self.by_area[area].add(work)
        for spot in placement.spots:
            location = spot.location
            zone = location.map.id
            self.by_area[f"zone/{zone}"].add(work)
            region = self.regions.get((location.frame, zone))
            if region is not None:
                self.by_area[f"region/{region}"].add(work)
            else:
                self.unmapped.add((location.frame, zone))

    def _actor(self, work, actor, verb, source=None):
        self.by_actor[actor][verb].add(work)
        data = self.actors.get(actor)
        areas = []
        if data and data.instance:
            areas.append(f"instance/{data.instance}")
            if data.wing:
                areas.append(f"wing/{data.instance}/{data.wing}")
        locator = f"codex/{actor.kind}/{actor.id}"
        if source:
            locator = f"codex/item/{work.target.id}/{source.index} -> {locator}"
            if source.instance and f"instance/{source.instance}" not in areas:
                areas.append(f"instance/{source.instance}")
        # A multi-zone entity may also occur inside a wing. Its outdoor
        # spawn points do not locate the wing or establish any indoor path.
        requires = source.requires if source else ()
        if areas:
            self.place(work, Placement(locator + "/instance", (), tuple(areas), actor, requires))
        if not areas or (data and data.points):
            self.place(work, Placement(locator, data.points if data else (), (), actor, requires))

    def _register(self, work, origin):
        self.origins[work].add(origin)
        if work in self.quests[work.quest]:
            return
        self.quests[work.quest].add(work)
        if isinstance(work.target, m.Actor):
            self._actor(work, work.target, work.role)
        elif isinstance(work.target, m.Item):
            for source in self.supplies.get(work.target.id, ()):
                verb = "drop" if source.actor.kind == "npc" else "loot"
                self._actor(work, source.actor, verb, source)

    def add(self, row):
        q = positive(row["id"])
        require(q not in self.quests, "duplicate quest")
        self.quests[q] = set()
        if not row["sources"]:
            self.unresolved.add(q)
        for provider, record in row["sources"].items():
            base = f"master.jsonl#{q}/sources/{provider}"
            for key, role in (("start", "pickup"), ("end", "turnin")):
                for i, (kind, number) in enumerate(record.get(key, ())):
                    self._register(Work(q, role, None, target(kind, number)), f"{base}/{key}/{i}")
            for i, obj in enumerate(record.get("objectives", ())):
                kind = obj["kind"]
                work = Work(q, kind, obj.get("n", i+1), target(ENTITIES.get(kind, kind), obj.get("id")))
                origin = f"{base}/objectives/{i}"
                self._register(work, origin)
                if "point" in obj:
                    spot = Spot(m.Location.from_percent(*obj["point"]))
                    self.place(work, Placement(origin + "/point", (spot,)))

    def corrections(self, rows):
        seen = {e.key for edits in self.edits.values() for e in edits}
        batch = []
        for row in rows:
            edit = Correction.read(row)
            require(edit.key not in seen and edit.quest in self.quests, "duplicate or unknown correction")
            seen.add(edit.key)
            batch.append(edit)
        for edit in batch:
            self.edits[edit.quest].append(edit)

    def matches(self, edit):
        """Keep bare completion lines, missing slots and ambiguous targets separate."""
        role = {"giver": "pickup", "ender": "turnin"}.get(edit.objective)
        matches = [w for w in self.quests[edit.quest]
                   if (w.role == role if role else w.slot == edit.objective)]
        return tuple(sorted(matches, key=Work.key))

    def attach_walk(self, q, result):
        """A walk proves only the exact door and height-bearing destination replayed."""
        area = f"mine/{positive(result['area'])}"
        mouth = Spot(m.Location.from_percent(*result["start"]))
        end = result["target"]
        dest = Spot(m.Location.from_percent(*end[:4]), end[4])
        require(mouth in self.doors.get(area, ()), "wrong entrance")
        matches = [w for w in self.quests[q] if any(area in p.areas and p.spots == (dest,)
                                                    for p in self.places[w])]
        require(len(matches) == 1 and positive(result["points"]) > 2
                and isfinite(result["yards"]) and result["yards"] > 0
                and dest.z is not None and abs(result["end_z"] - dest.z) <= 6, "unverified walk")
        self.walks[matches[0]] = {k: result[k] for k in ("area", "yards", "points", "start_z", "end_z",
                                                       "chokepoints", "rejected_chokepoints") if k in result}

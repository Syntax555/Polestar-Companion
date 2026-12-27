"""Versioned, offline Polestar references and attributed field assertions. No data loader."""
from collections import defaultdict
from collections.abc import Iterable
from dataclasses import dataclass, fields
import json
from math import isfinite
from types import UnionType
from typing import Annotated, Literal, get_args, get_origin

from .catalogs import positive, require

VERSION = 2
ID = Annotated[int, "positive"]
Count = Annotated[int, "nonnegative"]
Fraction = Annotated[float, "fraction"]
Seconds = Annotated[float, "seconds"]
Frame = Literal["live", "era"]


def _check(value, spec, path):
    """Check the small set of types used below, including exact ints (never bool)."""
    origin, args = get_origin(spec), get_args(spec)
    if origin is Annotated:
        base, constraint = args
        _check(value, base, path)
        if constraint == "positive":
            positive(value)
        elif constraint == "nonnegative":
            require(value >= 0, path)
        elif constraint == "fraction":
            require(0 <= value <= 1, path)
        elif constraint == "seconds":
            require(value >= 0, path)
        else:
            raise ValueError(f"unknown constraint {constraint}")
    elif origin is Literal:
        require(type(value) is str and value in args, path)
    elif origin is UnionType:
        require(type(value) in args, path)  # unions here contain only concrete types
    elif origin is tuple:
        require(type(value) is tuple, path)
        for part in value:
            _check(part, args[0], path)
    else:
        require(type(value) is spec, path)
        if spec is str:
            require(value.strip(), path)
        elif spec is float:
            require(isfinite(value), path)


class Record:
    __slots__ = ()

    def __post_init__(self):
        for field in fields(self):
            _check(getattr(self, field.name), field.type, f"{type(self).__name__}.{field.name}")


@dataclass(frozen=True, slots=True)
class Quest(Record):
    id: ID


@dataclass(frozen=True, slots=True)
class Actor(Record):
    kind: Literal["npc", "object"]
    id: ID


@dataclass(frozen=True, slots=True)
class Item(Record):
    id: ID


@dataclass(frozen=True, slots=True)
class Instance(Record):
    key: str  # Polestar dungeon journal key, distinct from a map ID


@dataclass(frozen=True, slots=True)
class UiMap(Record):
    id: ID


@dataclass(frozen=True, slots=True)
class Objective(Record):
    quest: Quest
    position: ID  # one-based, scoped to this quest


@dataclass(frozen=True, slots=True)
class Location(Record):
    map: UiMap
    frame: Frame
    x: Fraction
    y: Fraction

    @classmethod
    def from_percent(cls, map_id, frame, x, y):
        """Convert Phase 05 UI percentages exactly once. Never accept world yards."""
        require(type(frame) is str and frame in ("e", "l"), "unknown map frame")
        for value in (x, y):
            require(type(value) in (float, int) and 0 <= value <= 100, "invalid percentage")
        return cls(UiMap(map_id), "live" if frame == "l" else "era", x / 100, y / 100)


@dataclass(frozen=True, slots=True)
class Travel(Record):
    origin: Location
    destination: Location
    mode: Literal["polestar", "walk", "flight", "boat", "portal", "hearth"]

    def __post_init__(self):
        Record.__post_init__(self)
        require(self.origin.frame == self.destination.frame, "mixed travel frames")


@dataclass(frozen=True, slots=True)
class Supply(Record):
    item: Item
    channel: Literal["drop", "container", "vendor", "bag", "bank", "auction", "trade", "gather", "craft"]
    via: Actor | Item | None = None

    def __post_init__(self):
        Record.__post_init__(self)
        if self.channel == "container":
            require(isinstance(self.via, Item) and self.via != self.item, "invalid container")
        elif self.channel in ("drop", "vendor"):
            require(isinstance(self.via, Actor), "missing actor")
            require(self.channel != "vendor" or self.via.kind == "npc", "invalid vendor")
        else:
            require(self.via is None, "unexpected supply actor")


@dataclass(frozen=True, slots=True)
class Requirement(Record):
    quest: Quest
    predicate: Literal["all", "any", "activePre", "parent", "closedBy", "doneBy",
                       "breadcrumb_all", "breadcrumb_any", "notActive", "notCompleted"]
    group: ID = 1


@dataclass(frozen=True, slots=True)
class ObservedOrder(Record):
    earlier: Quest
    later: Quest

    def __post_init__(self):
        Record.__post_init__(self)
        require(self.earlier != self.later, "self order")


@dataclass(frozen=True, slots=True)
class Availability(Record):
    quest: Quest


@dataclass(frozen=True, slots=True)
class Unknown(Record):
    reason: Literal["absent", "restricted", "stale", "unresolved", "unsupported", "unknown"]


@dataclass(frozen=True, slots=True)
class Event(Record):
    # This number, when encoded, is opaque and never a catalog reference.
    marker: int | Unknown

    def __post_init__(self):
        Record.__post_init__(self)
        if type(self.marker) is int:
            positive(self.marker)


@dataclass(frozen=True, slots=True)
class Goal(Record):
    kind: Literal["kill", "talk", "item", "object", "event"]
    target: Actor | Item | Event | Unknown

    def __post_init__(self):
        Record.__post_init__(self)
        if isinstance(self.target, Unknown):
            return
        expected = {"kill": "npc", "talk": "npc"}.get(self.kind, self.kind)
        actual = self.target.kind if isinstance(self.target, Actor) else type(self.target).__name__.lower()
        require(actual == expected, "wrong target namespace")


@dataclass(frozen=True, slots=True)
class Gate(Record):
    quest: Quest
    kind: Literal["skill", "reputation", "requiredSpell", "excludedSpell", "holiday", "world"]
    id: ID  # native skill line, faction, spell, holiday or world state ID, scoped by kind


@dataclass(frozen=True, slots=True)
class Source(Record):
    provider: str
    revision: str
    build: str | None  # None explicitly means the source supplies no build
    schema: str
    rights: Literal["review-only", "blocked"]

    def __post_init__(self):
        Record.__post_init__(self)
        require(self.build is None or self.build.strip(), "empty build")


@dataclass(frozen=True, slots=True)
class Evidence(Record):
    source: Source
    locator: str
    transform: str
    confidence: Literal["confirmed", "reported", "inferred", "unknown"]
    basis: Literal["catalog", "native", "order", "supplement", "correction"]
    observed_at: int | None = None  # Unix seconds

    def __post_init__(self):
        Record.__post_init__(self)
        if self.observed_at is not None:
            positive(self.observed_at)
        if self.basis in ("native", "order"):
            require(self.observed_at is not None, "observation needs a timestamp")


@dataclass(frozen=True, slots=True)
class Scope(Record):
    kind: Literal["catalog", "character", "account", "session"]
    key: str | None = None

    def __post_init__(self):
        Record.__post_init__(self)
        if self.kind == "catalog":
            require(self.key is None, "catalog has no player key")
        else:
            require(self.key and self.key.strip(), "missing scope key")


# Closed field vocabulary. Tuple-valued fields are complete unordered groups.
# An unencoded group is Unknown, never an empty set or a negative assertion.
FIELDS = {
    Quest: {"start": tuple[Actor | Item, ...], "end": tuple[Actor, ...],
            "level": int, "minLevel": ID, "maxLevel": ID, "zone": UiMap,
            "races": Count, "classes": Count,
            "side": Literal["A", "H", "both", "unspecified"], "repeatable": bool,
            "timeLimit": ID, "instances": tuple[Instance, ...]},
    Objective: {"goal": Goal, "count": ID, "point": Location, "optional": bool},
    Actor: {"points": tuple[Location, ...], "instance": Instance},
    Item: {"questItem": bool},
    Supply: {"count": Count, "unitCopper": Count, "available": bool},
    Instance: {"entrance": Location, "pages": tuple[Quest, ...], "chain": tuple[Quest, ...]},
    Requirement: {"members": tuple[Quest, ...]},
    Gate: {"minimum": int, "maximum": int, "points": Count, "required": bool},
    ObservedOrder: {"observed": bool},
    Travel: {"seconds": Seconds, "available": bool},
    Availability: {"eligibleNow": bool, "lifetimePotential": bool, "exclusive": bool,
                   "missed": bool, "unavailable": bool, "completed": bool,
                   "sessionDisabled": bool, "serverDisabled": bool},
}

Reference = Quest | Actor | Item | Instance | UiMap | Objective | Gate
Subject = Quest | Objective | Actor | Item | Supply | Instance | Requirement | Gate | ObservedOrder | Travel | Availability
Value = bool | int | float | str | Goal | Location | Instance | UiMap | tuple | Unknown


def _wire(value):
    if isinstance(value, Record):
        return {"type": type(value).__name__, **{f.name: _wire(getattr(value, f.name)) for f in fields(value)}}
    if type(value) is tuple:
        return [_wire(v) for v in value]
    if type(value) is float and value == 0:
        return 0.0  # equal signed zeros must serialize identically
    return value


def canonical(value):
    """Stable UTF-8 JSON text for a record, tuple of records or schema."""
    return json.dumps(_wire(value), sort_keys=True, separators=(",", ":"), ensure_ascii=False, allow_nan=False)


def _member_key(value):
    if isinstance(value, (Actor, Item, Quest)):
        return type(value).__name__, getattr(value, "kind", ""), value.id
    return canonical(value)


@dataclass(frozen=True, slots=True)
class Fact(Record):
    subject: Subject
    field: str
    value: Value
    evidence: Evidence
    scope: Scope = Scope("catalog")

    def __post_init__(self):
        Record.__post_init__(self)
        subject, field, value = self.subject, self.field, self.value
        spec = FIELDS[type(subject)].get(field)
        require(spec is not None, f"invalid {type(subject).__name__} field {field}")
        basis = self.evidence.basis
        require((basis == "order") == isinstance(subject, ObservedOrder), "order cannot establish a gate")
        if isinstance(subject, Availability):
            if field == "serverDisabled":
                require(self.scope.kind == "catalog" and basis != "native", "server rule scope")
            elif field == "sessionDisabled":
                require(self.scope.kind == "session", "session flag scope")
            else:
                require(self.scope.kind == "character" or
                        (field == "completed" and self.scope.kind == "account"), "player scope")
        if isinstance(subject, Supply) and subject.channel in ("bag", "bank"):
            require(self.scope.kind != "catalog", "stock needs player scope")
        if isinstance(subject, Gate):
            threshold = subject.kind in ("skill", "reputation")
            require(threshold == (field != "required"), "wrong gate field")
            require(field != "points" or subject.kind == "reputation", "unexpected reputation points")
        if isinstance(value, Unknown):
            return
        _check(value, spec, f"invalid {type(subject).__name__}.{field}")
        if type(value) is tuple:
            require(value and len(set(value)) == len(value), "empty or duplicate group")
            object.__setattr__(self, "value", tuple(sorted(value, key=_member_key)))
        if isinstance(subject, Requirement):
            require(subject.quest not in value, "self requirement")
            require(subject.predicate != "parent" or len(value) == 1, "multiple parents")
        if isinstance(subject, ObservedOrder):
            require(value is True, "order requires an observation")
        if isinstance(subject, Gate) and subject.kind == "skill":
            require(value >= 0, "negative rank")
        if isinstance(subject, Gate) and subject.kind == "reputation" and field != "points":
            require(1 <= value <= 8, "invalid standing")
        if field == "level":
            require(value == -1 or value > 0, "invalid nominal level")


@dataclass(frozen=True, slots=True)
class Correction(Record):
    original: Fact
    proposed: Fact
    rationale: str

    def __post_init__(self):
        Record.__post_init__(self)
        a, b = self.original, self.proposed
        require((a.subject, a.field, a.scope) == (b.subject, b.field, b.scope), "correction changed key")
        require(a.value != b.value and b.evidence.basis == "correction", "invalid proposal")


def _references(value):
    """Walk subjects and values, including the owner of an objective and both travel maps."""
    if isinstance(value, Reference):
        yield value
    if isinstance(value, Record):
        for field in fields(value):
            yield from _references(getattr(value, field.name))
    elif type(value) is tuple:
        for part in value:
            yield from _references(part)


@dataclass(frozen=True, slots=True)
class Catalog:
    known: frozenset[Reference]
    unresolved: frozenset[Reference] = frozenset()

    def __post_init__(self):
        for group in (self.known, self.unresolved):
            require(type(group) is frozenset and all(isinstance(v, Reference) for v in group),
                    "expected typed reference set")
        require(self.known.isdisjoint(self.unresolved), "ambiguous reference status")
        for value in self.known | self.unresolved:
            if isinstance(value, (Objective, Gate)):
                require(value.quest in self.known or value.quest in self.unresolved, "missing owner")

    def gaps(self, fact: Fact) -> set[Reference]:
        missing = set()
        for ref in _references((fact.subject, fact.value)):
            if ref not in self.known:
                require(ref in self.unresolved, f"undeclared reference {ref}")
                missing.add(ref)
        return missing


@dataclass(frozen=True, slots=True)
class Finding(Record):
    state: Literal["known", "incomplete", "unknown", "conflict"]
    facts: tuple[Fact, ...]
    corrections: tuple[Correction, ...]
    unresolved: tuple[Reference, ...]


def _state(claims, incomplete):
    # A missing target or opaque event marker says nothing about a known one.
    # Different goal kinds still conflict independently of target coverage.
    values, kinds = set(), set()
    for claim in claims:
        value = claim.value
        if isinstance(value, Goal):
            kinds.add(value.kind)
            value = value.target.marker if isinstance(value.target, Event) else value.target
        if isinstance(value, Unknown):
            incomplete = True
        else:
            values.add(value)
    if len(values) > 1 or len(kinds) > 1:
        return "conflict"
    if not values and not kinds:
        return "unknown"
    return "incomplete" if incomplete else "known"


def _field_key(key):
    subject, field, scope = key
    owner = getattr(subject, "quest", subject)
    return type(subject).__name__, getattr(owner, "id", 0), canonical(subject), field, canonical(scope)


def review(catalog: Catalog, facts: Iterable[Fact],
           corrections: Iterable[Correction] = ()) -> tuple[Finding, ...]:
    """Group by scoped field. Never vote, promote corrections or collapse contrary evidence."""
    groups, proposals = defaultdict(set), defaultdict(set)
    for fact in facts:
        require(type(fact) is Fact and fact.evidence.basis != "correction", "unattached correction or invalid fact")
        groups[fact.subject, fact.field, fact.scope].add(fact)
    for edit in corrections:
        require(type(edit) is Correction, "invalid correction")
        base = edit.original
        key = base.subject, base.field, base.scope
        require(base in groups.get(key, ()), "correction baseline missing")
        proposals[key].add(edit)

    findings = []
    for key in sorted(groups, key=_field_key):
        originals, edits = groups[key], proposals[key]
        claims = originals | {edit.proposed for edit in edits}
        missing = set()
        for claim in claims:
            missing.update(catalog.gaps(claim))
        state = _state(claims, bool(missing or edits))
        findings.append(Finding(state, tuple(sorted(originals, key=canonical)),
                                tuple(sorted(edits, key=canonical)), tuple(sorted(missing, key=canonical))))
    return tuple(findings)


def _typename(spec):
    origin, args = get_origin(spec), get_args(spec)
    if origin is Literal:
        return list(args)
    if origin is Annotated:
        return f"{args[0].__name__} ({args[1]})"
    if origin is UnionType:
        return " | ".join(t.__name__ for t in args)
    if origin is tuple:
        return f"tuple[{_typename(args[0])}]"
    return spec.__name__


def schema():
    """Deterministic manifest of the same contracts used by constructors."""
    records = (*FIELDS, UiMap, Location, Unknown, Event, Goal, Source, Evidence, Scope, Fact, Correction, Finding)
    return {
        "version": VERSION,
        "records": {cls.__name__: {f.name: _typename(f.type) for f in fields(cls)} for cls in records},
        "fields": {cls.__name__: {name: _typename(t) for name, t in specs.items()} for cls, specs in FIELDS.items()},
    }


if __name__ == "__main__":
    print(json.dumps(schema(), indent=2, sort_keys=True))

"""Offline dependency checks and advisory loss previews. No player state is persisted."""
from collections import defaultdict, deque
from collections.abc import Mapping
from dataclasses import dataclass, field
from types import MappingProxyType

from . import model as m
from .catalogs import positive, require
from .cycles import invalid_cycles

ACTIVE = {"activePre", "parent"}
CRUMBS = {"breadcrumb_all", "breadcrumb_any"}
POSITIVE = {"all", "any"} | ACTIVE
MASKS = {"classes": "class_bit", "races": "race_bit"}
SCALARS = {**MASKS, "side": "side", "minLevel": "level", "maxLevel": "level"}
GATES = {"skill": "skills", "reputation": "reputation", "requiredSpell": "spells",
         "excludedSpell": "spells", "world": "world", "holiday": "holidays"}


@dataclass(frozen=True)
class Snapshot:
    """One character at one instant. Omitted keys mean unknown, including quest flags."""
    completed: Mapping[int, bool] = field(default_factory=dict)
    active: Mapping[int, bool] = field(default_factory=dict)
    reset: Mapping[int, bool] = field(default_factory=dict)
    level: int | None = None
    race_bit: int | None = None
    class_bit: int | None = None
    side: str | None = None
    skills: Mapping[int, int] = field(default_factory=dict)
    reputation: Mapping[int, tuple[int, int | None]] = field(default_factory=dict)
    spells: Mapping[int, bool] = field(default_factory=dict)
    world: Mapping[int, bool] = field(default_factory=dict)
    holidays: Mapping[int, bool] = field(default_factory=dict)

    def __post_init__(self):
        if self.level is not None:
            positive(self.level)
        for mask in (self.race_bit, self.class_bit):
            if mask is not None:
                require(positive(mask).bit_count() == 1, "expected one player bit")
        require(self.side in (None, "A", "H"), "unknown faction code")
        for key in ("active", "completed", "reset", "skills", "reputation", "spells", "world", "holidays"):
            data = getattr(self, key)
            require(isinstance(data, Mapping), key)
            for number, value in data.items():
                positive(number)
                if key == "skills":
                    require(type(value) is int and value >= 0, "skill rank")
                elif key == "reputation":
                    require(type(value) is tuple and len(value) == 2, "standing and points required")
                    standing, points = value
                    require(positive(standing) <= 8, "standing")
                    require(points is None or (type(points) is int and points >= 0), "reputation points")
                else:
                    require(type(value) is bool, "expected flag")
            object.__setattr__(self, key, MappingProxyType(dict(data)))


@dataclass(frozen=True)
class Status:
    state: str
    repeatable: bool | None
    blocked: tuple[str, ...]
    unknown: tuple[str, ...]


@dataclass(frozen=True, order=True)
class Risk:
    quest: int
    reason: str
    uncertain: bool


@dataclass(frozen=True)
class Preview:
    decision: str
    risks: tuple[Risk, ...]
    downstream: tuple[int, ...]


def _and(values):
    flags = set(values)
    return False if False in flags else None if None in flags else True


def _or(values):
    flags = set(values)
    return True if True in flags else None if None in flags else False


def _not(value):
    return None if value is None else not value


def _value(finding):
    """Unresolved members can still belong to an otherwise unambiguous OR set."""
    if finding is None or finding.corrections or finding.state in ("conflict", "unknown"):
        return None
    if any(isinstance(f.value, m.Unknown) or f.evidence.confidence == "unknown" for f in finding.facts):
        return None
    if finding.unresolved and not isinstance(finding.facts[0].subject, m.Requirement):
        return None
    return finding.facts[0].value


def _confirmed(finding):
    return (finding is not None and finding.state == "known" and _value(finding) is not None
            and any(f.evidence.confidence == "confirmed" for f in finding.facts))


def _targets(finding):
    values = [f.value for f in finding.facts] + [e.proposed.value for e in finding.corrections]
    return tuple(sorted({q.id for value in values if isinstance(value, tuple) for q in value}))


def _index(values):
    return MappingProxyType({k: tuple(sorted(v)) for k, v in values.items()})


class Graph:
    """Compile catalog facts once. Only explicitly complete quest slices can pass all gates."""

    def __init__(self, catalog: m.Catalog, facts, corrections=(), *, complete=()):
        self.known = frozenset(q.id for q in catalog.known if isinstance(q, m.Quest))
        self.ids = self.known | frozenset(q.id for q in catalog.unresolved if isinstance(q, m.Quest))
        self.complete = frozenset(positive(q) for q in complete)
        require(self.complete <= self.known, "coverage includes unresolved quest")
        self._unlocated = False
        self._unknown_crumbs = set()
        self.findings = m.review(catalog, facts, corrections)
        fields, requirements, gates = defaultdict(dict), defaultdict(list), defaultdict(dict)
        reverse, follow, conditions = defaultdict(set), defaultdict(set), defaultdict(set)
        hazards, groups, proxies = defaultdict(list), defaultdict(list), []
        for finding in self.findings:
            fact = finding.facts[0]
            key = fact.subject
            if isinstance(key, m.ObservedOrder):
                continue  # historical evidence, never a dependency
            require(fact.scope.kind == "catalog", "use Snapshot for character observations")
            if isinstance(key, m.Quest):
                if fact.field in SCALARS:
                    conditions[SCALARS[fact.field], None].add(key.id)
                fields[key.id][fact.field] = finding
            elif isinstance(key, m.Gate):
                conditions[GATES[key.kind], key.id].add(key.quest.id)
                gates[key.quest.id].setdefault((key.kind, key.id), {})[fact.field] = finding
            elif isinstance(key, m.Availability) and fact.field == "serverDisabled":
                fields[key.quest.id][fact.field] = finding
            elif isinstance(key, m.Requirement):
                q, predicate = key.quest.id, key.predicate
                requirements[q].append((predicate, finding))
                targets = _targets(finding)
                if not targets and predicate in ACTIVE | {"closedBy", "notActive", "notCompleted"}:
                    self._unlocated = True
                if not targets and predicate in CRUMBS:
                    self._unknown_crumbs.add(q)
                for other in targets:
                    reverse[other].add(q)
                    if predicate in POSITIVE:
                        follow[other].add(q)
                    if predicate in CRUMBS:
                        hazards[q].append((other, "breadcrumb", finding))
                    elif predicate == "doneBy":
                        proxies.append((other, q))
                    elif predicate in ACTIVE | {"closedBy", "notCompleted", "notActive"}:
                        hazards[other].append((q, predicate, finding))
                if predicate in POSITIVE and _value(finding) is not None and q in self.known:
                    if predicate == "any":
                        if not finding.unresolved:  # an unresolved alternative might break the cycle
                            groups[q].append(targets)
                    else:
                        groups[q].extend((member,) for member in targets if member in self.known)
            else:
                raise ValueError(f"unsupported graph subject {type(key).__name__}")
        # A witness can activate a completion proxy and thereby close a third quest.
        # Mirror _done's single hop. Never infer a mutual choice from this evidence.
        for witness, proxy in proxies:
            for other, predicate, finding in hazards.get(proxy, ()):
                if predicate in {"closedBy", "notCompleted"}:
                    hazards[witness].append((other, "doneBy", finding))
        self._fields, self._requirements, self._gates = fields, requirements, gates
        self._hazards = hazards
        self.reverse, self.followups, self.conditions = _index(reverse), _index(follow), _index(conditions)
        self.cycles = invalid_cycles({q: tuple(clauses) for q, clauses in groups.items()})
        self._cyclic = frozenset(q for component in self.cycles for q in component)

    def _field(self, q, field):
        return _value(self._fields.get(q, {}).get(field))

    def _done(self, q, state):
        if q not in self.known:
            return None
        direct = state.completed.get(q)
        for predicate, finding in self._requirements.get(q, ()):
            if predicate != "doneBy":
                continue
            # A correction's completion proxy is one-way. Never recursively infer a proxy.
            members = _value(finding)
            if members is None:
                return True if direct else None
            witness = _or(_or((state.active.get(p.id), state.completed.get(p.id)))
                          if p.id in self.known else None for p in members)
            if witness is True:
                return True if direct is not False else None
            if witness is None and direct is not True:
                return None
        return direct

    def _relationship(self, predicate, finding, state):
        group = _value(finding)
        if group is None:
            return None
        checks = []
        for member in group:
            other = member.id
            active = state.active.get(other) if other in self.known else None
            if predicate in ACTIVE:
                result = active
            elif predicate in CRUMBS or predicate == "notActive":
                result = _not(active)
            elif predicate == "closedBy":
                result = _not(_or((active, self._done(other, state))))
            elif predicate == "notCompleted":
                result = _not(self._done(other, state))
            else:
                result = self._done(other, state)
            checks.append(result)
        return _or(checks) if predicate == "any" else _and(checks)

    def _permanent(self, predicate, finding, state):
        if predicate not in ACTIVE | {"closedBy", "notCompleted"} or not _confirmed(finding):
            return False
        for member in _value(finding):
            other = member.id
            repeat = self._fields.get(other, {}).get("repeatable")
            if (state.completed.get(other) is True and state.active.get(other) is False
                    and _confirmed(repeat) and _value(repeat) is False):
                return True
        return False

    def evaluate(self, q: int, state: Snapshot) -> Status:
        """Evaluate current gates. Being unlocked never implies being completed."""
        positive(q)
        if q not in self.known:
            return Status("unknown", None, (), ("unresolved",))
        repeat = self._field(q, "repeatable")
        if state.active.get(q) is True:
            return Status("active", repeat, (), ())
        done = self._done(q, state)
        if done and repeat is False:
            return Status("completed", repeat, (), ())
        blocked, unknown = [], []

        def check(name, passed):
            if passed is False:
                blocked.append(name)
            elif passed is None:
                unknown.append(name)

        if q not in self.complete:
            unknown.append("coverage")
        if q in self._cyclic:
            unknown.append("cycle")
        if state.active.get(q) is None:
            unknown.append("active")
        if done is None:
            unknown.append("history")
        elif done:
            check("reset" if repeat else "repeatable", state.reset.get(q) if repeat else None)
        for name, finding in self._fields.get(q, {}).items():
            value = _value(finding)
            if name == "serverDisabled":
                check(name, _not(value))
            elif name in SCALARS:
                current = getattr(state, SCALARS[name])
                if (name in MASKS and value == 0) or (name == "side" and value == "both"):
                    continue
                if current is None or value is None or value == "unspecified":
                    check(name, None)
                elif name in MASKS:
                    check(name, bool(current & value))
                elif name == "side":
                    check(name, current == value)
                else:
                    check(name, current >= value if name == "minLevel" else current <= value)

        for (kind, key), fields in self._gates.get(q, {}).items():
            current = getattr(state, GATES[kind]).get(key)
            check(f"{kind}/{key}", _gate(kind, current, fields))

        missed = False
        for predicate, finding in self._requirements.get(q, ()):
            if predicate == "doneBy":
                continue
            group = finding.facts[0].subject.group
            check(f"{predicate}/{group}", self._relationship(predicate, finding, state))
            if self._permanent(predicate, finding, state):
                missed = True

        if missed and done is False and state.active.get(q) is False and q in self.complete:
            status = "missed"
        elif blocked:
            status = "blocked"
        elif unknown:
            status = "unknown"
        else:
            status = "available"
        return Status(status, repeat, tuple(sorted(blocked)), tuple(sorted(unknown)))

    def zone(self, q):
        zone = self._field(positive(q), "zone")
        return zone.id if zone else None

    def affected(self, changed):
        """Reverse closure for invalidation, including unresolved and disputed references."""
        seen = {positive(q) for q in changed}
        todo = deque(seen)
        while todo:
            for child in self.reverse.get(todo.popleft(), ()):
                if child not in seen:
                    seen.add(child)
                    todo.append(child)
        return tuple(sorted(seen))

    def changes(self, before: Snapshot, after: Snapshot):
        """Return {id: (previous, current)} only where a status changed."""
        changed = set()
        for field in set(SCALARS.values()):
            if getattr(before, field) != getattr(after, field):
                changed.update(self.conditions.get((field, None), ()))
        for field in {"active", "completed", "reset"} | set(GATES.values()):
            left, right = getattr(before, field), getattr(after, field)
            for key in left.keys() | right.keys():
                if left.get(key) != right.get(key):
                    if field in ("active", "completed", "reset"):
                        changed.add(key)
                    else:
                        changed.update(self.conditions.get((field, key), ()))
        delta = {}
        for q in self.affected(changed):
            old, new = self.evaluate(q, before), self.evaluate(q, after)
            if old != new:
                delta[q] = old, new
        return delta

    def _downstream(self, threatened, state):
        """A threatened ANY member alone cannot cut off the whole group."""
        impacted, todo = set(threatened), deque(threatened)
        while todo:
            parent = todo.popleft()
            for q in self.followups.get(parent, ()):
                if (q in impacted or state.active.get(q) or self._done(q, state) is True
                        or self.evaluate(q, state).state == "missed"):
                    continue
                for predicate, finding in self._requirements[q]:
                    if predicate not in POSITIVE:
                        continue
                    targets = _targets(finding)
                    if parent not in targets:
                        continue
                    if predicate != "any" or all(
                            t in impacted or self.evaluate(t, state).state == "missed" for t in targets):
                        impacted.add(q)
                        todo.append(q)
                        break
        return tuple(sorted(impacted - threatened))

    def preview(self, q: int, action: str, state: Snapshot) -> Preview:
        """Review before accepting or turning in. A warning never performs the action."""
        positive(q)
        require(action in ("accept", "turnIn"), "unknown action")
        risks = set()
        for other, predicate, finding in self._hazards.get(q, ()):
            if predicate in ACTIVE | {"notCompleted"} and action != "turnIn":
                continue
            if predicate == "notActive" and action != "accept":
                continue
            if self._done(other, state) is True and self._field(other, "repeatable") is False:
                continue
            reciprocal = [f for p, f in self._requirements.get(q, ())
                          if p == "closedBy" and other in _targets(f)]
            mutual = predicate == "closedBy" and _value(finding) and any(map(_value, reciprocal))
            reason = "exclusive" if mutual else predicate
            uncertain = (predicate == "doneBy" or not _confirmed(finding) or other not in self.complete or
                         (bool(reciprocal) and not any(map(_confirmed, reciprocal))) or
                         self._done(other, state) is None or state.active.get(other) is None)
            risks.add(Risk(other, reason, uncertain))
        threatened = {risk.quest for risk in risks}
        if action == "accept":
            eligible = self.evaluate(q, state).state == "available"
        else:
            eligible = state.active.get(q) is True
        if (not eligible or q not in self.complete or q in self._cyclic
                or q in self._unknown_crumbs or self._unlocated):
            decision = "hold"
        elif any(r.uncertain or r.reason != "exclusive" for r in risks):
            decision = "hold"
        elif risks:
            decision = "choose"
        else:
            decision = "no-known-loss"
        return Preview(decision, tuple(sorted(risks)), self._downstream(threatened, state))


def _gate(kind, current, fields):
    if current is None:
        return None
    limits = {name: _value(finding) for name, finding in fields.items()}
    if None in limits.values():
        return None
    if "required" in limits:
        expected = limits["required"]
        return current != expected if kind == "excludedSpell" else current == expected
    minimum, maximum = limits.get("minimum"), limits.get("maximum")
    if minimum is not None and maximum is not None and minimum > maximum:
        return None
    if kind == "reputation":
        standing, points = current
        if "points" in limits:
            if minimum is None:
                return None
            if standing == minimum:
                return None if points is None else points >= limits["points"]
        current = standing
    return (minimum is None or current >= minimum) and (maximum is None or current <= maximum)

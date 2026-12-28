"""Conditional visit evidence and readiness for one selected instance. Offline only."""
from collections import defaultdict, deque
from dataclasses import dataclass
from types import MappingProxyType

from .catalogs import positive, require
from .graph import Snapshot
from .model import Actor


def mandatory(records):
    """Only dependencies required by all three catalog readings. Never order journal chains."""
    if records.keys() != {"codex", "questdb", "forge"}:
        return set()
    groups = []
    for row in records.values():
        if row.get("doneBy"):
            return set()
        group = set(row.get("all", ()))
        if len(row.get("any", ())) == 1:
            group.update(row["any"])
        groups.append(group)
    return set.intersection(*groups)


def locations(key, page, records, actors):
    """Strict interior and exterior witnesses for the selected page, in quest order."""
    inside, outside = [], []
    if records.keys() != {"codex", "questdb", "forge"}:
        return inside, outside

    def witness(role, kind, number, internal=True):
        actor = actors.get(Actor(kind, number))
        if not actor:
            return
        if internal and actor.instance == key and not actor.points and not actor.outside:
            inside.append((role, kind, number))
        if not internal and actor.instance is None and actor.points:
            outside.append((role, kind, number))

    for role, field in (("start", "start"), ("finish", "end")):
        endpoint = page.get(role, {})
        kind, number = endpoint.get("kind"), endpoint.get("id")
        if kind not in ("npc", "object") or not number or "inside" not in endpoint:
            continue
        if all(r.get(field) == [[kind, number]] for r in records.values()):
            witness(role, kind, number, endpoint["inside"])
    for i, objective in enumerate(page.get("objectives", ())):
        kind, number = objective["k"], objective.get("id")
        if kind not in ("kill", "talk", "object") or not number:
            continue  # items might be held already or have another source
        if all(any(o.get("n", j+1) == i+1 and o["kind"] == kind and o.get("id") == number and not o.get("point")
                   for j, o in enumerate(r.get("objectives", ()))) for r in records.values()):
            witness(kind, "object" if kind == "object" else "npc", number)
    return inside, outside


def analyze(key, pages, rows, actors):
    """Find forced exits along mandatory chains, for fresh quests under the recorded rules.

    Follow each path to its next interior witness, retaining one shortest proof per pair.
    An exit is valid only after the first interior stop and before the next one.
    """
    required = defaultdict(set)
    inside, outside = {}, {}
    for q, page in pages.items():
        records = rows[q]["sources"]
        inside[q], outside[q] = locations(key, page, records, actors)
        for before in mandatory(records) & pages.keys():
            required[before].add(q)

    back, shared = [], []
    for first in sorted(q for q in inside if inside[q]):
        todo = deque([((first,), None)])
        seen, proved = set(), set()
        while todo:
            path, exit_at = todo.popleft()
            q = path[-1]
            if (q, bool(exit_at)) in seen:
                continue
            seen.add((q, bool(exit_at)))
            for nxt in sorted(required[q]):
                if nxt in path:
                    continue
                route = path + (nxt,)
                stop = exit_at or next(((q, *e) for e in outside[q] if e[0] == "finish"), None)
                stop = stop or next(((nxt, *e) for e in outside[nxt] if e[0] == "start"), None)
                if not inside[nxt]:
                    todo.append((route, stop))
                elif stop:
                    if nxt not in proved:
                        proved.add(nxt)
                        back.append({"quests": route, "from": inside[first][0], "outside": stop,
                                     "to": inside[nxt][0]})
                elif len(route) == 2 and any(e[0] == "finish" for e in inside[q]) and any(
                        e[0] == "start" for e in inside[nxt]):
                    shared.append(route)
    return {"reentry": back, "indoorHandoffs": shared,
            "interiorWitnesses": {q: v for q, v in sorted(inside.items()) if v}}


def flags(values, value_type):
    result = {}
    for key, value in values.items():
        positive(key)
        require(type(value) is value_type and (value_type is bool or value >= 0), "invalid observation")
        result[key] = value
    return MappingProxyType(result)


@dataclass(frozen=True)
class Save:
    """One current character's observations. A save identifier is distinct from a map ID."""
    map_id: int
    difficulty: int
    observed: int
    valid_until: int
    locked: bool | None
    encounters: dict[int, bool]
    reset_at: int | None = None
    extended: bool | None = None
    save_id: int | None = None

    def __post_init__(self):
        positive(self.map_id)
        require(type(self.difficulty) is int and self.difficulty >= 0, "difficulty")
        require(positive(self.observed) < positive(self.valid_until), "invalid freshness interval")
        for value in (self.locked, self.extended):
            require(value is None or type(value) is bool, "invalid lockout flag")
        for value in (self.reset_at, self.save_id):
            if value is not None:
                positive(value)
        object.__setattr__(self, "encounters", flags(self.encounters, bool))

    def read(self, map_id, difficulty, now, encounters):
        if self.map_id != map_id or difficulty != self.difficulty:
            return "scopeMismatch", {}
        if now is None or not self.observed <= now < self.valid_until or (
                self.reset_at is not None and now >= self.reset_at):
            return "stale", {}
        state = "unknown" if self.locked is None else "saved" if self.locked else "unsaved"
        return state, {n: self.encounters.get(n) for n in sorted(encounters)}


def goal_state(gate, player):
    """Track the character's listed quest progress separately from current possession."""
    done = []
    for q in gate["goal"]:
        passed = player.completed.get(q)
        if gate.get("onAccept") and passed is not True:
            active = player.active.get(q)
            passed = True if active else False if active is False and passed is False else None
        done.append(passed)
    if not done:
        return "unknown"
    if gate["any"]:
        return "met" if any(done) else "unknown" if None in done else "missing"
    return "missing" if False in done else "unknown" if None in done else "met"


def gate_state(gate, player, carried, party, wing):
    """Check a listed preparation condition, never infer a universal entry requirement."""
    side = gate.get("faction")
    if side and side != player.side:
        return "otherFaction" if player.side else "unknown"
    if gate.get("item"):
        item = gate["item"]
        have = carried.get(item)
        if have:
            return "met"
        # This specific wing door is checked against the character's own inventory.
        if gate["need"] == "one" and (wing is None or gate.get("door") != wing):
            if party.get(item):
                return "met"
            if item not in party:
                return "unknown"
        return "missing" if have == 0 else "unknown"
    return goal_state(gate, player)


def readiness(instance, graph, player, *, carried=None, party=None, wing=None,
              difficulty=None, now=None, save=None, entered=None):
    """Return checklist evidence for all page quests, never an authorization to enter.

    carried contains bag/keyring quantities. party contains explicit other-member key
    coverage. Unknowns are omitted. Each call concerns a single character and context.
    """
    require(isinstance(player, Snapshot), "expected character snapshot")
    require(wing is None or wing in instance["wings"], "unknown wing")
    require(difficulty is None or type(difficulty) is int and difficulty >= 0, "difficulty")
    if now is not None:
        positive(now)
    carried, party = flags(carried or {}, int), flags(party or {}, bool)
    entered = flags(entered or {}, bool)
    encounters = {b["encounter"] for b in instance["bosses"] if "encounter" in b}
    lock, kills = ("unknown", {}) if save is None else save.read(instance["map"], difficulty, now, encounters)
    gates = {}
    for g in instance["gates"]:
        optional = g.get("optional", False) and not (wing and g.get("door") == wing)
        gates[g["id"]] = {"state": gate_state(g, player, carried, party, wing), "optional": optional,
                          "reportedOpen": g.get("open")}
        if g.get("goal") and g.get("item") and (not g.get("faction") or g["faction"] == player.side):
            gates[g["id"]]["personalGoal"] = goal_state(g, player)

    entry_checks = {q: entered.get(instance["map"]) for q in instance["entryRequired"]}
    review, carried_work = {}, []
    for q, row in instance["pages"].items():
        status = graph.evaluate(q, player)
        bosses = [instance["bosses"][n-1] for n in row["bosses"]]
        linked = {b["encounter"]: kills.get(b["encounter"]) for b in bosses if "encounter" in b}
        route = "unknown"
        if status.state == "active":
            route = "inLog"
            tasks = [w for w in row["work"] if w["role"] != "pickup"]
            targets = [b for b in bosses if any(t["id"] == q and t["how"] != "starts" for t in b["quests"])]
            if any(wing is None or t.get("wing") == wing for t in tasks + targets):
                carried_work.append(q)
        elif status.state in ("completed", "missed", "blocked"):
            route = status.state
        elif q in entry_checks and entry_checks[q] is not True:
            route = "entryRequired" if entry_checks[q] is False else "entryUnknown"
        elif row.get("startItem"):
            item = row["startItem"]["id"]
            route = "itemHeld" if carried.get(item) else "itemMissing" if item in carried else "itemUnknown"
        elif row.get("start", {}).get("inside") is True:
            route = "inside"
        elif row.get("start", {}).get("inside") is False:
            route = "outside"
        action = "turnIn" if status.state == "active" else "accept"
        review[q] = {"check": status, "preparation": route, "encounters": linked,
                     "risks": graph.preview(q, action, player).risks}
    current = save is not None and lock not in ("scopeMismatch", "stale")
    return {"instance": instance["key"], "wing": wing, "lockout": lock,
            "resetAt": save.reset_at if current else None, "extended": save.extended if current else None,
            "encounters": kills, "gates": gates, "quests": review, "entryChecks": entry_checks,
            "inLogTogether": sorted(carried_work), "liveReadiness": "unknown"}

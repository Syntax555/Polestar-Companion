"""Independently reconcile a regional trace with the numeric projection."""
from collections import Counter, defaultdict, namedtuple
from itertools import groupby
from math import ceil, hypot

from .catalogs import require

Quest = namedtuple("Quest", "home logArea journal minimum level xp races classes skill rank any all closedBy hold kind")
Site = namedtuple("Site", "zone x y area kind target amount sources")
EVENT = "profile action quest level map area seconds slot kind target amount via sharedWith log".split()
AREAS = {57: "Fargodeep", 54: "Jasperlode", 36: "Deadmines", 34: "Stockade"}


def ids(text):
    return set() if text == "-" else set(map(int, text.split(",")))


def tsv(*fields):
    return "\t".join(map(str, fields))


def reverse_blocks(records):
    groups = [list(group) for _, group in groupby(records, lambda row:
              row.split("\t")[1] if row.split("\t")[0] in {"quest", "start", "end", "goal", "guard"} else None)]
    return groups[0] + [row for group in reversed(groups[1:]) for row in group]


class Audit:
    def __init__(self, records):
        self.quests, self.sites, self.ready = {}, defaultdict(dict), {}
        self.sides, self.changes, self.side = {}, {}, None
        self.guards, self.slots = defaultdict(list), Counter()
        self.events, self.results, self.summary = [], {}, []
        for record in records:
            tag, raw, *values = record.split("\t")
            if tag == "identity":
                require(not self.side and raw in ("A", "H"), "unknown faction")
                self.side = raw
                self.race, self.horizon, self.city = map(int, values)
                require(self.race > 0 and self.race.bit_count() == 1, "unknown race")
                continue
            i = int(raw)
            if tag == "xp":
                self.curve = [0, i, *map(int, values)]
            elif tag == "origin":
                self.origin = (i, *map(int, values))
            elif tag == "party":
                self.ready[i] = int(values[0])
            elif tag == "change":
                require(i not in self.changes, "duplicate change")
                self.changes[i] = tuple(map(int, values))
            elif tag == "quest":
                self.sides[i] = values.pop()
                require(i not in self.quests, f"duplicate quest {i}")
                self.quests[i] = Quest(*(None if v == "-" else int(v) for v in values[:10]), *values[10:])
            elif tag == "guard":
                self.guards[i].append(tuple(map(int, values)))
            else:
                key = {"start": "accept", "end": "turnin"}.get(tag)
                if tag == "goal":
                    self.slots[i] += 1
                    key = self.slots[i]
                require(key and key not in self.sites[i], f"invalid step {i}")
                self.sites[i][key] = Site(*map(int, values[:4]), values[4], *map(int, values[5:7]),
                                          ids(values[7]) if tag == "goal" else set())

        require(self.side, "missing character identity")

    def check(self, profile, cls, skills, trace):
        skills = skills.copy()
        guards = defaultdict(set)
        for i, q in self.quests.items():
            if (not q.races or q.races & self.race) and (not q.classes or q.classes & cls) and q.hold != "faction":
                for dest in ids(q.closedBy):
                    guards[dest].add(i)
            for primer, mask in self.guards[i]:
                if not mask or mask & cls:
                    guards[i].add(primer)
        zone, x, y = self.origin
        area = xp = seconds = extra = peak = shared = 0
        level = 1
        visits, arrivals, sources = Counter(), Counter(), {}
        active, done, results, events = {}, set(), {}, []
        missed, unexplained = set(), {}
        for row in trace.splitlines():
            who, action, raw, *values = row.split("\t")
            i = int(raw)
            require(who == profile and (i in self.quests or action == "train"), "wrong profile or quest")
            if action == "result":
                require(i not in results and len(values) == 1, f"duplicate or invalid outcome {i}")
                results[i] = values[0]
                continue
            require(not results and len(values) == 11, "malformed event")
            after, dest, entry, elapsed, slot = map(int, values[:5])
            target, amount, via, witness, log = map(int, values[6:])
            gain = 0
            if action == "train":
                require(not i and amount == self.curve[level] - xp and level < self.horizon and
                        not any((entry, elapsed, slot, target, via, witness)) and dest == zone, "external XP")
                gain = amount
                extra += amount
            else:
                q = self.quests[i]
                step = self.sites[i].get(slot if action == "work" else action)
                require(step and (step.zone, step.area, step.kind, step.target) ==
                        (dest, entry, values[5], target), f"misplaced {action} {i}")
                require(elapsed == ceil(hypot(step.x - x, step.y - y) / 7), f"travel {i}")
                x, y = step.x, step.y
                require(entry not in self.ready or (profile != "solo" and level >= self.ready[entry]),
                        f"unprepared entry {entry}")
                if action == "accept":
                    require(self.sides[i] in (self.side, "unspecified"), f"wrong faction {i}")
                    require(i not in active and i not in done and q.hold == "-" and not slot
                            and (profile != "solo" or q.kind != "group-elite"), f"illegal pickup {i}")
                    require((not q.races or q.races & self.race) and (not q.classes or q.classes & cls)
                            and level >= max(q.minimum, q.level - 5)
                            and (not q.skill or (level >= 5 and skills.get(q.skill, 0) >= q.rank)), f"gate {i}")
                    require(ids(q.all) <= done and (q.any == "-" or ids(q.any) & done),
                            f"premature pickup {i}")
                    missed.update(guards[i] - done)
                    require(amount == step.amount and via == (target if step.kind == "npc" else 0),
                            f"starter {i}")
                    active[i] = 0
                elif action == "work":
                    require(i in active and slot == active[i] + 1 and amount == step.amount, f"objective {i}")
                    active[i] = slot
                    if step.kind == "kill":
                        require(via == target, f"kill {i}")
                        gain = amount * (45 + 5 * level)
                    else:
                        require(via in (step.sources or {0}), f"source {i}")
                else:
                    require(action == "turnin" and i in active and active.pop(i) == self.slots[i]
                            and not (via or slot or witness) and amount == (q.xp or 0), f"premature hand-in {i}")
                    done.add(i)
                    gain = amount
                    if i in self.changes:
                        old, new, rank = self.changes[i]
                        require(q.skill == old and skills.get(old) and new not in skills and rank > 0,
                                f"invalid profession change {i}")
                        del skills[old]
                        skills[new] = rank
            if zone != dest:
                arrivals[dest] += 1
            if entry != area:
                visits[entry] += 1
                sources.clear()
            if witness:
                require(entry and via and sources.get(via) == witness and i != witness, f"false sharing {i}")
                shared += 1
            if via and action == "work":
                sources.setdefault(via, i)
            xp += gain
            while xp >= self.curve[level]:
                xp -= self.curve[level]
                level += 1
            require(after == level and log == len(active) <= 40, f"level or log {i}")
            peak, zone, area = max(peak, log), dest, entry
            seconds += elapsed
            events.append(tsv(len(events) + 1, row, gain))
        require(self.changes.keys() <= done, "missing profession trigger")
        require(not missed, f"missed breadcrumbs {sorted(missed)}")
        require(level >= self.horizon and not active, "incomplete replay")
        require(results.keys() == self.quests.keys(), "missing outcome")
        for i, reason in results.items():
            q = self.quests[i]
            require((reason == "credited") == (i in done), f"credit mismatch {i}")
            if i in done:
                continue
            reasons = {q.hold} if q.hold != "-" else set()
            if q.classes and not q.classes & cls:
                reasons.add("class")
            if q.races and not q.races & self.race:
                reasons.add("race")
            if profile == "solo" and (q.kind == "group-elite" or
                                      any(s.area in self.ready for s in self.sites[i].values())):
                reasons.add("noGroup")
            if q.skill and skills.get(q.skill, 0) < q.rank:
                reasons.add(("rank/" if skills.get(q.skill) else "profession/") + str(q.skill))
            for other in ids(q.closedBy) - self.quests.keys():
                reasons.add(f"closedBy/{other}")
            for parent in ids(q.all) - done:
                reasons.update((f"all/{parent}", f"prerequisite/{parent}"))
            if q.any != "-" and not ids(q.any) & done:
                reasons.add("any")
                if len(ids(q.any)) == 1:
                    reasons.add("prerequisite/" + q.any)
            for primer in guards[i] - done:
                reasons.add(("protect/" if primer in self.quests else "externalGuard/") + str(primer))
            if reason not in reasons:
                unexplained[i] = reason
        require(not unexplained, f"unexplained exclusions {unexplained}")
        self.results[profile] = results
        self.events.extend(events)
        self.summary.append(dict(profile=profile, total=len(results), credited=len(done), held=len(results)-len(done),
                                 level=level, events=len(events), peakLog=peak, extraXP=extra, travelSeconds=seconds,
                                 cityReturns=max(0, arrivals[self.city]-1), shared=shared,
                                 **{name: visits[k] for k, name in AREAS.items()},
                                 missed=len(missed), unexplained=len(unexplained)))


def write_reports(audit, folder):
    folder.mkdir(parents=True, exist_ok=True)

    def save(name, lines):
        (folder / (name + ".tsv")).write_text("\n".join(lines) + "\n", encoding="ascii")

    save("summary", [tsv(*audit.summary[0]), *(tsv(*r.values()) for r in audit.summary)])
    save("events", [tsv("step", *EVENT, "xp"), *audit.events])
    coverage = [tsv("quest", *Quest._fields, "externalPrimers", *audit.results)]
    for i, q in sorted(audit.quests.items()):
        guards = ",".join(f"{p}/{mask}" for p, mask in audit.guards[i]) or "-"
        coverage.append(tsv(i, *("-" if v is None else v for v in q), guards, *(results[i] for results in audit.results.values())))
    save("coverage", coverage)

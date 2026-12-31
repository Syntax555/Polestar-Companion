"""Offline worldwide audit. Reports only, never runtime inputs."""
from collections import Counter, defaultdict
import csv
from dataclasses import dataclass
from zipfile import ZipFile

from . import clusters, graph_audit, instances, inventory, ledger, starts
from .catalogs import require
from .cycles import invalid_cycles
from .graph import Snapshot
from .regional import tsv

DOCS = inventory.REPORT.parent
# The simulated history only. No credit from guides, eligibility or account flags.
EVENTS = "a7a88ae417fa6ab48765d47bfde2305c030f678946a8c78dd3d418c74b788f34"


def table(path):
    with path.open(encoding="ascii", newline="") as stream:
        yield from csv.DictReader(stream, delimiter="\t")


def listing(values):
    return ",".join(map(str, sorted(values))) or "-"


def save(path, header, rows):
    with path.open("x", encoding="ascii") as output:
        print(tsv(*header.split()), file=output)
        for row in rows:
            print(tsv(*row), file=output)


@dataclass(frozen=True)
class Profile:
    name: str
    race: starts.Start
    cls: int
    level: int
    skills: dict
    events: tuple = ()
    season: str = "-"
    points: str = "-"

    @property
    def credits(self):
        return {q for _, action, q in self.events if action == "turnin"}

    def fields(self):
        return (self.name, self.race.side, starts.FACTIONS[self.race.side], self.race.race,
                starts.CLASSES[self.cls].upper(), self.race.bit, 1 << (self.cls - 1), self.level,
                listing(f"{k}/{v}" for k, v in self.skills.items()), listing(self.credits), self.season, self.points)


def profiles(directory):
    path = directory / "events.tsv"
    require(inventory.digest(path) == EVENTS, "Phase 31 trace digest changed")
    logs = defaultdict(list)
    for row in table(path):
        if row["action"] in ("accept", "turnin"):
            logs[row["profile"]].append((int(row["step"]), row["action"], int(row["quest"])))
    result = []
    summaries = table(DOCS / "starts.tsv")
    for row, (s, cls, _, case, skills, change) in zip(summaries, starts.scenarios(), strict=True):
        name = f"{s.side}-{s.race}-{starts.CLASSES[cls]}-{case}"
        require(row["profile"] == name, "profile mismatch")
        if change:
            _, old, new, rank = change
            skills = {**skills, new: rank}
            del skills[old]
        profile = Profile(name, s, cls, int(row["level"]), skills, tuple(logs.pop(name)))
        require(len(profile.credits) == int(row["credited"]) and
                (not change or change[0] in profile.credits), "history mismatch")
        result.append(profile)
    require(not logs, "unexpected profile")
    for race in ("Human", "Orc"):
        s, = [s for s in starts.STARTS if s.race == race]
        prefix = f"{s.side}-{race}-Warrior-"
        result.append(Profile(prefix + "fresh", s, 1, 1, {}))
        # Two independent boundary observations. Other factions and holidays stay unknown.
        for case, season, points in (("below", "0", "1499"), ("threshold", "1", "1500")):
            result.append(Profile(prefix + case, s, 1, 60, {185: 50}, season=season, points=points))
    return result


def world_id(zone, frames):
    worlds = {frames[key] for key in (("live", zone), ("era", zone)) if key in frames}
    # Zero is a valid world ID. UI map zero is an unassigned bucket.
    return next(iter(worlds)) if zone and len(worlds) == 1 else "unknown"


def instance_notes(evidence):
    """Preserve historical and negative links without adding journal memberships."""
    notes = {f"{key}/removedGate" for key in evidence.get("removedGate", ())}
    notes.update(f"{edit['key']}/journalExclusion" for edit in evidence.get("journalEdit", ()) if edit.get("exclude"))
    for gate in evidence.get("gateGoal", ()):
        label = "sourceGateClosed" if gate.get("open") is False else "sourceGate"
        notes.add(f"{gate['key']}/{label}")
    return listing(notes)


def unresolved(row):
    """The first-match split from Inventory.supplementary plus every supporting channel."""
    evidence = row.get("evidence", {})
    reason = ("removed" if "removedByForge" in row["indicators"] else
              "newQuest" if "newQuest" in evidence else "observed" if "observed" in evidence else "other")
    refs = {f"{predicate}/{origin}" for predicate, origin in row.get("incoming", ())}
    require(evidence or refs or row.get("dungeons"), f"unexplained ID {row['id']}")
    return row["id"], reason, listing(evidence), listing(refs), instance_notes(evidence)


def disputed(c, db):
    return bool(c and db) and (
        any(c.get(k) != db.get(k) for k in ("side", "classes", "races", "minLevel", "zone", "skill"))
        or any(sorted(c.get(k, [])) != sorted(db.get(k, [])) for k in ("all", "any", "closedBy")))


def tags(row):
    """Overlapping content and uncertainty markers. Never infer absence from an omitted field."""
    sources = row["sources"]
    c, db, f = (sources.get(k, {}) for k in ("codex", "questdb", "forge"))
    result = set(row["indicators"])
    if c.get("kind"):
        result.add("kind/" + c["kind"])
    for field in ("acceptGate", "rewardGate", "repeatable", "classes", "skill", "races"):
        if c.get(field):
            result.add(field)
    if f.get("repeatable"):
        result.add("forgeRepeat")
    if c.get("rep") or f.get("rep"):
        result.add("repEffect")
    if c.get("rep") or f.get("rep") or c.get("acceptGate") or c.get("rewardGate"):
        result.add("reputation")
    if db.get("holiday") or c.get("kind") == "event":
        result.add("eventOrHoliday")
    if any(v.get("exclude") for v in row.get("evidence", {}).get("journalEdit", ())):
        result.add("journalExclusion")
    if c.get("skill") and not c.get("rank"):
        result.add("unknownRank")
    if c and not c.get("minLevel"):
        result.add("unknownMinimum")
    if disputed(c, db):
        result.add("readerDispute")
    if c.get("parent") in f.get("all", ()) or set(c.get("activePre", ())).intersection(f.get("all", ())):
        result.add("windowConflict")
    return result


def catalog(index, frames, out):
    links, places, missing = defaultdict(set), [], []
    for key, site in sorted({**index.instances, **index.extras}.items()):
        if site["coverage"] == "guideOnly":
            places.append((key, site["kind"], "?", "guideOnly", "?", "?", "?"))
            continue
        for q, records in index.links[key].items():
            for record in records:
                links[q].add((site["kind"], key, record["role"]))
        for q in site["otherWork"]:
            links[q].add((site["kind"], key, "otherWork"))
        for q in site["entryRequired"]:
            links[q].add((site["kind"], key, "enterFirst"))
        places.append((key, site["kind"], site["map"], "journal", len(site["pages"]),
                       len(index.links[key]), len(site["otherWork"])))
    require(links.keys() <= index.rows.keys(), "unaccounted instance ID")
    save(out / "instances.tsv", "instance kind map evidence pages journalIDs otherWork", places)
    zones, worlds, labels = Counter(), Counter(), Counter()
    quests = []
    for i, row in sorted(index.rows.items()):
        zone, source, different = ledger.home(row)
        world = world_id(zone, frames)
        zones[zone, world] += 1
        worlds[str(world)] += 1
        markers = tags(row)
        if different:
            markers.add("differentZone")
        for kind, _, role in links[i]:
            markers.add(kind + ("Work" if role in ("otherWork", "enterFirst") else "Journal"))
            if role == "page":
                markers.add(kind + "Page")
        labels.update(markers)
        if not row["sources"]:
            missing.append(unresolved(row))
        c = row["sources"].get("codex", {})
        db = row["sources"].get("questdb", {})
        effects = {pair[0] for s in row["sources"].values() for pair in s.get("rep", ())}
        quests.append((i, zone, source, world, listing(row["sources"]), listing(markers),
                       listing(f"{key}/{role}" for _, key, role in links[i]), instance_notes(row.get("evidence", {})),
                       db.get("holiday", "-"),
                       c.get("acceptGate", ["-"])[0], c.get("rewardGate", ["-"])[0], listing(effects),
                       listing(field for field, values in row.get("differences", {}).items() if values.get("different"))))
    save(out / "quests.tsv", "quest zone assignment world catalogs tags instances instanceNotes holiday acceptRep rewardRep effects disagreements", quests)
    save(out / "zones.tsv", "zone world ids", ((z, w, n) for (z, w), n in sorted(zones.items())))
    save(out / "unresolved.tsv", "quest basis evidence incoming instanceNotes", missing)
    return dict(ids=len(quests), zones=len(zones), worlds=worlds, tags=labels, unresolved=len(missing))


def warnings(graph, out):
    """Review both actions on every ID. Preserve uncertain alternatives and indirect risks."""
    fresh = Snapshot()
    rows, impacts, risks = [], [], defaultdict(lambda: defaultdict(set))
    for q in sorted(graph.ids):
        for action in ("accept", "turnIn"):
            preview = graph.preview(q, action, fresh)
            require(preview.decision == "hold", f"unsupported action {q}")
            for risk in preview.risks:
                require(risk.uncertain, f"unexpected permanent evidence {q}")
                risks[q, action][risk.quest].add(risk.reason)
            if preview.downstream:
                impacts.append((q, action, listing(preview.downstream)))
            for target, reasons in sorted(risks.get((q, action), {}).items()):
                rows.append((q, action, target, listing(reasons)))
    save(out / "downstream.tsv", "origin action possibleDependents", impacts)
    save(out / "risks.tsv", "origin action threatened reasons", rows)
    return risks


def review_trace(profile, risks, excluded):
    """Check opportunities *before* each action. A later credit cannot clear an earlier warning."""
    done, active = set(), set()
    for step, action, q in profile.events:
        require(action in ("accept", "turnin"), "unexpected action")
        require((q in active) == (action == "turnin"), f"unpaired action {profile.name}/{step}")
        name = "turnIn" if action == "turnin" else "accept"
        for target, reasons in sorted(risks.get((q, name), {}).items()):
            # Each turn-in follows a pickup. Count only new hazards at delivery.
            earlier = risks.get((q, "accept"), {}).get(target, set()) if name == "turnIn" else set()
            relevant = reasons - earlier
            if relevant:
                result = "creditedEarlier" if target in done else "identity" if target in excluded else "review"
                yield profile.name, step, name, q, target, listing(relevant), result
        if name == "turnIn":
            active.remove(q)
            done.add(q)
        else:
            active.add(q)
    require(not active, f"nonempty log {profile.name}")


def source_cycles(rows, source):
    """Check each reading alone. A missing alternative may still break a cycle."""
    groups = {}
    for q, row in rows.items():
        record = row["sources"].get(source, {})
        clauses = [(p,) for p in (*record.get("all", ()), *record.get("activePre", ()))]
        if "parent" in record:
            clauses.append((record["parent"],))
        if "any" in record:
            clauses.append(tuple(record["any"]))
        groups[q] = tuple(clauses)
    return invalid_cycles(groups)


def extra_holds(profile, sources):
    """Check conflicting identity masks separately from the two-reader ledger."""
    for name, q in sorted(sources.items()):
        if (q.get("side") in ("A", "H") and q["side"] != profile.race.side or
                q.get("races") and not q["races"] & profile.race.bit or
                q.get("classes") and not q["classes"] & (1 << (profile.cls - 1))):
            yield name
    # Reporting scope is a review signal only. Never infer a giver's coordinates.
    c = sources.get("codex", {})
    if profile.race.race != "Skyborne" and {c.get("logMap"), c.get("zone")} & {2521, 2665}:
        yield "island"


def witness(row, profile, sources, done):
    """Require a decisive reason supported by the catalog and this profile."""
    q = int(row["quest"])
    current, reason = row["current"], row["reason"]
    cause, _, raw = reason.partition("/")
    key = int(raw) if raw else None
    c, db = (sources.get(k, {}) for k in ("codex", "questdb"))
    if current == "completed":
        return reason == "flag" and q in done
    if current == "ineligible":
        if cause == "race":
            return c.get("races") == db.get("races") and c.get("races") and not c["races"] & profile.race.bit
        if cause == "class":
            return c.get("classes") == db.get("classes") and c.get("classes") and not c["classes"] & (1 << (profile.cls-1))
        return reason == "faction" and c.get("side") == db.get("side") and c.get("side") in ("A", "H") and c["side"] != profile.race.side
    if current == "deferred":
        if cause == "profession":
            return key == c.get("skill") and key not in profile.skills
        return reason == "holiday/10" and db.get("holiday") == 10 and profile.season == "0"
    if current == "locked":
        if cause == "held":
            return key in c.get("activePre", ()) or key == c.get("parent")
        if cause == "level":
            return key == c.get("minLevel") and key > profile.level
        if cause == "rank":
            return key == c.get("skill") and 0 < profile.skills.get(key, 0) < c["rank"]
        if cause == "all":
            return key in c.get("all", ()) and key not in done
        if cause == "any":
            return c.get("any") and done.isdisjoint(c["any"])
        if reason == "reputation/589" and profile.points != "-":
            gate = c["acceptGate"]
            return gate[0] == 589 and (4, int(profile.points)) < (gate[1], gate[2] if len(gate) > 2 else 0)
    if current == "unknown":
        if reason == "unresolved":
            return not sources
        if reason == "dispute":
            return disputed(c, db)
        if cause == "holiday":
            return key == db.get("holiday") and (key != 10 or profile.season == "-")
        if cause == "reputation":
            return key == c["acceptGate"][0] and (key != 589 or profile.points == "-")
        if reason == "recurrence":
            return bool(c) and "repeatable" not in c
        return reason == "coverage" and c.get("repeatable") is True
    return False


def reconcile(rows, profiles, outcomes, risks, out):
    """Consume exactly one ordered reader result per profile and inventory ID."""
    homes = {q: ledger.home(row)[0] for q, row in rows.items()}
    disputes = {q for q, row in rows.items() if "readerDispute" in tags(row)}
    blockers = {q: set(row["sources"].get("codex", {}).get("closedBy", ())) for q, row in rows.items()}
    choices = {q: str(min((b for b in group if q in blockers[b]), default="-")) for q, group in blockers.items()}
    summary, history, reviews = [], [], []
    totals, buckets, lifetime = Counter(), Counter(), Counter()
    verified = set()
    for profile in profiles:
        done, excluded = profile.credits, set()
        states, counts = Counter(), Counter()
        grey = unknown = 0
        for q in sorted(rows):
            r = next(outcomes, None)
            label = f"{profile.name}/{q}"
            require(r and r["profile"] == profile.name and int(r["quest"]) == q, f"missing or misplaced {label}")
            sources = rows[q]["sources"]
            reasons = r["reasons"].split(",")
            valid = (r["reason"] in reasons and "coverage" in reasons and
                     ("dispute" in reasons) == (q in disputes) and witness(r, profile, sources, done))
            require(valid, f"unexplained {label} {r['reason']}")
            state, bucket = r["current"], r["bucket"]
            require(int(r["zone"]) == homes[q], f"wrong map {label}")
            require(r["ever"] == ("1" if q in done else "0" if sources else "?"), f"credit {label}")
            require(r["repeatable"] == ("1" if sources.get("codex", {}).get("repeatable") else "?"),
                    f"recurrence {label}")
            expected = "completed" if q in done else "ineligible" if state == "ineligible" else "unknown"
            lifetime_reason = r["lifetimeReason"]
            if expected == "unknown":
                supported = lifetime_reason in reasons and witness(
                    {"quest": q, "current": "unknown", "reason": lifetime_reason}, profile, sources, done)
            else:
                supported = lifetime_reason == ("credit" if q in done else r["reason"])
            require(r["lifetime"] == expected and supported,
                    f"lifetime {label}")
            if state == "ineligible":
                excluded.add(q)
            else:
                extra = listing(extra_holds(profile, sources))
                if extra != "-":
                    require(q not in done, f"conflicting credit {label}")
                    reviews.append((profile.name, q, extra))
            require(r["choice"] == choices[q], f"choice {label}")
            closed = blockers[q] & done
            require(closed == {int(x.split("/")[1]) for x in reasons if x.startswith("closedBy/")}, f"closure {label}")
            expected = ("ineligible" if q in excluded else "repeatable" if r["repeatable"] == "1"
                        else "exclusive" if closed or choices[q] != "-" else "unknown")
            require(bucket == expected, f"bucket {label}")
            if not sources:
                require(state == "unknown" and r["reason"] == "unresolved", f"missing evidence {label}")
                unknown += 1
            states[state] += 1
            counts[bucket] += 1
            lifetime[r["lifetime"]] += 1
            grey += r["grey"] == "1"
        require(states["completed"] == len(done), f"history {profile.name}")
        verified.update(done)
        totals.update(states)
        buckets.update(counts)
        exposures = list(review_trace(profile, risks, excluded))
        history.extend(exposures)
        summary.append((profile.name, profile.level, profile.fields()[8], profile.season, profile.points,
                        sum(states.values()), states["completed"], states["ineligible"], states["locked"],
                        states["deferred"], states["unknown"], unknown, counts["repeatable"], counts["exclusive"],
                        counts["unknown"], grey, sum(row[-1] == "review" for row in exposures)))
    require(next(outcomes, None) is None, "unexpected profile or ID")
    save(out / "profiles.tsv", "profile level skills holiday10 points589 ids completed ineligible locked deferred "
         "unknown unresolved repeatBucket exclusiveBucket unknownBucket grey windowReview", summary)
    save(out / "exposures.tsv", "profile step action origin threatened reasons outcome", history)
    save(out / "holds.tsv", "profile quest additionalChecks", reviews)
    return dict(profiles=len(profiles), outcomes=sum(totals.values()), current=totals, lifetime=lifetime, buckets=buckets,
                distinctCredits=len(verified), exposure=Counter(r[-1] for r in history), additionalChecks=len(reviews))


def audit(root, directory, profiles, out):
    graph, links = graph_audit.load(directory)
    risks = warnings(graph, out)
    index = instances.load(root, directory)
    require(index.rows.keys() == graph.ids, "scope differs")
    cycles = {name: source_cycles(index.rows, name) for name in inventory.SOURCES}
    cycles["consensus"] = graph.cycles
    require(not any(cycles.values()), f"review structural deadlocks {cycles}")
    with ZipFile(root / "Polestar-0.5.1.zip") as archive:
        frames = clusters.regions(archive, root / "polestar")
    result = catalog(index, frames, out)
    result.update(reconcile(index.rows, profiles, table(out / "outcomes.tsv"), risks, out))
    # Reconciliation fails above on the first missing ID or unsupported reason.
    result.update(sourceLinks=links, cycles=cycles, unexplained=0, personalCompletion=None,
                  risks={action: sum(len(v) for (_, a), v in risks.items() if a == action)
                         for action in ("accept", "turnIn")})
    return result

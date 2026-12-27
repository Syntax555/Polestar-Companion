"""Replay the private Phase 05 ledger through the graph. Reports only, never gameplay."""
import argparse
from collections import Counter
from dataclasses import replace
import json
from pathlib import Path

from . import inventory, model as m
from .catalogs import ARCHIVE, RELEASE, require
from .graph import Graph, Snapshot

# Compare omissions only in readers that actually encode the predicate.
PREDICATES = {
    "questdb": {"all", "any", "closedBy", "doneBy"},
    "codex": {"all", "any", "closedBy", "parent", "activePre"},
    "forge": {"all", "any", "breadcrumb_all", "breadcrumb_any"},
}


def assertions(quest, records, sources):
    predicates = {k for name, row in records.items() for k in PREDICATES[name] if k in row}
    for name, row in records.items():
        def fact(subject, field, value, path, transform="identity"):
            locator = f"master.jsonl#{quest.id}/sources/{name}/{path}"
            proof = m.Evidence(sources[name], locator, transform, "reported", "catalog")
            return m.Fact(subject, field, value, proof)

        for predicate in sorted(predicates & PREDICATES[name]):
            members = m.Unknown("absent")
            if predicate in row:
                ids = [row[predicate]] if predicate == "parent" else row[predicate]
                members = tuple(map(m.Quest, ids))
            yield fact(m.Requirement(quest, predicate), "members", members, predicate, "group by predicate")
        for field in ("classes", "races", "side", "repeatable", "minLevel"):
            if field in row:
                yield fact(quest, field, row[field], field)
        if "zone" in row:
            yield fact(quest, "zone", m.UiMap(row["zone"]), "zone", "UI map reference")
        if "skill" in row:
            gate = m.Gate(quest, "skill", row["skill"])
            # QuestDB stores only the line. Never turn its absent rank into a competing zero.
            if name == "codex" or "skill" not in records.get("codex", {}):
                yield fact(gate, "minimum", row.get("rank", m.Unknown("absent")), "rank")
        if "acceptGate" in row:
            faction, standing, *points = row["acceptGate"]
            gate = m.Gate(quest, "reputation", faction)
            yield fact(gate, "minimum", standing, "acceptGate/1")
            if points:
                yield fact(gate, "points", points[0], "acceptGate/2")
        if "holiday" in row:
            yield fact(m.Gate(quest, "holiday", row["holiday"]), "required", True, "holiday")
        if "requiredSpell" in row:
            yield fact(m.Gate(quest, "requiredSpell", row["requiredSpell"]), "required", True, "requiredSpell")
        for i, spell in enumerate(row.get("excludedSpells", ())):
            yield fact(m.Gate(quest, "excludedSpell", spell), "required", True, f"excludedSpells/{i}")


def load(directory):
    report = json.loads(inventory.REPORT.read_bytes())
    path = directory / "master.jsonl"
    require(inventory.digest(path) == report["sha256"]["master.jsonl"], "ledger digest changed")
    sources = {}
    for name in inventory.SOURCES:
        meta = report[name]
        sources[name] = m.Source(f"Polestar {name}", RELEASE if name == "forge" else ARCHIVE,
                                 meta["clientBuild"], str(meta["schemaVersion" if name == "forge" else "schema"]),
                                 "review-only")
    known, unresolved, facts = set(), set(), []
    providers = {source: name for name, source in sources.items()}
    links = Counter()
    with path.open(encoding="utf-8") as stream:
        for line in stream:
            row = json.loads(line)
            quest = m.Quest(row["id"])
            (known if row["sources"] else unresolved).add(quest)
            for fact in assertions(quest, row["sources"], sources):
                facts.append(fact)
                if isinstance(fact.subject, m.Gate):
                    known.add(fact.subject)
                if isinstance(fact.value, m.UiMap):
                    known.add(fact.value)
                if isinstance(fact.subject, m.Requirement) and isinstance(fact.value, tuple):
                    name = providers[fact.evidence.source]
                    links[f"{name}.{fact.subject.predicate}"] += len(fact.value)
    expected = {key: n for key, n in report["references"].items() if key.split(".")[0] in PREDICATES}
    require(links == expected, "relationship loss")
    graph = Graph(m.Catalog(frozenset(known), frozenset(unresolved)), facts)
    require(len(graph.ids) == report["ledgerRows"], "quest loss")
    return graph, sum(links.values())


def verify(graph):
    # Independent reference checks on the reviewed release.
    require(28 in graph.followups[27] and (graph.zone(27), graph.zone(28)) == (1412, 1450), "cross-zone")
    before = Snapshot(active={27: False, 28: False}, completed={27: False, 28: False},
                      level=16, race_bit=32, class_bit=1024, side="H")
    after = replace(before, completed={27: True, 28: False})
    old, new = graph.changes(before, after)[28]
    require(old.blocked == ("any/1",) and not new.blocked and new.unknown == ("coverage",),
            "cross-zone status or certainty changed")
    # Compare indexed invalidation against full reevaluation across every primary
    # and unresolved ID, including character, world and quest observations.
    changed = replace(after, level=60, completed={27: True, 28: False, 287: True},
                      active={533: True, 555: True, 95111: True}, skills={185: 50},
                      holidays={10: False}, reputation={589: (4, 1500)})
    for left, right in ((before, after), (after, changed)):
        expected = {}
        for q in graph.ids:
            previous, current = graph.evaluate(q, left), graph.evaluate(q, right)
            if previous != current:
                expected[q] = previous, current
        require(graph.changes(left, right) == expected, "incomplete reverse index")
    require(4604 in graph.reverse[2955] and 2955 not in graph.known, "dangling member")
    require(86752 in graph.reverse[86746], "disputed prerequisite")
    require(95042 in graph.reverse[95111] and 95042 not in graph.followups.get(95111, ()), "proxy")
    require(2842 in graph.reverse[2841] and "all/1" in graph.evaluate(2842, Snapshot()).unknown,
            "disputed completion versus active window")
    for action, origin, target, reason in (("accept", 555, 7321, "exclusive"),
                                           ("accept", 7321, 555, "exclusive"),
                                           ("accept", 287, 282, "closedBy"),
                                           ("accept", 5, 163, "breadcrumb"),
                                           ("turnIn", 533, 535, "parent"),
                                           ("turnIn", 2841, 2842, "activePre")):
        result = graph.preview(origin, action, Snapshot())
        require(result.decision == "hold" and any(r.quest == target and r.reason == reason for r in result.risks),
                f"lost warning for {origin}")
    require(all(r.quest != 287 for r in graph.preview(282, "accept", Snapshot()).risks), "reversed exclusion")
    require(graph.evaluate(16, Snapshot()).repeatable is True, "repeatability")
    for q, key in ((90, "skill/185"), (172, "holiday/10"), (5201, "reputation/589")):
        require(key in graph.evaluate(q, Snapshot()).unknown, f"missing gate {key}")
    closures, crumbs = set(), set()
    for finding in graph.findings:
        for fact in finding.facts:
            subject = fact.subject
            if not isinstance(subject, m.Requirement) or not isinstance(fact.value, tuple):
                continue
            if subject.predicate == "closedBy":
                require(len(fact.value) <= 12, "review runtime lookup limit")
                closures.update((subject.quest.id, member.id) for member in fact.value)
            elif subject.predicate in ("breadcrumb_all", "breadcrumb_any"):
                crumbs.update((member.id, subject.quest.id) for member in fact.value)
    mutual = sum((b, a) in closures for a, b in closures)
    require((len(closures), mutual, len(crumbs), len(crumbs - closures)) == (2366, 2028, 232, 13),
            "review closure and breadcrumb coverage")
    require(not graph.cycles, "review structural cycles")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--quest", type=int)
    args = parser.parse_args()
    graph, count = load(args.directory)
    verify(graph)
    print(f"PASS: {len(graph.ids)} quests, {len(graph.known)} primary, {count} source links, "
          f"{len(graph.cycles)} structural cycles")
    if args.quest is not None:
        print("Offline evidence only. No character or server status is assumed.")
        print("Follow-ups", graph.followups.get(args.quest, ()))
        for action in ("accept", "turnIn"):
            print(action, graph.preview(args.quest, action, Snapshot()))

"""Replay Phase 07 in memory against both pinned Polestar revisions and the private ledgers."""
from collections import Counter
import json
from pathlib import Path
import sys
from zipfile import ZipFile

from verify_upstreams import ARCHIVE, NEXT, RELEASE, source
from tools import catalogs, inventory, model as m
from tools.catalogs import require


def entity(kind, number):
    return m.Item(number) if kind == "item" else m.Actor(kind, number)


def registry(root, quests, entities):
    known, unresolved = set(), set()
    for row in quests:
        quest = m.Quest(row["id"])
        (known if row["sources"] else unresolved).add(quest)
        for record in row["sources"].values():
            known.update(m.Objective(quest, o.get("n", n))
                         for n, o in enumerate(record.get("objectives", []), 1))
    for row in entities:
        (known if row["sources"] else unresolved).add(entity(row["kind"], row["id"]))
    archive = root / "Polestar-0.5.1.zip"
    require(inventory.digest(archive) == ARCHIVE, "archive digest")
    with ZipFile(archive) as z:
        instances = catalogs.codex([z.read("Polestar_Codex/Instances1.lua").decode()], "instance")
    known.update(m.Instance(key) for key in instances)
    raw = source(root / "polestar", RELEASE, "forever-db/data/ui_map.jsonl")
    known.update(m.UiMap(json.loads(line)["ui_map"]) for line in raw.splitlines())
    return m.Catalog(frozenset(known), frozenset(unresolved))


def assertions(row, sources):
    quest = m.Quest(row["id"])
    path = f"master.jsonl#{quest.id}"
    yield m.Fact(m.Availability(quest), "serverDisabled", m.Unknown(row["serverDisabled"]),
                 m.Evidence(sources["ledger"], path + "/serverDisabled", "retain unknown", "unknown", "catalog"))
    instances = {m.Instance(d["key"]) for d in row.get("dungeons", []) if d["role"] == "page"}
    if instances:
        yield m.Fact(quest, "instances", tuple(instances),
                     m.Evidence(sources["journal"], path + "/dungeons", "distinct pages", "reported", "catalog"))
    groups = set(inventory.LINKS) | {"parent"}
    present = {
        k for record in row["sources"].values() for k in record if k in groups}
    for name, record in row["sources"].items():
        def evidence(key, transform="identity"):
            return m.Evidence(sources[name], f"{path}/sources/{name}/{key}", transform, "reported", "catalog")

        for key in ("start", "end"):
            if key in record:
                refs = tuple(entity(*pair) for pair in record[key])
                yield m.Fact(quest, key, refs, evidence(key, "typed endpoints"))
        for key in present:
            if key not in record:
                members = m.Unknown("absent")
            else:
                ids = [record[key]] if key == "parent" else record[key]
                members = tuple(map(m.Quest, ids))
            yield m.Fact(m.Requirement(quest, key), "members", members, evidence(key, "group by predicate"))
        for n, obj in enumerate(record.get("objectives", []), 1):
            subject = m.Objective(quest, obj.get("n", n))
            prefix = f"objectives/{n-1}"
            kind = obj["kind"]
            target = obj.get("id", m.Unknown("absent"))
            if kind == "event":
                target = m.Event(target)
            elif "id" in obj:
                target = entity(catalogs.ENTITIES[kind], target)
            yield m.Fact(subject, "goal", m.Goal(kind, target), evidence(prefix, "typed target"))
            if "count" in obj:
                yield m.Fact(subject, "count", obj["count"], evidence(prefix + "/count"))
            if "point" in obj:
                yield m.Fact(subject, "point", m.Location.from_percent(*obj["point"]),
                             evidence(prefix + "/point", "UI percent to fraction"))


def proposals(repo):
    """Compare only the nine field edits reviewed in Phase 06, never publish their content."""
    path = "forever-db/corrections/quests.json"
    old, new = (json.loads(source(repo, rev, path)) for rev in (RELEASE, NEXT))
    revision = m.Source("Polestar corrections", NEXT, None, "corrections/quests", "review-only")
    for key in sorted(old.keys() | new.keys()):
        if old.get(key) == new.get(key):
            continue
        row = new[key]
        refs = row["source"]
        refs = refs if isinstance(refs, list) else [refs]
        require(refs and all(r["kind"] and r["ref"].strip() for r in refs), "no correction evidence")
        if key == "84377":
            field = "end/npc"
            value = tuple(m.Actor("npc", i) for i in row["set"]["end"]["npc"])
            require(value == (m.Actor("npc", 332),) and not row["set"]["end"]["object"], "revised hand-in")
        else:
            index = 1 if key == "92679" else 0
            field = f"objectives/{index}/optional"
            require("optional" not in old[key]["set"]["objectives"][index], "baseline changed")
            value = row["set"]["objectives"][index]["optional"]
            require(value is True, "optional marker")
        proof = m.Evidence(revision, f"{path}#/{key}/set/{field}", "retain proposed change",
                           "reported", "correction")
        yield int(key), (field, value, proof)


def verify(root, directory):
    report = json.loads(inventory.REPORT.read_bytes())

    def read(name):
        path = directory / name
        require(inventory.digest(path) == report["sha256"][name], name)
        with path.open() as stream:
            return [json.loads(line) for line in stream]

    quests = read("master.jsonl")
    catalog = registry(root, quests, read("entities.jsonl"))
    edits = dict(proposals(root / "polestar"))
    require(edits.keys() == {84377, 92679, 95998, 96101, *range(96604, 96609)}, "correction scope")
    sources = {
        "ledger": m.Source("Phase 05", report["sha256"]["master.jsonl"], None, "1", "review-only"),
        "journal": m.Source("Polestar journal", ARCHIVE, None, "3", "review-only"),
    }
    for name in inventory.SOURCES:
        meta = report[name]
        sources[name] = m.Source(f"Polestar {name}", RELEASE if name == "forge" else ARCHIVE,
                                 meta["clientBuild"], str(meta["schemaVersion" if name == "forge" else "schema"]),
                                 "review-only")
    cases = {
        4604: (m.Requirement(m.Quest(4604), "any"), "members", "conflict"),
        86752: (m.Requirement(m.Quest(86752), "all"), "members", "incomplete"),
        9264: (m.Objective(m.Quest(9264), 2), "goal", "conflict"),
    }
    counts, missing, verified = Counter(), set(), set()
    for row in quests:
        q = m.Quest(row["id"])
        facts, corrections = list(assertions(row, sources)), []
        if q.id in edits:
            path, value, proof = edits[q.id]
            if path == "end/npc":
                original = next(f for f in facts if f.field == "end" and f.evidence.source == sources["codex"])
            else:
                objective = m.Objective(q, int(path.split("/")[1]) + 1)
                baseline = m.Source("Polestar corrections", RELEASE, None, "corrections/quests", "review-only")
                original = m.Fact(objective, "optional", m.Unknown("absent"),
                                  m.Evidence(baseline, proof.locator, "field absent", "unknown", "catalog"))
                facts.append(original)
            proposed = m.Fact(original.subject, original.field, value, proof)
            corrections.append(m.Correction(original, proposed, "upstream revision awaiting build review"))
        findings = m.review(catalog, facts, corrections)
        for result in findings:
            missing.update(result.unresolved)
            counts["proposals"] += len(result.corrections)
            if result.corrections:
                require(result.state == ("conflict" if q.id == 84377 else "incomplete"), "proposal promotion")
        counts.update(f.field for f in facts)
        if q.id in cases:
            subject, field, state = cases[q.id]
            actual, = [f for f in findings if (f.facts[0].subject, f.facts[0].field) == (subject, field)]
            require(actual.state == state, f"wrong comparison {q.id}")
            require(m.canonical(findings) == m.canonical(m.review(catalog, reversed(facts))), "order dependence")
            verified.add(q.id)
    require(verified == cases.keys(), "missing comparison")
    require(missing == catalog.unresolved and len(missing) == 396 + 16, "lost unresolved ID")
    require((counts["serverDisabled"], counts["goal"], counts["point"], counts["instances"],
             counts["proposals"]) == (6593, 18348, 2811, 820, 9), "model replay coverage")
    print(f"PASS: {len(missing)} unresolved IDs retained, {dict(sorted(counts.items()))}")


if __name__ == "__main__":
    verify(Path(sys.argv[1]), Path(sys.argv[2]))

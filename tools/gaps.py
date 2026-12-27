"""Check the Phase 06 decision register and optionally replay the private Phase 05 ledgers."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path

from .catalogs import require
from .inventory import REPORT, digest

REGISTER = REPORT.parent / "research" / "gaps.md"
HEADER = "| Scope | Fields | Classification | Decision | ForeverDB | Evidence and limits |"
CLASSES = {"existing accessor", "derivable", "native API", "licensed open source",
           "manual correction", "ForeverDB candidate", "unresolved"}


def decisions(document):
    """Expand grouped Markdown rows. Each scoped field must have exactly one decision."""
    fields = {}
    active = False
    for line in document.splitlines():
        if line == HEADER:
            active = True
        elif not line:
            active = False
        elif active and not line.startswith("|---"):
            require(line.startswith("|") and line.endswith("|"), "malformed decision row")
            scope, names, origin, action, provider, reason = (s.strip() for s in line[1:-1].split("|"))
            require(scope and names and origin in CLASSES and reason, "incomplete decision")
            require(action in {"USE", "DEFER", "OMIT"}, "unknown decision")
            require(provider == "OMIT", "unapproved ForeverDB access")
            if origin in {"unresolved", "ForeverDB candidate", "native API"}:
                require(action != "USE", "unverified source")
            for name in names.split():
                key = scope, name
                require(key not in fields, f"duplicate decision {key}")
                fields[key] = origin, action
    candidates = {key for key, (origin, _) in fields.items() if origin == "ForeverDB candidate"}
    require(candidates == {("ledger", "serverDisabled")}, "candidate scope changed")
    return fields


def check_fields(fields, scope, expected):
    actual = {name for group, name in fields if group == scope}
    require(actual == set(expected), f"review {scope} fields {sorted(actual ^ set(expected))}")


def check_register(document, report):
    fields = decisions(document)
    counts = report["fieldCoverage"].values()
    check_fields(fields, "quest", {"searchListed", "unresolvedEntities"}.union(
        *(v["withField"] for v in counts)))
    check_fields(fields, "objective", set().union(*(v["objectiveFields"] for v in counts)))
    check_fields(fields, "evidence", report["evidenceRows"])
    check_fields(fields, "gap", report["gaps"])
    for name in report["gaps"]:
        require(fields["gap", name][1] == "DEFER", f"unsupported {name}")
    for name in ("availability", "serverDisabled"):
        require(report[name] == "unknown" and fields.get(("ledger", name), (None, None))[1] == "DEFER",
                f"unsupported {name}")
    return fields


def candidate(row):
    """A trusted sighting remaining after primary, removal and new-list evidence."""
    evidence = row.get("evidence", {})
    return (not row["sources"] and "newQuest" not in evidence
            and not any(edit.get("remove") for edit in evidence.get("correction", []))
            and evidence.get("observed") == ["trusted"])


def measure(quests, entities, fields):
    """Aggregate unresolved evidence, never turn an absent record into a server flag."""
    missing = Counter()
    candidates = set()
    unmatched = {(row["kind"], row["id"]) for row in entities if not row["sources"]}
    check_fields(fields, "entity", {k for row in entities for source in row["sources"].values() for k in source})
    check_fields(fields, "ledger", {k for row in quests for k in row})
    check_fields(fields, "journal", {k for row in quests for link in row.get("dungeons", []) for k in link})
    uses = defaultdict(set)
    for row in quests:
        require(row["serverDisabled"] == row["availability"] == "unknown", "unexpected server state")
        catalogs = row["sources"]
        if not catalogs:
            missing["primary"] += 1
            if candidate(row):
                candidates.add(row["id"])
            continue
        for key in ("start", "end", "objectives"):
            if not any(key in source for source in catalogs.values()):
                missing[key] += 1
        for source, record in catalogs.items():
            for role, kind, n in record.get("unresolvedEntities", []):
                if (kind, n) in unmatched:
                    uses[kind, n].add((source, role, row["id"]))
    require(uses.keys() == unmatched, "unaccounted target")
    require(all((source, role) == ("forge", "objective")
                for refs in uses.values() for source, role, _ in refs), "review missing target roles")
    missing.update(kind for kind, _ in unmatched)
    missing["affectedQuests"] = len({qid for refs in uses.values() for _, _, qid in refs})
    return missing, candidates


def replay(directory, report, fields):
    def read(name):
        path = directory / name
        require(digest(path) == report["sha256"][name], f"unexpected {name} digest")
        with path.open(encoding="utf-8") as stream:
            return [json.loads(line) for line in stream]

    missing, candidates = measure(read("master.jsonl"), read("entities.jsonl"), fields)
    require(missing == {"primary": 396, "start": 235, "end": 245, "objectives": 2237,
                        "npc": 15, "item": 1, "affectedQuests": 15}, "review gap counts")
    require(candidates == {7741, 96601, 100360, 100361}, "review documentation scope")
    print(f"Missing evidence {dict(missing)}, {len(candidates)} residual sightings")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", nargs="?", type=Path, help="local Phase 05 ledger directory")
    args = parser.parse_args()
    try:
        coverage = json.loads(REPORT.read_bytes())
        register = check_register(REGISTER.read_text(encoding="utf-8"), coverage)
        if args.directory:
            replay(args.directory, coverage, register)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"Gap verification failed. {error}\n")
    print(f"{len(register)} field decisions {dict(Counter(action for _, action in register.values()))}")

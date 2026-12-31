"""Reconcile reporting maps against the pinned Phase 05 inventory. No player data."""
import argparse
from collections import Counter
import json
from pathlib import Path

from . import inventory
from .catalogs import positive, require

REPORT = inventory.REPORT.with_name("ledger-coverage.md")


def home(row):
    codex = row["sources"].get("codex", {})
    questdb = row["sources"].get("questdb", {})
    log_map = codex.get("logMap")
    maps = {positive(record["zone"]) for record in (codex, questdb) if "zone" in record}
    if log_map is not None:
        zone, source = positive(log_map), "log"
    elif len(maps) == 1:
        zone, source = next(iter(maps)), "fallback"
    else:
        zone, source = 0, "unassigned"
    return zone, source, bool(log_map and maps and maps != {log_map})


def attribute(rows):
    counts, ids = Counter(), set()
    for row in rows:
        key = positive(row["id"])
        require(key not in ids, "duplicate quest ID")
        ids.add(key)
        zone, source, different = home(row)
        counts[zone, source] += 1
        counts[zone, "total"] += 1
        counts[zone, "unresolved"] += not row["sources"]
        counts[zone, "different"] += different
        counts[zone, "repeat"] += row["sources"].get("codex", {}).get("repeatable") is True
    return ids, counts


def report(directory):
    source = directory / "master.jsonl"
    proof = json.loads(inventory.REPORT.read_bytes())
    require(inventory.digest(source) == proof["sha256"]["master.jsonl"], "ledger digest changed")
    with source.open(encoding="utf-8") as stream:
        ids, counts = attribute(map(json.loads, stream))
    require(len(ids) == proof["ledgerRows"], "unbalanced ledger")
    lines = [
        "# Quest coverage by reporting map", "",
        "Each ID belongs to one UI map or the unassigned row. The three assignment columns sum to IDs. "
        "Different map, unresolved and Codex repeat flags are overlapping annotations. A different map means "
        "the log map took priority over another reported zone. These are catalog counts. "
        "See the [denominator and limitations](decisions/011-ledger.md).", "",
        "Rebuild with `python3 -B -m tools.ledger generated/phase05` from the [pinned inventory](research/inventory.md).",
        "", "| UI map | IDs | Log | Fallback | Unassigned | Different map | Unresolved | Repeat flag |",
        "|---|---:|---:|---:|---:|---:|---:|---:|",
    ]
    columns = ("total", "log", "fallback", "unassigned", "different", "unresolved", "repeat")
    totals = Counter()
    for zone in sorted({z for z, _ in counts}):
        row = {k: counts[zone, k] for k in columns}
        require(row["total"] == row["log"] + row["fallback"] + row["unassigned"], "zone imbalance")
        totals.update(row)
        values = " | ".join(str(row[k]) for k in columns)
        lines.append(f"| {zone or 'Unassigned'} | {values} |")
    require(totals["total"] == len(ids), "double counting")
    lines.append("| **Total** | " + " | ".join(str(totals[k]) for k in columns) + " |")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    print(report(args.directory), end="")

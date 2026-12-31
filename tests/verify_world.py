"""Run the worldwide audit from local pinned inputs, in both packaged manifests."""
import argparse
from collections import Counter
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import verify_inventory
import verify_runtime
from tools import addon, inventory, world
from tools.catalogs import require


def readers(root, directory, profiles, out):
    with tempfile.TemporaryDirectory() as work:
        temp = Path(work)
        verify_runtime.prepare(root, directory, temp)
        (temp / "profiles.tsv").write_text("".join(world.tsv(*p.fields()) + "\n" for p in profiles), encoding="ascii")
        for toc in addon.TOCS:
            subprocess.run(["lua5.1", "tests/runtime_replay.lua", work, toc, "world"],
                           cwd=addon.ROOT, check=True, timeout=300)
            for name in ("outcomes.tsv", "fairness.tsv"):
                src, dst = temp / name, out / name
                if dst.exists():
                    require(inventory.digest(src) == inventory.digest(dst), f"{toc} differs on {name}")
                else:
                    shutil.copyfile(src, dst)
                src.unlink()


def verify(out, report):
    require((report["ids"], report["profiles"], report["outcomes"]) == (6593, 76, 501068), "denominator")
    for group in ("current", "lifetime", "buckets"):
        require(sum(report[group].values()) == report["outcomes"], f"unbalanced {group}")
    require(report["current"]["completed"] == report["lifetime"]["completed"] == 3677 and
            report["distinctCredits"] == 448 and not report["buckets"].get("goal"), "credit or goal drift")
    require(report["risks"] == {"accept": 2379, "turnIn": 2423} and report["sourceLinks"] == 18025, "lost guards")
    require(report["exposure"] == {"identity": 1, "creditedEarlier": 163, "review": 55}, "exposure split")
    cases = Counter((int(r["origin"]), int(r["threatened"])) for r in world.table(out / "exposures.tsv")
                    if r["outcome"] == "review")
    require(cases == {(310, 403): 12, (310, 308): 12, (812, 813): 17, (409, 410): 7, (409, 431): 7},
            "review changed turn-in windows")
    require(report["worlds"] == {"0": 2868, "1": 2655, "2991": 152, "30": 86, "489": 63, "529": 60,
                                 "2997": 28, "unknown": 681}, "world coverage")
    expected = dict(dungeonPage=538, raidPage=282, dungeonJournal=901, raidJournal=361, reputation=2992,
                    acceptGate=293, rewardGate=410, eventOrHoliday=351, holidayFiltered=342, omittedFromSearch=140,
                    unseen=67, journalExclusion=6, readerDispute=80, windowConflict=35, repeatable=906)
    require(expected.items() <= report["tags"].items(), "content coverage")
    unknown = {int(r["quest"]): r for r in world.table(out / "unresolved.tsv")}
    require(len(unknown) == report["unresolved"] == 396 and unknown[2955]["incoming"] == "codex.any/4604",
            "unresolved IDs")
    # Keep prior credit across a skill replacement. A satisfied gate alone
    # cannot prove availability, and a missing record has no known history.
    checks = {
        ("A-Human-Warrior-changed", "91751"): ("completed", "flag", "profession/393"),
        ("H-Orc-Warrior-changed", "96873"): ("completed", "flag", "profession/333"),
        ("A-Human-Warrior-below", "5201"): ("locked", "reputation/589", "coverage"),
        ("A-Human-Warrior-threshold", "5201"): ("unknown", "coverage", "coverage"),
        ("H-Orc-Warrior-below", "172"): ("deferred", "holiday/10", "coverage"),
        ("H-Orc-Warrior-threshold", "172"): ("unknown", "recurrence", "coverage"),
        ("A-Human-Warrior-native", "2955"): ("unknown", "unresolved", "history"),
    }
    for row in world.table(out / "outcomes.tsv"):
        key = row["profile"], row["quest"]
        if key in checks:
            current, reason, marker = checks.pop(key)
            require((row["current"], row["reason"]) == (current, reason) and marker in row["reasons"].split(","),
                    f"review {key}")
    require(not checks, "missing profile checks")
    fair, = world.table(out / "fairness.tsv")
    require(fair == dict(count="6593", ticks="6597", last="6596", peak="17"), "service bound changed")
    print("PASS 76 profiles, 501068 classifications, both manifests, zero unexplained exclusions")


def run(root, directory, history, out):
    verify_inventory.verify(root, directory)
    profiles = world.profiles(history)
    readers(root, directory, profiles, out)
    report = world.audit(root, directory, profiles, out)
    verify(out, report)
    report["sha256"] = {p.name: inventory.digest(p) for p in out.glob("*.tsv")}
    (out / "worldwide.json").write_text(json.dumps(report, sort_keys=True, indent=2) + "\n", encoding="ascii")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("upstream", type=Path)
    parser.add_argument("inventory", type=Path)
    parser.add_argument("history", type=Path, help="directory with the Phase 31 events.tsv")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    require(not args.out.exists(), "choose a fresh output directory")
    args.out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.out.parent) as tmp:
        result = Path(tmp) / "reports"
        result.mkdir()
        run(args.upstream, args.inventory, args.history, result)
        for file in ("worldwide.json", "profiles.tsv", "unresolved.tsv", "zones.tsv", "instances.tsv"):
            require((result / file).read_bytes() == (world.DOCS / "world" / file).read_bytes(), f"drift in {file}")
        result.rename(args.out)


if __name__ == "__main__":
    main()

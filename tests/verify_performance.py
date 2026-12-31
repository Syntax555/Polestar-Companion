"""Profile the packaged addon against simulated client calls and pinned local packs."""
import argparse
from collections import defaultdict
import math
from pathlib import Path
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import verify_inventory
import verify_runtime
from tools import addon, inventory
from tools.catalogs import require

ROUNDS = 3
# Number per process (negative denotes a minimum), original target, regression
# limit. One-off heap and structural checks use the maximum, CPU uses p95.
# Keep the 1 ms goal visible for heavy slices, separately from the alarm.
SPECS = {
    "load": (25, None, 100),
    "login": (25, 1, 1),
    "idle": (4, 0, 0),
    "routine": (400, 1, 1),
    "dispatch": (100, 1, 5),
    "burst": (100, 1, 5),
    "disabled": (100, 1, 5),
    "lookup1": (-97, 1, 8),
    "lookup8": (-97, 1, 8),
    "localSlice": (-200, 1, 8),
    "localCPU": (200, 100, 100),
    "localFrames": (200, 6, 17),
    "local60": (200, 100, 100),
    "ranking": (131, 1, 8),
    "rebuild": (2, None, None),
    "scan6197": (-194, 1, 10),
    "scan6593": (-207, 1, 10),
    "paint6197": (775, 1, 1),
    "paint6593": (825, 1, 1),
    "materials": (-70, 1, 15),
    "queued": (1, 1, 1),
    "queueKiB": (1, None, 32),
    "idleKiB": (1, None, 1024),
    "openKiB6197": (1, None, 3072),
    "openKiB6593": (1, None, 3072),
    "releasedKiB6197": (1, None, None),
    "releasedKiB6593": (1, None, None),
    "plannerKiB": (1, 15360, 15360),
    "rankingKiB": (1, 15360, 15360),
    "growthKiB": (1, None, 512),
    "residualKiB": (1, None, 512),
}


def samples(lines):
    result = defaultdict(list)
    for line in lines:
        if line.startswith("PC33\t"):
            _, name, raw = line.split("\t")
            value = float(raw)
            require(name in SPECS and math.isfinite(value) and value >= 0, "invalid sample " + name)
            result[name].append(value)
    require(result.keys() == SPECS.keys(), f"missing metrics {SPECS.keys() - result.keys()}")
    for name, (count, _, _) in SPECS.items():
        n = len(result[name])
        require(n == count if count > 0 else n >= -count, f"sample count {name} {n}")
    frames = result["localFrames"]
    require(all(v.is_integer() and 1 <= v <= 17 for v in frames) and sum(frames) == len(result["localSlice"]),
            "lost local slice")
    require(result["queued"] == [1], "lost or duplicated timer")
    return result


def summarize(name, values):
    _, target, limit = SPECS[name]
    ordered = sorted(values)
    n = len(ordered)
    p50, p95, worst = (ordered[math.ceil(n * q / 100) - 1] for q in (50, 95, 100))
    unit = ("KiB" if "KiB" in name else "count" if name in ("localFrames", "queued")
            else "model_ms" if name == "local60" else "cpu_ms")
    rule = "max" if unit in ("KiB", "count") or name == "idle" else "p95"
    check = worst if rule == "max" else p95
    exceed = sum(v > target for v in values) if target is not None else "-"
    status = ("report" if limit is None else "fail" if check > limit else
              "review" if target is not None and check > target else "pass")
    return (unit, n, p50, p95, worst, target if target is not None else "-", exceed,
            rule, limit if limit is not None else "-", status)


def record(out, groups):
    failures = []
    with (out / "summary.tsv").open("x", encoding="ascii") as summary:
        print("manifest\tmetric\tunit\tn\tp50\tp95\tworst\ttarget\toverTarget\trule\tlimit\tresult", file=summary)
        for toc in addon.TOCS:
            for name in SPECS:
                row = summarize(name, groups[toc, name])
                print(toc, name, *row, sep="\t", file=summary)
                if row[-1] == "fail":
                    failures.append(f"{toc}/{name}")
    require(not failures, "regressions in " + ", ".join(failures))


def run(root, directory, out):
    require(sys.platform.startswith("linux"), "the CPU baseline requires Linux os.clock semantics")
    require(not out.exists(), "choose a fresh output directory")
    verify_inventory.verify(root, directory)
    groups = defaultdict(list)
    with tempfile.TemporaryDirectory() as work:
        temp = Path(work)
        verify_runtime.prepare(root, directory, temp)
        out.mkdir(parents=True)
        with (out / "samples.tsv").open("x", encoding="ascii") as raw:
            print("manifest\tround\tmetric\tindex\tvalue", file=raw)
            for i in range(1, ROUNDS + 1):
                for toc in addon.TOCS:
                    inputs = (["tests/performance.lua", temp / addon.NAME, toc],
                              ["tests/runtime_replay.lua", temp, toc, "performance"])
                    lines = []
                    for args in inputs:
                        result = subprocess.run(["lua5.1", *args], cwd=addon.ROOT, check=True,
                                                stdout=subprocess.PIPE, text=True, timeout=300)
                        lines.extend(result.stdout.splitlines())
                    for name, values in samples(lines).items():
                        groups[toc, name].extend(values)
                        for index, value in enumerate(values, 1):
                            print(toc, i, name, index, value, sep="\t", file=raw)
                    print(f"{toc} round {i} collected", flush=True)
    record(out, groups)
    print("PASS both manifests, all rounds. Review tails in", out / "summary.tsv")
    print("Samples SHA-256", inventory.digest(out / "samples.tsv"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("upstream", type=Path)
    parser.add_argument("inventory", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    run(args.upstream, args.inventory, args.out)

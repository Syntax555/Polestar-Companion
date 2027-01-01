"""Summarize alpha_bench.lua TSV files using nearest-rank CPU percentiles."""
from collections import defaultdict
import math
from pathlib import Path
import sys


def report(path):
    groups = defaultdict(list)
    for line in path.read_text(encoding="ascii").splitlines():
        toc, metric, value = line.split("\t")
        if toc != path.stem or toc not in ("standard", "camelot"):
            raise ValueError(f"manifest must match file name: {path}")
        groups[metric].append(float(value))
    groups["callback"] = groups["scheduled"] + groups["delivering"]
    if len(groups["callback"]) != groups["callbacks"][0]:
        raise ValueError("callback totals disagree")
    for metric, samples in sorted(groups.items()):
        samples.sort()
        n = len(samples)
        timed = metric in {"start", "first", "index", "scheduled", "delivering", "burst102", "callback"}
        unit = "count"
        if timed or metric == "callbackCPU":
            unit = "cpu_ms"
        elif metric == "retained" or metric.endswith("KiB"):
            unit = "KiB"
        print(path.stem, metric, unit, n, samples[math.ceil(0.5*n)-1],
              samples[math.ceil(0.95*n)-1], samples[-1],
              sum(v > 0.75 for v in samples) if timed else "-", sep="\t")


if __name__ == "__main__":
    print("manifest\tmetric\tunit\tn\tp50\tp95\tmax\tabove075")
    for name in ("standard", "camelot"):
        report(Path(sys.argv[1]) / (name + ".tsv"))

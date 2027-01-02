"""Report paired Linux CPU samples. No game files or player identifiers."""
from collections import defaultdict
from math import ceil, isfinite
from pathlib import Path
import sys


def add(rows, name, value):
    number = float(value)
    if not isfinite(number) or (number < 0 and not name.endswith("KiB")):
        raise ValueError(f"invalid sample for {name}")
    rows[name].append(number)


def summarize(base):
    print("workload\tphase\tmanifest\tmetric\tunit\tn\tp50\tp95\tmax\tsum\tgt075\tgt8")
    for group in ("mixed", "worker"):
        for tag in (("parent", "candidate") if group == "mixed" else ("candidate",)):
            for manifest in ("standard", "camelot"):
                rows = defaultdict(list)
                if group == "mixed":
                    for i in range(1, 4):
                        stream = (base / f"{tag}-{i}.tsv").read_text(encoding="ascii")
                        for line in stream.splitlines():
                            phase, toc, name, value = line.split("\t")
                            if phase != tag or toc not in ("standard", "camelot"):
                                raise ValueError("unexpected mixed workload")
                            if toc == manifest:
                                add(rows, name, value)
                    expected = dict(load=75, login=75, initial=3, progress=300, mixedDispatch=150,
                                    mixedComplete=150, combatHold=75, restart=300, restartKiB=30)
                else:
                    for line in (base / f"{manifest}.tsv").read_text(encoding="ascii").splitlines():
                        toc, name, value = line.split("\t")
                        if toc != manifest:
                            raise ValueError("unexpected worker manifest")
                        add(rows, name, value)
                    rows["callback"] = rows["scheduled"] + rows["delivering"]
                    expected = dict(first=100, index=100, burst102=100, cancelled=1, retained=62)
                for name, count in expected.items():
                    if len(rows[name]) != count:
                        raise ValueError(f"missing samples for {name}")
                if len(rows["callback"]) != sum(rows["callbacks"]):
                    raise ValueError("callback totals disagree")
                for name, samples in sorted(rows.items()):
                    samples.sort()
                    n = len(samples)
                    unit = "cpu_ms"
                    if name in {"frames", "entryReads", "callbacks", "cancelled", "internalOver", "over"}:
                        unit = "count"
                    elif name.endswith("KiB") or name == "retained":
                        unit = "KiB"
                    timed = unit == "cpu_ms" and name not in ("callbackCPU", "totalCPU")
                    print(group, "37A" if tag == "parent" else "37B", manifest, name, unit, n,
                          samples[ceil(n/2)-1], samples[ceil(n*0.95)-1], samples[-1],
                          round(sum(samples), 3) if unit != "KiB" else "-",
                          sum(v > 0.75 for v in samples) if timed else "-",
                          sum(v > 8 for v in samples) if timed else "-", sep="\t")


if __name__ == "__main__":
    summarize(Path(sys.argv[1]))

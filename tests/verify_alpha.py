"""Verify the worker fixture and private diagnostic archive with the pinned release readers."""
import argparse
import csv
import json
from io import BytesIO
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import verify_runtime
from tools import addon
from tools.catalogs import require


def expectations(directory, temp):
    # prepare() checked the master and release hashes before loading any Lua.
    with (directory / "master.jsonl").open(encoding="utf-8") as source:
        rows = {r["id"]: r["sources"] for r in map(json.loads, source)
                if r["id"] in (7, 12, 151, 183, 783, 909, 2955)}
    require(not rows[2955], "unresolved control gained a record")
    require(rows[183]["codex"]["choices"] == [61, 79], "manual reward choices changed")
    require(rows[909]["codex"]["races"] != rows[909]["questdb"]["races"], "race dispute resolved")
    require([o["kind"] for o in rows[12]["codex"]["objectives"]] == ["kill", "kill"]
            and rows[151]["codex"]["objectives"][0]["kind"] == "item", "objective controls changed")

    # Phase 31 supplies arrival controls only. It starts at 179 in Dun Morogh.
    # The worker fixture separately simulates an observed offer for 183 there.
    with (addon.ROOT / "docs/starts.tsv").open(encoding="utf-8") as source:
        starts = {r["profile"]: (int(r["map"]), int(r["first"]))
                  for r in csv.DictReader(source, delimiter="\t")}
    for race, native, alternate in (("Human", (1429, 783), (1426, 179)), ("Dwarf", (1426, 179), (1429, 783))):
        require(starts[f"A-{race}-Warrior-native"] == native and
                starts[f"A-{race}-Warrior-alternate"] == alternate, f"{race} arrival control")

    with (temp / "alpha.tsv").open("w", encoding="ascii") as output:
        for q, before, speaker in ((7, 783, 197), (183, None, 714)):
            require(rows[q].keys() == {"codex", "forge", "questdb"}, f"catalogs for {q}")
            codex = rows[q]["codex"]
            zone = starts["A-Human-Warrior-" + ("native" if q == 7 else "alternate")][0]
            target, = codex["objectives"]
            require(codex["logMap"] == zone and target["point"][0] == zone, f"map for {q}")
            for name, row in rows[q].items():
                label = f"{name} quest {q}"
                require(row["side"] == "A" and row["races"] == 4294967373 and row["minLevel"] == 1
                        and not row.get("classes"), label + " identity")
                blockers = ("all", "closedBy", "doneBy", "parent", "activePre", "timeLimit",
                            "holiday", "skill", "repeatable")
                require(row.get("any", []) == ([before] if before else [])
                        and not any(row.get(k) for k in blockers), label + " gates")
                require(row["start"] == row["end"] == [["npc", speaker]], label + " endpoints")
                if before:
                    prior = rows[before][name]
                    require(prior["end"] == row["start"] and prior["minLevel"] == 1, label + " handoff")
                if name != "forge":
                    require(row["zone"] == zone, label + " zone")
                obj, = row["objectives"]
                require((obj["kind"], obj["id"], obj["count"]) == ("kill", target["id"], target["count"]),
                        label + " target")
            print(q, zone, codex["logArea"], before or 0, target["id"], target["count"], sep="\t", file=output)


def verify(root, directory, candidate=None):
    with tempfile.TemporaryDirectory() as work:
        temp = Path(work)
        verify_runtime.prepare(root, directory, temp)
        expectations(directory, temp)
        if candidate is None:
            data = addon.package(field=True)
        else:
            from tools import preview
            data = preview.verify(candidate)
        with ZipFile(BytesIO(data)) as archive:
            archive.extractall(temp / "field")
        for toc in addon.TOCS:
            subprocess.run(["lua5.1", "tests/runtime_replay.lua", temp / addon.NAME, toc, "alpha", work],
                           cwd=addon.ROOT, check=True, timeout=300)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("upstream", type=Path)
    parser.add_argument("phase05", type=Path)
    parser.add_argument("--preview", type=Path, help="replay the verified private preview as the diagnostic ZIP")
    args = parser.parse_args()
    verify(args.upstream, args.phase05, args.preview)

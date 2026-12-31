"""Replay the released QuestDB and the packaged companion. All game calls are simulated."""
import hashlib
from io import BytesIO
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, catalogs, ledger, runtime_index as ri
from tools.catalogs import require


def expectations(z, temp):
    # Independent of the ledger transformation and compiler. Keep QuestDB-only terms intact.
    host = catalogs.questdb(z.read("Polestar_QuestDB/Quests.lua").decode(), "quests")
    codex = catalogs.codex([z.read(f"Polestar_Codex/Quests{i}.lua").decode() for i in (1, 2)], "quest")
    require(host.keys() == codex.keys() and len(host) == 6197, "primary ID coverage")
    refs, uses = [], {}
    with (temp / "quests.tsv").open("w", encoding="ascii") as output:
        for q in sorted(host):
            term = catalogs.questdb_quest(host[q])
            for slot, obj in enumerate(term.get("objectives", []), 1):
                if obj["kind"] == "item":
                    uses.setdefault(obj["id"], []).append(f"{q}/objective/{slot}/{obj.get('count') or 0}")
            for kind, item in term.get("start", []):
                if kind == "item":
                    uses.setdefault(item, []).append(f"{q}/starter/0/0")
            for item in term.get("handsOver", []):
                uses.setdefault(item, []).append(f"{q}/provided/0/0")
            other = catalogs.codex_quest(*codex[q])
            values = [",".join(map(str, sorted(term.get(k, [])))) for k in ("any", "all", "closedBy", "doneBy")]
            print(q, *values, sep="\t", file=output)
            for tag, key in enumerate(("any", "all", "parent", "activePre"), 1):
                group = other.get(key, [])
                for member in [group] if isinstance(group, int) else group:
                    if member not in term.get(key, []):
                        refs.append((member, q, tag))
    require(len(uses) == 4157, "reverse item coverage")
    with (temp / "uses.tsv").open("w", encoding="ascii") as output:
        for item, links in sorted(uses.items()):
            print(item, ",".join(links), file=output)
    require(len(refs) == 78 and len({r[0] for r in refs}) == 57, "changed delta")
    with (temp / "expected.tsv").open("w", encoding="ascii") as output:
        for row in sorted(refs):
            print(*row, sep="\t", file=output)


def ledger_rows(directory, temp):
    """Derive independent zone, gate and disagreement checks from the hashed inventory."""
    require(ledger.REPORT.read_bytes() == ledger.report(directory).encode(), "stale zone counts")
    seen = set()
    targets = {28: ("object", 15885), 55: ("use", 7297), 151: ("item", 1528),
               287: ("kill", 1123), 1090: ("talk", 4276)}
    with (directory / "master.jsonl").open(encoding="utf-8") as source, (
            temp / "ledger.tsv").open("w", encoding="ascii") as output:
        for row in map(json.loads, source):
            key = row["id"]
            require(key not in seen, "duplicate ledger ID")
            seen.add(key)
            c, q = (row["sources"].get(name, {}) for name in ("codex", "questdb"))
            if key in targets:
                kind, target = targets.pop(key)
                require(c and q and c.get("objectives"), f"missing action fixture {key}")
                first = c["objectives"][0]
                matches = (target in first.get("use", []) if kind == "use" else
                           (first.get("kind"), first.get("id")) == (kind, target))
                require(matches, f"changed action fixture {key}")
                if key in (151, 287, 1090):
                    count = {151: 8, 287: 5, 1090: 1}[key]
                    require(set(row["sources"]) == {"codex", "forge", "questdb"}, f"catalogs for {key}")
                    for source_row in row["sources"].values():
                        obj = source_row["objectives"][0]
                        require((obj["kind"], obj["id"], obj["count"]) == (kind, target, count),
                                f"changed guide objective {key}")
            disputed = any(c.get(k) != q.get(k) for k in ("side", "classes", "races", "minLevel", "zone", "skill"))
            disputed |= any(sorted(c.get(k, [])) != sorted(q.get(k, [])) for k in ("all", "any", "closedBy"))
            starts = q.get("start", [])
            items = sorted(i for kind, i in starts if kind == "item")
            item_only = bool(items) and len(items) == len(starts)
            print(key, int(bool(c)), c.get("logMap") or c.get("zone", 0), int(disputed),
                  int(c.get("repeatable", False)), c.get("skill", 0), c.get("rank", 0),
                  q.get("holiday", 0), c.get("acceptGate", [0])[0], q.get("timeLimit", 0),
                  int(item_only), len(items), *items, file=output)
    require(len(seen) == 6593, "missing ledger IDs")
    require(not targets, "missing action targets")


def prepare(root, directory, temp):
    """Mount only checked release inputs and a freshly built companion for a local replay."""
    manifest, local = ri.build(root, directory)
    require(ri.MANIFEST.read_bytes() == ri.render(manifest).encode(), "stale runtime manifest")
    first = addon.package()
    require(first == addon.package(), "non-deterministic package")
    print(f"ZIP {len(first)} bytes, SHA-256 {hashlib.sha256(first).hexdigest()}", flush=True)
    with (directory / "master.jsonl").open(encoding="utf-8") as source:
        missing = [str(row["id"]) for row in map(json.loads, source) if "questdb" not in row["sources"]]
    require(len(missing) == 396 and "2955" in missing, "unresolved targets")
    (temp / "missing.txt").write_text("\n".join(missing) + "\n", encoding="ascii")
    with ZipFile(BytesIO(first)) as z:
        require(set(z.namelist()) == {f"{addon.NAME}/{n}" for n in addon.FILES}, "unexpected package entry")
        z.extractall(temp)
    for name, data in local.items():
        (temp / name).write_bytes(data)
    with ZipFile(root / "Polestar-0.5.1.zip") as z:
        expectations(z, temp)
        ledger_rows(directory, temp)
        for name in ("Polestar/Core/Names.lua", "Polestar/Lookup/Codex.lua", "Polestar_Codex/Meta.lua",
                     "Polestar_Codex/Quests1.lua", "Polestar_Codex/Quests2.lua", "Polestar/Core/Hooks.lua",
                     *(f"Polestar_Codex/Items{i}.lua" for i in range(1, 7))):
            z.extract(name, temp)
        for name in (*ri.CORE, ri.TOC, *("Polestar_QuestDB/" + f for f in ri.PACK)):
            data = z.read(name)
            require(ri.digest(data) == manifest["polestar"]["sha256"][name], "changed replay module")
            (temp / name).parent.mkdir(exist_ok=True, parents=True)
            (temp / name).write_bytes(data)


def verify(root, directory):
    with tempfile.TemporaryDirectory() as tmp:
        temp = Path(tmp)
        prepare(root, directory, temp)
        for toc in addon.TOCS:
            subprocess.run(["lua5.1", "tests/runtime_replay.lua", tmp, toc], cwd=addon.ROOT, check=True)
        subprocess.run(["lua5.1", "tests/character.lua", temp / addon.NAME, temp / "quests.tsv"],
                       cwd=addon.ROOT, check=True)


if __name__ == "__main__":
    verify(*map(Path, sys.argv[1:]))

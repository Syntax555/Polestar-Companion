"""Verify the offline roster, class introductions, observed branches and directional services."""
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, forge, inventory, starts
from tools.catalogs import ARCHIVE, require
from tools.regional import tsv


def roster(repo):
    core = forge.read(repo, "rust/crates/forge-core/src/races.rs").decode()
    kb = forge.read(repo, "rust/crates/forge-data/src/kb.rs").decode()
    require(dict(re.findall(r'ClassInfo \{ key: "(\w+)", file: "\w+", bit: (\d+)', core)) ==
            {name.lower(): str(1 << (i-1)) for i, name in starts.CLASSES.items()}, "class masks changed")
    races = set()
    for token, a, h in re.findall(r'RaceInfo \{ key: "\w+", file: "(\w+)", alliance: ([0-9 <]+), horde: ([0-9 <]+) }', core):
        for side, raw in (("A", a), ("H", h)):
            if raw != "0":
                bit = 1 << int(raw[5:]) if raw.startswith("1 << ") else int(raw)
                races.add((side, token, bit))
    require(races == {(s.side, s.race, s.bit) for s in starts.STARTS}, "race tokens or sides changed")
    matrix = kb.split("fn race_classes(b: u64)", 1)[1].split("\n}", 1)[0]
    groups = re.findall(r"^\s*(.+?) => &\[([0-9, ]+)\],", matrix, re.M)
    require(len(groups) == len(races) == 10, "roster size")
    # The fallback arm applies only to the sole remaining verified race bit.
    classes = {}
    for branch, values in groups:
        if branch == "_":
            bit, = {r[2] for r in races} - classes.keys()
        else:
            bit = 2 ** 32 if branch == "b if b == 1 << 32" else int(branch)
        classes[bit] = tuple(map(int, values.split(",")))
    require(classes == {s.bit: s.classes for s in starts.STARTS}, "playable classes changed")


def services(root):
    repo = root / "polestar"
    raw = forge.read(repo, "addon/Polestar/Nav/TravelData.lua")
    with ZipFile(root / "Polestar-0.5.1.zip") as archive:
        require(raw == archive.read("Polestar/Nav/TravelData.lua"), "transport drift")
    rows, counts = [], Counter()
    for row in raw.decode().splitlines():
        if not row.strip().startswith("{a="):
            continue
        match = re.search(r'id="(boat-|tram-|zeppelin-|airship-|portal-skyborne-stormwind)', row)
        if not match:
            continue
        kind = match[1].split("-")[0]
        a, b = [int(p.split(",")[4]) for p in row.split("b={")]
        side = {"1": "Alliance", "2": "Horde", "3": "both"}[re.search(r"faction=(\d)", row)[1]]
        if kind == "portal":
            require('race="Skyborne"' in row, "portal race")
            legs = [(a, b, re.search(r"seconds=([\d.]+)", row)[1], 0)]
        else:
            require(f'kind="{kind}"' in row, "service type")
            ab, ba, wa, wb = (int(re.search(key + r"=(\d+)", row)[1])
                              for key in ("ab", "ba", "waitA", "waitB"))
            legs = [(a, b, ab, wa), (b, a, ba, wb)]
            if 'id="zeppelin-orgrimmar-undercity"' in row:
                require(legs == [(1411, 1420, 131, 188), (1420, 1411, 105, 188)] and side == "Horde",
                        "Durotar and Tirisfal service changed")
            if kind == "airship":
                expected = {"Alliance": [(2521, 1416, 131, 189), (1416, 2521, 108, 189)],
                            "Horde": [(2521, 1412, 147, 170), (1412, 2521, 84, 170)]}
                require(legs == expected[side] and 'race=' not in row, "check Zephras departures")
        counts[kind] += len(legs)
        for start in starts.STARTS:
            faction = starts.FACTIONS[start.side]
            race = "Skyborne" if kind == "portal" else "-"
            ok = side in (faction, "both") and race in (start.race, "-")
            for origin, dest, ride, wait in legs:
                rows.append(tsv(faction, start.race, kind, origin, dest, ride, wait, side, race,
                                "feasible" if ok else "blocked"))
    require(counts == {"boat": 18, "tram": 2, "zeppelin": 6, "airship": 4, "portal": 1}, "direction count")
    with tempfile.TemporaryDirectory() as work:
        path = Path(work) / "services.tsv"
        path.write_text("\n".join(rows) + "\n", encoding="ascii")
        subprocess.run(["lua5.1", "tests/travel.lua", addon.SOURCE, "--services", path], cwd=addon.ROOT, check=True)
    print("Both manifests, 31 directed legs per start", Counter(r.split("\t")[-1] for r in rows))


def verify(root, directory, out):
    require(inventory.digest(root / "Polestar-0.5.1.zip") == ARCHIVE, "archive digest")
    master = directory / "master.jsonl"
    require(inventory.digest(master) == json.loads(inventory.REPORT.read_bytes())["sha256"]["master.jsonl"],
            "inventory digest")
    repo = root / "polestar"
    roster(repo)
    services(root)
    with master.open() as stream:
        data = {q["id"]: q["sources"] for q in map(json.loads, stream)}

    def table(name):
        with (out / f"{name}.tsv").open(encoding="ascii") as stream:
            yield from csv.DictReader(stream, delimiter="\t")

    results, steps = defaultdict(dict), defaultdict(list)
    for r in table("coverage"):
        i = int(r["quest"])
        require(i not in results[r["profile"]] and i in data, "duplicate or unknown ID")
        results[r["profile"]][i] = r["outcome"]
    for r in table("events"):
        steps[r["profile"]].append(r)
    credited = {i for result in results.values() for i, status in result.items() if status == "credited"}
    require(len(credited) == 448, "distinct credit count")
    missing = {i for i in credited if not data[i]["codex"].get("seen")}
    require(missing == {787, 2399, 3083, 3109}, "check observation gaps")
    for i in credited:
        sources = data[i]
        require(sources.keys() == {"codex", "questdb", "forge"}, f"missing source {i}")
        q = sources["codex"]
        require(q["xp"] == sources["forge"]["xp"], f"XP {i}")
        for other in (sources["forge"], sources["questdb"]):
            require(q["minLevel"] == other["minLevel"] and
                    all(sorted(q[k]) == sorted(other[k]) for k in ("start", "end")), f"gates or actors {i}")
    letters = set()
    for start in starts.STARTS:
        guide = starts.guide(repo, start)
        for cls in start.classes:
            name = f"{start.side}-{start.race}-{starts.CLASSES[cls]}-native"
            route = steps[name]
            require(route[0]["level"] == "1" and int(route[0]["quest"]) == guide[0], f"origin {name}")
            # Find the unique class introduction through guide membership and
            # catalog facts instead of manufacturing one from an ID range.
            candidates = []
            for i in set(guide):
                q = data[i]["codex"]
                if (q.get("classes") == 1 << (cls-1) and q.get("minLevel", 99) <= 2 and
                        q["level"] <= 2 and q.get("any") and not q.get("objectives")):
                    candidates.append(i)
            require(len(candidates) == 1, f"check introductions for {name}: {candidates}")
            letter, = candidates
            letters.add(letter)
            require(results[name][letter] == "credited", f"class introduction {letter}")
            for key in ("minLevel", "start", "end", "any"):
                require(all(s.get(key) == data[letter]["codex"].get(key) for s in data[letter].values()),
                        f"introduction {letter} {key}")
            if start.home == 1411:
                require(any(e["action"] == "accept" and e["quest"] == "787" and e["map"] == "1454"
                            for e in route), "Orgrimmar pickup")
                require([e["quest"] for e in route[:5]] == ["4641", "4641", "787", "787", "788"]
                        and route[4]["level"] == "1", "late or lost prerequisite")
    for start, cls, zone, case, skills, change in starts.scenarios():
        name = f"{start.side}-{start.race}-{starts.CLASSES[cls]}-{case}"
        done = {i for i, value in results[name].items() if value == "credited"}
        require(done and len(letters & done) == int(case != "alternate"), f"foreign letter {name}")
        require(all(int(e["map"]) in {zone, starts.alliance.CITIES.get(zone)} for e in steps[name]),
                f"unverified crossing {name}")
        expected_ids = {i for i, sources in data.items() if "codex" in sources and
                        zone in (sources["codex"].get("logMap"), sources["codex"].get("zone"))}
        require(results[name].keys() == expected_ids, f"coverage {name}")
        deliveries = [int(e["quest"]) for e in steps[name] if e["action"] == "turnin"]
        require(len(deliveries) == len(done) and set(deliveries) == done, f"delivery {name}")
        for i in done:
            for source, q in data[i].items():
                require(q["side"] in (start.side, "unspecified", "both") and
                        (not q.get("races") or q["races"] & start.bit) and
                        (not q.get("classes") or q["classes"] & (1 << (cls-1))),
                        f"identity {name} {i} {source}")
        earned = {i for i in done if data[i]["codex"].get("skill")}
        expected = {91751, 91753} if start.side == "A" else {96873, 96875}
        require(earned == (expected if skills else set()), f"skill delta {name}")
        if change:
            old, = [i for i in earned if data[i]["codex"]["skill"] == change[1]]
            new, = earned - {old}
            order = [(r["action"], int(r["quest"])) for r in steps[name]]
            require(order.index(("turnin", old)) < order.index(("accept", new)), "profession order")
    for name, ids in (("H-Scourge-Paladin-native", (363, 364, 90902, 91208, 91209, 91285, 91294, 91316, 91317, 95803, 98601)),
                      ("A-Dwarf-Shaman-native", (179, 98581, 94373)),
                      ("A-Skyborne-Mage-native", (92460, 92461, 92481, 93791, 93797))):
        require(all(results[name][i] == "credited" for i in ids), f"class chain {name}")
    require(results["H-Skyborne-Shaman-native"][92466] == "externalGuard/1516", "external choice")
    for i in (92467, 92468):
        require(results["H-Skyborne-Shaman-native"][i] == "disputedGate", f"extra alternative {i}")
    require(results["H-Orc-Warrior-native"][96874] == "unknownObjective/2", "out-of-region source")
    require(len(steps) == len(results) == 70 and len(letters) == 52, "profile count")
    require((out / "starts.tsv").read_bytes() == (addon.ROOT / "docs/starts.tsv").read_bytes(), "summary drift")
    print("PASS 10 starts, 56 introductions, 10 alternate arrivals, 4 profession comparisons")


if __name__ == "__main__":
    verify(*map(Path, sys.argv[1:]))

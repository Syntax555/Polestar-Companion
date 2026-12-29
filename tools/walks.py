"""Offline mine walks on the pinned Polestar 3D mesh, using its own Lua 5.1 harness."""
import argparse
from hashlib import sha256
from io import BytesIO
import json
from math import dist, isfinite
import os
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from . import forge
from .catalogs import ARCHIVE, require
from .model import Location

# Check the bytes of both executable inputs even if the local clone has replacement refs.
SCRIPTS = {
    "tools/lib/nav/eval/harness.lua": "ae03b04558a35f5575c912f8734ca1118bd37af3dc3d21bddcd4050514c732cb",
    "tests/lua/stub_encoding.lua": "ab4a106b1db0de3d7c0566ae0ecdc574c72bf618464b017b134c9741365c8366",
}

# Area, mouth line and (quest, goal line) in Polestar_Guides_Alliance/Guides.lua.
# Only goals with explicit heights can verify the destination floor.
WALKS = (
    (57, 21117, ((47, 21101), (60, 21100), (91775, 21109))),  # 91775 objective 2 only
    (57, 21117, ((62, 21099),)),
    (57, 21117, ((87, 21118),)),
    (54, 21293, ((91723, 21302),)),
)
# Separate world-space departures in Polestar_Nav/Nav/Chokepoints.lua.
CHOKES = {87: (98,), 91723: (83, 76)}


def _queries(archive):
    frames = archive.read("Polestar_Guides/MapFrames.lua").decode().splitlines()
    require(frames[3].strip() == "era = {", "unexpected guide frame")
    frame = re.fullmatch(r"\[1429\] = \{ c = 0, left = (.*), right = (.*), top = (.*), bottom = (.*) \},",
                         frames[21].strip())
    require(frame, "missing Elwynn frame")
    left, right, top, bottom = map(float, frame.groups())
    guide = archive.read("Polestar_Guides_Alliance/Guides.lua").decode().splitlines()
    chokes = archive.read("Polestar_Nav/Nav/Chokepoints.lua").decode().splitlines()

    def position(line, key, goal):
        row = guide[line - 1]
        point = re.search(r'map = 1429, x = ([\d.]+), y = ([\d.]+), (?:z = ([-\d.]+), )?f = "e"', row)
        require(key in row and point and bool(point[3]) == goal, f"unverified point at line {line}")
        value = (1429, "e", float(point[1]), float(point[2]))
        return value + (float(point[3]),) if goal else value

    def world(point):
        ui = Location.from_percent(*point[:4])
        # UnitPosition's first axis points north and the second west.
        return [top + (bottom - top) * ui.y, left + (right - left) * ui.x, point[4] if len(point) == 5 else None]

    for area, mouth, goals in WALKS:
        start = position(mouth, f"area = {area},", False)
        targets = {position(line, f"quest = {q},", True) for q, line in goals}
        require(len(targets) == 1, "shared objective positions differ")
        target = targets.pop()
        quest = goals[0][0]
        query = {"type": "route", "id": str(quest), "map": 0, "profile": "Alliance",
                 "style": "balanced", "from": world(start), "to": world(target)}
        yield area, goals, start, target, None, query
        for line in CHOKES.get(quest, ()):
            row = chokes[line - 1]
            point = re.search(r'wx = ([-\d.]+), wy = ([-\d.]+), z = ([-\d.]+),', row)
            require(point and 'kind = "cave"' in row and f"area = {area}," in row
                    and "zoneArea = 12" in row and chokes[6] == "PolestarNavChokepoints[0] = {",
                    f"unverified chokepoint at line {line}")
            origin = tuple(map(float, point.groups()))
            yield area, goals, origin, target, line, {**query, "id": f"{quest}-{line}", "from": origin}


def _files(archive):
    """Match tools/lib/nav/eval/run.js navFiles for the Eastern Kingdoms part."""
    for folder in ("Polestar_Nav", "Polestar_Nav_EK"):
        for line in archive.read(f"{folder}/{folder}.toc").decode().splitlines():
            if not line or line.startswith("#"):
                continue
            path = folder + "/" + line.replace("\\", "/")
            if path.endswith(".xml"):
                for script in re.findall(r'<Script file="([^"]+)"/>', archive.read(path).decode()):
                    yield "Polestar_Nav/Nav/" + script
            else:
                yield path


def verify(root: Path, *, exits=False):
    """Replay entrances and, on request, independent walks back to each mouth."""
    release = (root / "Polestar-0.5.1.zip").read_bytes()
    require(sha256(release).hexdigest() == ARCHIVE, "expected the pinned Polestar 0.5.1 ZIP")
    with TemporaryDirectory() as tmp:
        folder = Path(tmp)
        with ZipFile(BytesIO(release)) as archive:
            queries = list(_queries(archive))
            files = list(_files(archive))
            archive.extractall(folder, files)
        for path, digest in SCRIPTS.items():
            script = forge.read(root / "polestar", path)
            require(sha256(script).hexdigest() == digest, f"unexpected replay script {path}")
            (folder / Path(path).name).write_bytes(script)
        (folder / "files").write_text("\n".join(files) + "\n")
        inbound = _replay(folder, files, queries)
        if not exits:
            return inbound
        # A guide mouth lacks z. Ask specifically for the surface the mesh
        # chose on entry. Chokepoints have their own explicit world heights.
        returning = []
        for area, goals, mouth, target, line, query in queries:
            door = query["from"] if line else [*query["from"][:2], inbound[goals[0][0]]["start_z"]]
            route = {**query, "from": query["to"], "to": door}
            returning.append((area, goals, mouth, target, line, route))
        return _replay(folder, files, returning, outbound=True)


def _replay(folder, files, queries, outbound=False):
    (folder / "queries").write_text("".join(json.dumps(q) + "\n" for *_, q in queries))
    subprocess.run(["lua5.1", "harness.lua", "stub_encoding.lua", "files", "queries", "results"],
                   cwd=folder, env={"PATH": os.environ["PATH"]}, check=True, timeout=120)
    init, *rows = map(json.loads, (folder / "results").read_text().splitlines())
    require(init["type"] == "init" and init["files"] == len(files) and init["profiles"], "router load failed")
    metrics = {}
    for (area, goals, mouth, target, line, query), row in zip(queries, rows, strict=True):
        q = query["id"]
        require(row["type"] == "route" and row["id"] == query["id"] and row["ok"] and row["reached"] is None,
                f"quest {q} walk failed: {row.get('reason')}")
        points = row["pts"]
        require(row["endZones"] == [1429, 1429] and len(points) > 2
                and all(len(p) == 3 and all(map(isfinite, p)) for p in points), f"invalid walk for {q}")
        # The harness rounds coordinates to 0.001 yd. Polestar's underworld
        # cases (tools/lib/nav/eval/acceptance.json) allow a 6 yd floor offset.
        goal, door = (points[0], points[-1]) if outbound else (points[-1], points[0])
        objective = query["from" if outbound else "to"]
        entrance = query["to" if outbound else "from"]
        require(dist(goal[:2], objective[:2]) <= 0.001 and abs(goal[2] - objective[2]) <= 6,
                f"wrong objective or floor for {q}")
        offset = dist(door[:2], entrance[:2])
        shifted = offset > 0.001 or (entrance[2] is not None and abs(door[2] - entrance[2]) > 6)
        values = {"start": target if outbound else mouth, "start_z": points[0][2], "end_z": points[-1][2],
                  "yards": row["yards"], "points": len(points)}
        if line is not None:
            record = metrics[goals[0][0]]
            values["line"] = line
            if outbound:
                values["target"] = mouth
            # SnapPoly may shift either end of a nominally successful route.
            if shifted:
                record["rejected_chokepoints"].append({**values, "offset": round(offset, 3)})
                continue
        require(not shifted, f"wrong mouth or floor for {q}")
        chord = dist(points[0][:2], points[-1][:2])
        drawn = sum(dist(a[:2], b[:2]) for a, b in zip(points, points[1:]))
        require(isfinite(row["yards"]) and min(drawn, row["yards"]) > chord, f"expected a detour for {q}")
        if line is not None:
            record["chokepoints"].append(values)
        else:
            for quest, _ in goals:
                metrics[quest] = {"area": area, "target": mouth if outbound else target, **values}
                if quest in CHOKES:
                    metrics[quest].update(chokepoints=[], rejected_chokepoints=[])
    for quest, accepted, rejected in ((87, [], [98]), (91723, [83], [76])):
        require([r["line"] for r in metrics[quest]["chokepoints"]] == accepted
                and [r["line"] for r in metrics[quest]["rejected_chokepoints"]] == rejected,
                f"review changed chokepoint snaps for {quest}")
    return metrics


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--exits", action="store_true", help="route from mine goals to the reviewed mouths")
    args = parser.parse_args()
    print(json.dumps(verify(args.root, exits=args.exits), sort_keys=True))

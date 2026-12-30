"""Rebuild the regional projection and replay all characters in reversed quest order."""
import csv
from itertools import groupby
from pathlib import Path
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, alliance
from tools.catalogs import require
from tools.regional import Audit, write_reports


def verify(root, directory, output):
    region = alliance.Region(root, directory)
    require(len(region.ids) == 607 and len(region.journal) == 16, "scope changed")
    records = list(region.records())
    preamble, *blocks = [list(group) for _, group in groupby(records, lambda r:
                         r.split("\t")[1] if r.split("\t")[0] not in {"xp", "origin", "party"} else None)]
    reversed_rows = preamble + [row for block in reversed(blocks) for row in block]
    audit = Audit(reversed_rows)
    require(audit.ready == {34: 24, 36: 17}, "changed party levels")
    require(audit.quests[3903].any == "18" and audit.quests[3903].all == "33", "lost Forge condition")
    require(audit.quests[5261].closedBy == "33" and audit.guards[2040] == [(2041, 0)], "lost closure")
    for chain in ((65, 132, 135, 141, 142, 155, 166), (155, 214), (62, 76, 239),
                  (373, 389, 391, 392, 393, 350, 2745, 2746, 434, 394, 395, 396)):
        for parent, child in zip(chain, chain[1:]):
            require(audit.quests[child].any == str(parent), f"changed chain before {child}")
    letters = {1: 3100, 2: 3101, 4: 92479, 8: 3102, 16: 3103, 128: 3104, 256: 3105}
    for profile, (cls, skills) in alliance.PROFILES.items():
        trace = alliance.replay(reversed_rows, profile)
        audit.check(profile, cls, skills, trace)
        done = {q for q, result in audit.results[profile].items() if result == "credited"}
        require(done.intersection(letters.values()) == {letters[cls]}, f"wrong letter {profile}")
        require({783, 7, 33, 5261, 62, 76, 239, 11, 167, 168} <= done, f"early or outdoor work {profile}")
        for skill, quests in {185: {90}, 393: {91751}, 333: {91753},
                              171: {92109, 92110}, 202: {92910, 92911}}.items():
            require(done & quests == (quests if skill in skills else set()), f"skill {skill} in {profile}")
        require(audit.results[profile][2040] == "externalGuard/2041", "unsafe regional cut")
        require(audit.results[profile][92753] == "unknownObjective/1", "unplaced event")
        inside = {166, 214, 373, 377, 386, 387, 388, 391}
        if profile == "solo":
            require(done.isdisjoint(inside), "solo dungeon credit")
        else:
            require(inside | {396} <= done, f"unfinished dungeon chain {profile}")
    credited = {i for result in audit.results.values() for i, status in result.items() if status == "credited"}
    require(len(credited) == 256, "changed distinct hand-ins")
    for i in credited:
        sources = region.rows[i]
        require(sources.keys() == {"codex", "questdb", "forge"} and sources["codex"].get("seen"),
                f"missing evidence for {i}")
        require(sources["codex"].get("xp") == sources["forge"].get("xp") == audit.quests[i].xp,
                f"check XP for {i}")
        require((audit.quests[i].xp is None) == (i == 2607), f"changed XP availability for {i}")
        for key in ("minLevel", "start", "end"):
            require(sources["codex"][key] == sources["forge"][key], f"check {key} for {i}")
        for primer in sources["forge"].get("breadcrumb_all", ()):
            require(i in region.quests[primer].get("closedBy", ()), f"missing protection for {primer}")
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        write_reports(audit, folder)
        for name in ("summary.tsv", "events.tsv", "coverage.tsv"):
            require((folder / name).read_bytes() == (output / name).read_bytes(), f"order changed {name}")
        require((folder / "summary.tsv").read_bytes() == (addon.ROOT / "docs/alliance.tsv").read_bytes(),
                "changed published results")
    with (output / "events.tsv").open(encoding="ascii") as file:
        steps = [e for e in csv.DictReader(file, delimiter="\t") if e["profile"] == "warrior"]
    require((steps[0]["quest"], steps[0]["level"], steps[0]["target"]) == ("783", "1", "823"), "origin")
    by_step = {(int(e["quest"]), e["action"], int(e["slot"])): e for e in steps}
    for quest, zone, npc in ((377, 1431, 270), (386, 1433, 859)):
        for action in ("accept", "turnin"):
            e = by_step[quest, action, 0]
            require((int(e["map"]), int(e["target"])) == (zone, npc), f"return {quest}")
        require(by_step[quest, "work", 1]["area"] == "34", "wrong interior")
    for quest, npc in ((167, 626), (168, 623)):
        e = by_step[quest, "work", 1]
        require((e["map"], e["area"], int(e["via"])) == ("1436", "0", npc), "outer mines")
    shared = {(int(e["quest"]), int(e["slot"]), int(e["via"]), int(e["sharedWith"]))
              for e in steps if int(e["sharedWith"])}
    require(shared == {(60, 1, 475, 47), (91775, 2, 475, 47), (373, 0, 639, 166), (388, 1, 1706, 387)},
            "lost independent work at shared actor")
    print(f"PASS {len(audit.results)} reversed profiles, {len(audit.quests)} outcomes each, "
          f"{len(audit.events)} events, byte-identical traces")


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit("usage: python3 -B tests/verify_alliance.py UPSTREAM_ROOT PHASE05 OUTPUT")
    verify(*map(Path, sys.argv[1:]))

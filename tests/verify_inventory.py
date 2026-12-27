"""Independent ID-set and serialized-output checks. Does not call the inventory generator."""
import hashlib
import json
import re
import sys
from pathlib import Path
from zipfile import ZipFile

from verify_upstreams import ARCHIVE, RELEASE, differences, records, require, source


def verify(root, directory):
    path = root / "Polestar-0.5.1.zip"
    require(hashlib.sha256(path.read_bytes()).hexdigest() == ARCHIVE, "archive digest")
    with ZipFile(path) as z:
        db = records(z.read("Polestar_QuestDB/Quests.lua").decode())
        cx = {}
        for part in (1, 2):
            raw = z.read(f"Polestar_Codex/Quests{part}.lua").decode()
            args = json.loads("[" + raw.split("C.Register(")[1].rsplit(")", 1)[0] + "]")
            cx.update(records(args[2]))
        new = z.read("Polestar/Quests/NewQuestIds.lua").decode().split("[[")[1]
        new_ids = set(map(int, re.findall(r"\d{6}", new)))

    def read(path):
        return source(root / "polestar", RELEASE, path)

    forge = {json.loads(line)["id"] for line in read("forever-db/data/quest.jsonl").splitlines()}
    changes = json.loads(read("forever-db/corrections/quests.json"))
    removed = {int(i) for i, v in changes.items() if v.get("remove")}
    seen = {int(i) for i in json.loads(read("data/recorded/seen.json")) if i.isdigit()}
    # A sufficient independent basis at this pin. Other channels must add no further IDs.
    expected = db.keys() | cx.keys() | forge | removed | seen | new_ids | {2955}
    report = json.loads((directory / "coverage.json").read_bytes())
    require(report == json.loads(Path("docs/inventory-coverage.json").read_bytes()), "report differs")
    for filename, sha in report["sha256"].items():
        require(hashlib.sha256((directory / filename).read_bytes()).hexdigest() == sha, filename)
    with (directory / "master.jsonl").open() as stream:
        rows = [json.loads(line) for line in stream]
    ids = {x["id"]: x for x in rows}
    require([x["id"] for x in rows] == sorted(expected), "duplicate, missing, unsorted or unexpected ID")
    for channel, originals in (("questdb", set(db)), ("codex", set(cx)), ("forge", forge)):
        require({i for i, r in ids.items() if channel in r["sources"]} == originals, channel)
    require(removed == {i for i, r in ids.items() if "removedByForge" in r["indicators"]}, "removals")
    require(new_ids == {i for i, r in ids.items() if "newQuest" in r.get("evidence", {})}, "new IDs")
    require(all(x["availability"] == x["serverDisabled"] == "unknown" for x in rows), "live claim")
    for field, targets in zip(("all", "any"), differences(db, cx)):
        changed = {i for i, row in ids.items() if any(field in names for names in
                   row.get("differences", {}).get("questdb-codex", {}).values())}
        require(targets == changed, f"Phase 01 mismatch in {field}")
    require(ids[2955]["incoming"] == [["codex.any", 4604]], "unresolved endpoint")
    require(ids[86752]["sources"]["codex"]["all"] == [86746], "Codex prerequisite")
    require(ids[4604]["sources"]["questdb"]["start"] == [["object", 175085]], "object starter")
    require(ids[2]["sources"]["questdb"]["races"] == 8589934770, "upper mask")
    require(ids[25]["sources"]["questdb"]["objectives"][-1]["point"] == [1440, "e", 48.9, 69.6],
            "event location")
    require(ids[172]["sources"]["questdb"]["holiday"] == 10, "holiday filter")
    require(ids[7181]["sources"]["codex"]["unseen"], "unseen quest")
    require("omittedFromSearch" in ids[137]["indicators"], "hidden record")
    require("removedByForge" in ids[2358]["indicators"], "removed record")
    with (directory / "entities.jsonl").open() as stream:
        keys = [(x["kind"], x["id"]) for x in map(json.loads, stream)]
    require(keys == sorted(set(keys)) and len(keys) == report["distinctTypedTargets"], "entity index")
    print(f"PASS: {len(ids)} ordered IDs, {len(removed)} removals, {len(keys)} typed entities. "
          f"Missing {len(expected-ids.keys())}, extra {len(ids.keys()-expected)}.")


if __name__ == "__main__":
    verify(Path(sys.argv[1]), Path(sys.argv[2]))

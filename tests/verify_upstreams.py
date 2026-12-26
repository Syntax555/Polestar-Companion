"""Reproduce the Phase 01 comparisons from local pins. Partial clones may fetch blobs. No install."""
import hashlib
import json
import re
import subprocess
import sys
import tempfile
import zipfile
from collections import Counter
from pathlib import Path

NEXT = "9f56f01aac0498f838c356a80ffac883a151de69"
RELEASE = "79cbcf04f8bce5496ad9e2faecb8aca1255f2cab"
ARCHIVE = "b0e25a8f6e8e354f6c16d5fda062148c34aa00df2f7819ff516dd3918150762b"
EXPORT = "7eddf516c84021f5904723960075f0f184c70751c009e3ae8962c208518a15f2"
MODULES = ("Core/API", "Core/Guides", "Lookup/Guide", "Core/Engine", "Nav/Journey",
           "Quests/QuestDB", "Lookup/Codex")


def require(ok, label):
    if not ok:
        raise ValueError(label)


def records(text):
    rows = {}
    for key, fields in re.findall(r"^(-?\d+)\t([^\n]*)", text, re.M):
        require(int(key) not in rows, f"duplicate ID {key}")
        rows[int(key)] = fields.split(";")
    require(rows, "empty catalog")
    return rows


def group(row, position):
    # One-based field positions from the two pinned decoders.
    field = row[position - 1] if len(row) >= position else ""
    return frozenset(map(int, field.lstrip("{").split(","))) if field else frozenset()


def differences(quests, codex):
    require(quests.keys() == codex.keys(), "catalog IDs differ")
    return tuple({k for k in quests if group(quests[k], q) != group(codex[k], c)}
                 for q, c in ((17, 12), (10, 15)))


def audit_catalog(z):
    quests = records(z.read("Polestar_QuestDB/Quests.lua").decode())
    codex = {}
    for part in (1, 2):
        text = z.read(f"Polestar_Codex/Quests{part}.lua").decode()
        # This specific archive uses JSON-compatible arguments. Never execute data.
        args = text.split("C.Register(", 1)[1].rsplit(")", 1)[0]
        kind, names, data, lo, hi = json.loads("[" + args + "]")
        rows = records(data)
        require(kind == "quest" and (min(rows), max(rows)) == (lo, hi), "bad chunk")
        require(rows.keys() == records(names).keys(), "name and record IDs differ")
        require(codex.keys().isdisjoint(rows), "overlapping chunks")
        codex.update(rows)
    all_of, any_of = differences(quests, codex)
    counts = len(quests), len(all_of), len(any_of), len(all_of | any_of)
    print("Shared IDs, ALL differences, ANY differences, affected IDs:", counts)
    require(counts == (6197, 24, 14, 31), "review prerequisite changes")
    require(86752 in all_of and 86746 in quests and not group(quests[86752], 17)
            and group(codex[86752], 12) == {86746}, "required edge changed")
    require(4604 in any_of and 2955 not in quests and group(quests[4604], 10) == {4605, 4606}
            and group(codex[4604], 15) == {2955, 4605, 4606}, "dangling alternative changed")


def source(repo, rev, path):
    return subprocess.check_output(["git", "-C", str(repo), "show", f"{rev}:{path}"])


def probe(repo, rev, z):
    with tempfile.TemporaryDirectory() as tmp:
        for module in MODULES:
            name = f"Polestar/{module}.lua"
            data = source(repo, rev, "addon/" + name)
            if rev == RELEASE:
                require(z.read(name) == data, name + " differs from release tag")
            if module in MODULES[:3]:
                dest = Path(tmp) / "addon" / name
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
        subprocess.run(["texlua", str(Path(__file__).with_name("polestar_probe.lua")),
                        tmp, "next" if rev == NEXT else "release"], check=True)


def audit(root):
    archive = root / "Polestar-0.5.1.zip"
    require(hashlib.sha256(archive.read_bytes()).hexdigest() == ARCHIVE, "unexpected ZIP")
    with zipfile.ZipFile(archive) as z:
        audit_catalog(z)
        for rev in (RELEASE, NEXT):
            probe(root / "polestar", rev, z)
    raw = source(root / "WoW-Addons", "3ac333828e758b56643d405c38959cd01a49f655", "docs/api.json")
    require(hashlib.sha256(raw).hexdigest() == EXPORT, "unexpected build reference")
    api = json.loads(raw)
    require((api["meta"]["build"], api["meta"]["interface"]) == ("70790", 16001), "build")
    calls = {(s.get("namespace"), f["name"]): [a["name"] for a in f["arguments"]]
             for s in api["systems"] for f in s.get("functions", [])}
    require(calls["C_QuestLog", "IsQuestFlaggedCompleted"] == ["questID"], "character flag")
    require(calls["C_AuctionHouse", "GetItemSearchResultInfo"] ==
            ["itemKey", "itemSearchResultIndex"], "item listing")
    for faction, expected in (("alliance", (1295, 453, 318)), ("horde", (1254, 446, 311))):
        rows = json.loads(source(root / "every-quest", "9ced8e590eca24b54bc8b4a5c19095811a4d7410",
                                 f"scope/excluded-{faction}.json"))
        counts = Counter(row["reason"] for row in rows)
        require((len(rows), counts["repeatable"], counts["profession"]) == expected, faction)
    for pin, version in (("47a4756b775e8c73687fd3066d6c13f0bc43a55e", 4),
                         ("f310acfb7b5ab4b07231596264d84e75794ecbc8", 7)):
        toc = source(root / "questie", pin, "QuestieDB.toc")
        require(f"## X-Contract-Version: {version}".encode() in toc.splitlines(), pin)
    builder = source(root / "magic/upstream", "f4dc7d8ddbe13bf97ee9daf46adef135341e7de8",
                     "MagicMagnat_InSiteGuide/Builder.lua")
    require(b"local ok = pcall(replaceSteps, meta.id, newSteps)" in builder, "refresh example")
    print("PASS: release modules, reference build, exclusions, QuestieDB contracts, Magnat caller")


if __name__ == "__main__":
    audit(Path(sys.argv[1]))

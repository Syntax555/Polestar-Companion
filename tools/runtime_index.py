"""Build the local, review-only Codex dependency delta. No pack is fetched or installed."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from . import addon, catalogs, forge, inventory
from .catalogs import positive, require

TAGS = {"any": 1, "all": 2, "parent": 3, "activePre": 4}
CORE = ("Polestar/Core/LuaChunks.lua", "Polestar/Core/Data.lua", "Polestar/Quests/QuestDB.lua")
PACK = ("MapFrames.lua", "Quests.lua", "Npcs.lua", "Objects.lua", "Items.lua")
TOC = "Polestar_QuestDB/Polestar_QuestDB.toc"
OUTPUT = addon.ROOT / "generated" / "phase12"
MANIFEST = addon.RUNTIME_MANIFEST


def delta(rows):
    """One edge per distinct (member, dependent, predicate) in Codex but absent in QuestDB."""
    keys, primary, extra, host = set(), set(), set(), set()
    for row in rows:
        q, sources = positive(row["id"]), row["sources"]
        require(q not in keys, "duplicate quest")
        keys.add(q)
        require(("codex" in sources) == ("questdb" in sources), "unmatched primary quest")
        if "codex" not in sources:
            continue
        primary.add(q)
        for provider, edges in (("codex", extra), ("questdb", host)):
            for kind, tag in TAGS.items():
                group = sources[provider].get(kind, [])
                if kind == "parent" and kind in sources[provider]:
                    group = [group]
                require(type(group) is list, "bad prerequisite group")
                for member in group:
                    edge = positive(member), q, tag
                    require(q != member and edge not in edges, "self or duplicate edge")
                    edges.add(edge)
    links = sorted(extra - host)
    members = {member for member, _, _ in links}
    require(members <= keys, "lost referenced ID")
    counts = Counter(member for member, _, _ in links)
    require(max(counts.values(), default=0) <= 4 and len(links) <= 128, "review index bounds")
    return links, {
        "rows": len(keys), "primary": len(primary), "unresolved": len(keys - primary),
        "keys": len(members), "unresolvedKeys": len(members - primary),
        "edges": len(links), "sharedEdgesOmitted": len(extra & host), "questdbOnly": len(host - extra),
        "predicates": {name: sum(t == tag for _, _, t in links) for name, tag in TAGS.items()},
    }


def encode(links):
    """Two deterministic representations of identical triples for local measurements."""
    numeric, compact = [], bytearray()
    last = None
    for a, b, tag in links:
        require(positive(a) <= 0xffffff and positive(b) <= 0xffffff and a != b, "bad edge ID")
        require(positive(tag) in TAGS.values(), "unknown predicate")
        require(last is None or last < (a, b, tag), "expected unique ordered edges")
        last = a, b, tag
        numeric.append(f"{a},{b},{tag},")
        compact.extend(a.to_bytes(3) + b.to_bytes(3) + bytes([tag]))
    return {"Reverse.lua": ("return {\n" + "\n".join(numeric) + "\n}\n").encode("ascii"),
            "Reverse.bin": bytes(compact)}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def build(root, directory):
    proof = forge.decode(inventory.REPORT.read_bytes())
    master = (directory / "master.jsonl").read_bytes()
    require(digest(master) == proof["sha256"]["master.jsonl"], "master digest changed")
    require(proof["polestarCommit"] == catalogs.RELEASE and proof["zipSha256"] == catalogs.ARCHIVE,
            "inventory pin changed")
    path = root / "Polestar-0.5.1.zip"
    require(inventory.digest(path) == catalogs.ARCHIVE, "archive digest changed")
    with ZipFile(path) as z:
        toc = z.read(TOC).decode().splitlines()
        require("## Version: 0.5.1" in toc and "## Interface: 16001" in toc and
                "## LoadOnDemand: 1" in toc and "## Dependencies: Polestar" in toc and
                tuple(line for line in toc if line and not line.startswith("#")) == PACK, "QuestDB TOC drift")
        for file in CORE:
            require(z.read(file) == forge.read(root / "polestar", "addon/" + file), "reader mismatch")
        inputs = CORE + (TOC, "Polestar_QuestDB/LICENSE-DATA.txt", "Polestar_Codex/LICENSE-DATA.txt")
        inputs += tuple("Polestar_QuestDB/" + f for f in PACK)
        inputs += ("Polestar_Codex/Meta.lua", "Polestar_Codex/Quests1.lua", "Polestar_Codex/Quests2.lua")
        hashes = {name: digest(z.read(name)) for name in inputs}
    links, stats = delta(map(forge.decode, master.splitlines()))
    require(stats["rows"] == proof["ledgerRows"] and stats["primary"] == 6197, "lost quests")
    files = encode(links)
    manifest = {
        "schema": 1, "generator": "tools.runtime_index/1",
        "tools": {name: inventory.digest(addon.ROOT / "tools" / name) for name in ("runtime_index.py", "Reverse.lua")},
        "clientReference": {"version": "1.60.1", "build": 70790, "interface": 16001,
                            "revision": "3ac333828e758b56643d405c38959cd01a49f655", "liveVerified": False},
        "polestar": {"version": "0.5.1", "revision": catalogs.RELEASE, "archiveSha256": catalogs.ARCHIVE,
                     "questdb": proof["questdb"], "codex": {k: proof["codex"][k] for k in ("schema", "clientBuild")},
                     "sha256": hashes},
        "ledgerSha256": digest(master), "counts": stats, "tags": TAGS,
        "format": "member, dependent, predicate in ascending order, one group per dependent and predicate",
        "encoding": {"Reverse.lua": "flat numeric array", "Reverse.bin": "big-endian uint24, uint24, uint8"},
        "licenseGate": {"upstreamData": "local-review-only", "bundleDelta": False, "publish": False,
                        "review": "docs/LICENSING.md"},
        "readers": {n: inventory.digest(addon.SOURCE / n) for n in ("Choices.lua", "QuestData.lua")},
        "localOnly": {n: {"sha256": digest(data), "bytes": len(data)} for n, data in files.items()},
    }
    return manifest, files


def render(manifest):
    return json.dumps(manifest, indent=2, sort_keys=True, allow_nan=False) + "\n"


def generate(root, directory):
    manifest, files = build(root, directory)
    # Keep both candidates in the ignored tree. Only this aggregate manifest enters review.
    addon.plain(OUTPUT.parent).mkdir(exist_ok=True)
    addon.plain(OUTPUT).mkdir(exist_ok=True)
    with TemporaryDirectory(dir=OUTPUT) as tmp:
        for name, data in files.items():
            staged = Path(tmp) / name
            staged.write_bytes(data)
            staged.replace(OUTPUT / name)
    return render(manifest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    print(generate(args.root, args.directory), end="")

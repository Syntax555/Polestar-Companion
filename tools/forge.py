"""Polestar's own checked-in Forge publication, corrections and observation channels."""
import hashlib
import json
import math
import os
import subprocess
from collections import Counter, defaultdict

from .catalogs import RELEASE, positive, require

TABLES = {"quest", "quest_start", "quest_end", "quest_objective", "quest_prereq",
          "quest_reward", "mechanic", "step", "note", "npc", "object", "item",
          "item_source", "spawn", "ui_map"}


def unique(pairs):
    row = {}
    for key, value in pairs:
        require(key not in row, f"duplicate JSON key {key}")
        row[key] = value
    return row


def decode(data):
    return json.loads(data, object_pairs_hook=unique)


def read(repo, path):
    return subprocess.check_output(["git", "-C", repo, "show", f"{RELEASE}:{path}"],
                                   env=dict(os.environ, GIT_NO_LAZY_FETCH="1"))


def publication(repo, report):
    index = decode(read(repo, "forever-db/index.json"))
    manifest = decode(read(repo, "forever-db/datapackage.json"))
    keys = ("version", "clientBuild", "schemaVersion", "producerCommit")
    require(all(index[k] == manifest[k] for k in keys) and index["schemaVersion"] == 1, "Forge metadata")
    report["forge"] = {k: index[k] for k in keys}
    report["forge"]["counts"] = index["counts"]
    report["forge"]["fieldRows"] = {}
    tables = {}
    for resource in manifest["resources"]:
        name = resource["name"]
        require(name not in tables and name in TABLES, "unexpected Forge table")
        raw = read(repo, f"forever-db/data/{name}.jsonl")
        require(resource["hash"] == "sha256:" + hashlib.sha256(raw).hexdigest()
                and resource["bytes"] == len(raw), f"Forge digest {name}")
        rows = [decode(line) for line in raw.splitlines()]
        require(len(rows) == index["counts"][name], f"Forge count {name}")
        schema = decode(read(repo, f"forever-db/schema/{name}.schema.json"))
        for r in rows:
            require(set(schema["required"]) <= r.keys() <= schema["properties"].keys(),
                    f"Forge field layout {name}")
        report["forge"]["fieldRows"][name] = Counter(k for r in rows for k in r)
        tables[name] = rows
    require(tables.keys() == index["counts"].keys() == TABLES, "missing Forge table")
    return tables


def project(frames, pt):
    """Match LibForeverData's smallest enclosing frame, from world yards to UI percentages."""
    choices = []
    for frame in frames:
        dx = frame["right"] - frame["left"]
        dy = frame["bottom"] - frame["top"]
        x = (pt["y"] - frame["left"]) / dx * 100
        y = (pt["x"] - frame["top"]) / dy * 100
        if 0 <= x <= 100 and 0 <= y <= 100:
            choices.append((abs(dx * dy), [frame["ui_map"], "l", math.floor(x*100+.5)/100,
                                           math.floor(y*100+.5)/100]))
    if choices:
        return min(choices, key=lambda x: x[0])[1]


def forge_records(tables):
    quests, entities = {}, {}
    for row in tables["quest"]:
        i = positive(row["id"])
        require(i not in quests, "duplicate Forge quest")
        q = {k: v for k, v in row.items() if k not in ("id", "side", "min_level", "money_copper", "zone_area")}
        for source, field in (("min_level", "minLevel"), ("zone_area", "logArea"), ("money_copper", "money")):
            if source in row:
                q[field] = row[source]
        if "side" in row:
            q["side"] = ("both", "A", "H")[row["side"]]
        quests[i] = q
    for table in ("quest_start", "quest_end", "quest_objective", "quest_prereq",
                  "quest_reward", "mechanic", "step", "note"):
        for r in tables[table]:
            q = quests[positive(r["quest"])]
            if table in ("quest_start", "quest_end"):
                q.setdefault(table[6:], []).append([r["kind"], positive(r["id"])])
            elif table == "quest_objective":
                obj = {k: r[k] for k in ("kind", "n", "count") if k in r}
                if "target" in r:
                    obj["id"] = positive(r["target"])
                q.setdefault("objectives", []).append(obj)
            elif table == "quest_prereq":
                key = r["mode"]
                require(key in ("all", "any"), "unknown prerequisite mode")
                q.setdefault("breadcrumb_" + key if r.get("breadcrumb") else key, []).append(positive(r["pre"]))
            elif table == "quest_reward":
                key = {"item": "rewards", "choice": "choices", "rep": "rep"}[r["kind"]]
                q.setdefault(key, []).append([positive(r["id"]), r.get("count")])
            elif table == "mechanic":
                q.setdefault("mechanics", []).append(r["kind"])
            else:
                q.setdefault(table, []).append({k: v for k, v in r.items() if k not in ("text", "quest")})
    for q in quests.values():
        q.get("objectives", []).sort(key=lambda obj: obj["n"])
    for kind in ("npc", "object", "item"):
        for row in tables[kind]:
            key = kind, positive(row["id"])
            require(key not in entities, "duplicate Forge entity")
            entities[key] = {"questItem": row.get("quest_item")} if kind == "item" else {"points": []}
    for r in tables["item_source"]:
        entities["item", r["item"]].setdefault("sources", []).append((r["kind"], positive(r["id"])))
    frames = defaultdict(list)
    for r in tables["ui_map"]:
        frames[r["map"]].append(r)
    for r in tables["spawn"]:
        entity = entities[r["kind"], r["id"]]
        mapped = project(frames[r["map"]], r)
        if mapped:
            entity["points"].append(mapped)
        else:
            entity.setdefault("unmapped", Counter())[r["map"]] += 1
        if "z" in r:
            entity["heights"] = entity.get("heights", 0) + 1
    return quests, entities


def evidence(repo, add, reference):
    """Keep edits and historical evidence apart from the three emitted catalog views."""
    def load(path):
        return decode(read(repo, path + ".json"))

    for key, edit in load("forever-db/corrections/quests").items():
        i = positive(int(key))
        require(("set" in edit) != ("remove" in edit), "ambiguous edit")
        updated = edit.get("set", {})
        add(i, "correction", {"remove": edit.get("remove", False), "fields": sorted(updated)})
        for name in ("pre", "preAny", "preAll", "excl", "breadcrumbs", "next", "breadcrumbFor",
                     "activePre", "doneBy"):
            values = updated.get(name)
            if values is not None:
                for target in values if isinstance(values, list) else [values]:
                    reference(i, "correction." + name, target)
    for key, row in load("forever-db/corrections/mechanics").items():
        add(int(key), "mechanicEdit", True)
        for rule in row.get("params", []):
            if "after" in rule:
                reference(int(key), "mechanic.after", rule["after"])
    for key in load("forever-db/corrections/notes"):
        add(int(key.split(":")[0]), "noteEdit", key)

    seen = load("data/recorded/seen")
    seen.pop("meta")
    for key, row in seen.items():
        add(int(key), "observed", row["status"])
    for key, row in load("data/recorded/quests").items():
        i = int(key)
        facts = {"fields": sorted(row), "locations": []}
        for o in row.get("objectives", []):
            at = o["at"]
            facts["locations"].append({"line": o["line"], "kind": o["type"], "count": o["count"],
                                       "status": at["status"], "builds": at.get("builds"),
                                       "points": len(at.get("value") or [])})
        for name in ("pre", "preAny", "notPre", "notPreAny", "excl", "notExcl"):
            if name in row:
                values = row[name]
                for obs in values if isinstance(values, list) else [values]:
                    v = obs["value"]
                    for target in v if isinstance(v, list) else [v]:
                        reference(i, "observed." + name + "." + obs["status"], target)
        add(i, "observedQuest", facts)
    for key, row in load("data/recorded/escorts").items():
        add(int(key), "observedEscort", row["status"])
    for key, row in load("data/codex/recorded")["rewards"].items():
        add(int(key), "observedReward", row.get("trusted"))
    for key in load("data/mechanics-public")["quests"]:
        add(int(key), "publicMechanic", True)
    for row in load("data/codex/repgates")["gates"]:
        if "quest" in row:
            add(row["quest"], "rewardGate", [row["item"], row["faction"], row["standing"]])
    for row in load("data/codex/journal-quests")["quests"]:
        add(row["quest"], "journalEdit", {"key": row["instance"], "exclude": row.get("exclude", False)})
    gates = load("data/codex/attunements")
    for gate in gates["attunements"]:
        for i in gate.get("goal", []):
            add(i, "gateGoal", {"key": gate["key"], "open": gate.get("open")})
        for key, link in gate.get("links", {}).items():
            for n in link["preAny"]:
                reference(int(key), "gate.preAny", n)
    for row in gates["removed"]:
        for i in row["quests"]:
            add(i, "removedGate", row["key"])

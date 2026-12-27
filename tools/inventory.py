"""Generate the private Phase 05 audit from local pins. See docs/research/inventory.md."""
import argparse
import hashlib
import json
import re
import tempfile
from collections import Counter, defaultdict
from itertools import combinations
from pathlib import Path
from zipfile import ZipFile

from . import catalogs, forge, journal
from .catalogs import ARCHIVE, ENTITIES, RELEASE, positive, require

SOURCES = ("questdb", "codex", "forge")
LINKS = ("all", "any", "breadcrumb_all", "breadcrumb_any", "closedBy", "activePre", "doneBy")
SHARED = ("title", "level", "minLevel", "side", "races", "classes", "start", "end",
          "objectives", "objectiveTargets", "all", "any")
EXTRA = {("questdb", "codex"): ("zone", "skill", "closedBy", "objectivePoints"),
         ("codex", "forge"): ("logArea", "repeatable", "xp", "money", "rewards", "choices")}
REPORT = Path(__file__).resolve().parents[1] / "docs" / "inventory-coverage.json"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def packed(z, report):
    quests, entities = {}, {}
    for kind in ("quest", "npc", "object", "item"):
        plural = kind + "s"
        text = z.read(f"Polestar_QuestDB/{plural.title()}.lua").decode()
        db = catalogs.questdb(text, plural)
        names = sorted(n for n in z.namelist() if re.fullmatch(
            rf"Polestar_Codex/{plural.title()}\d+\.lua", n))
        cx = catalogs.codex([z.read(n).decode() for n in names], kind)
        if kind == "quest":
            quests["questdb"] = {i: catalogs.questdb_quest(f) for i, f in db.items()}
            quests["codex"] = {i: catalogs.codex_quest(*row) for i, row in cx.items()}
        else:
            entities.setdefault("questdb", {}).update(
                {(kind, i): catalogs.questdb_entity(kind, f) for i, f in db.items()})
            entities.setdefault("codex", {}).update(
                {(kind, i): catalogs.codex_entity(kind, f) for i, (_, f) in cx.items()})
        report["packCounts"][kind] = {"questdb": len(db), "codex": len(cx)}
    for source, path in (("questdb", "Polestar_QuestDB/MapFrames.lua"), ("codex", "Polestar_Codex/Meta.lua")):
        meta = z.read(path).decode()
        for kind, counts in report["packCounts"].items():
            field = kind + ("s" if source == "questdb" else "")
            match = re.search(rf"\b{field}\s*=\s*(\d+)", meta)
            require(match and int(match[1]) == counts[source], f"{source} {kind} count")
        report[source] = {"schema": int(re.search(r"\bschema\s*=\s*(\d+)", meta)[1]),
                          "clientBuild": None if source == "questdb" else re.search(r'build = "(.*?)"', meta)[1]}
    require(report["questdb"]["schema"] == 2 and report["codex"]["schema"] == 1, "pack schema")
    return quests, entities


def references(q, source):
    """Typed links only. Event IDs are opaque and never NPC, item or quest IDs."""
    for role in ("start", "end"):
        for kind, n in q.get(role, []):
            yield role, kind, n
    for o in q.get("objectives", []):
        if o["kind"] != "event" and "id" in o:
            yield "objective", ENTITIES[o["kind"]], o["id"]
        for key in ("use", "summon", "madeFrom", "summonOn"):
            for n in o.get(key, []):
                yield key, "npc" if key == "summonOn" else "item", n
        if "reagent" in o:
            item, _, npc = o["reagent"]
            yield "reagent", "item", item
            yield "reagentSource", "npc", npc
    for key in ("rewards", "choices", "handsOver", "talkBefore"):
        for n in q.get(key, []):
            yield key, "npc" if key == "talkBefore" else "item", n[0] if source == "forge" else n
    for key, kind in (("raisedBy", "npc"), ("bring", "item")):
        for pair in q.get(key, []):
            yield key, kind, pair[1 if key == "raisedBy" else 0]
    if "endItem" in q:
        yield "endItem", "item", q["endItem"]
    for step in q.get("step", []):
        if "target" in step:
            yield "step", step["target_kind"], step["target"]


def normalized(q, name, source):
    if name == "side" and q.get("side") == "unspecified":
        return "both"  # comparable lack of a side restriction, not a confirmed offer
    if name == "objectiveTargets":
        return [(o.get("n", n), o["kind"], None if o["kind"] == "event" else o.get("id"))
                for n, o in enumerate(q.get("objectives", []), 1)] or None
    if name == "objectivePoints":
        return [(n, o["point"]) for n, o in enumerate(q.get("objectives", []), 1)
                if "point" in o] or None
    if name not in q:
        return None
    value = q[name]
    if name in LINKS:
        return sorted(set(value))
    if name in ("start", "end"):
        return sorted(value)
    if name == "objectives":
        return [(o.get("n", n), o["kind"], o.get("id"), o.get("count"))
                for n, o in enumerate(value, 1)]
    if name in ("rewards", "choices"):
        return sorted(n[0] if source == "forge" else n for n in value)
    return value


def compare(left, right):
    if left is None:
        return "absentBoth" if right is None else "rightOnly"
    if right is None:
        return "leftOnly"
    return "equal" if left == right else "different"


def in_bounds(point):
    return 0 <= point[2] <= 100 and 0 <= point[3] <= 100


def spatial(row):
    pts = row.get("points", [])
    result = {"points": len(pts), "outside": sum(not in_bounds(p) for p in pts)}
    if pts:
        result.update(example=pts[0], frames=sorted({(p[0], p[1]) for p in pts}))
    for k in ("instance", "heights", "unmapped", "status", "sourceTypes", "questItem"):
        if row.get(k) is not None:
            result[k] = row[k]
    if "sources" in row:
        result["sourceLinks"] = len(row["sources"])
    return result


def entity_audit(entities, used, report):
    report["entities"] = {}
    for source, rows in entities.items():
        stats = report["entities"][source] = defaultdict(Counter)
        for (kind, _), row in rows.items():
            bucket = stats[kind]
            bucket["records"] += 1
            if kind == "item":
                for target in row.get("sources", []):
                    bucket["npcOrObjectLinks"] += 1
                    if target not in rows:
                        bucket["unresolvedLinks"] += 1
                if row.get("status"):
                    bucket[row["status"]] += 1
            else:
                pts = row["points"]
                bucket["withUiPoints"] += bool(pts)
                bucket["uiPoints"] += len(pts)
                bucket["eraPoints"] += sum(p[1] == "e" for p in pts)
                bucket["outOfBounds"] += sum(not in_bounds(p) for p in pts)
                bucket["unmappedWorldPoints"] += sum(row.get("unmapped", {}).values())
                bucket["instanceTagged"] += "instance" in row
    outcomes = report["targetCatalogMatches"] = Counter()
    for kind, i in sorted(used):
        detail = {s: spatial(rows[kind, i]) for s, rows in entities.items() if (kind, i) in rows}
        if kind == "item":
            for source, record in detail.items():
                catalog = entities[source]
                refs = catalog[kind, i].get("sources", [])
                record["unresolvedSources"] = [ref for ref in refs if ref not in catalog]
                record["locatedSources"] = sum(bool(catalog.get(ref, {}).get("points")) for ref in refs)
        outcomes["+".join(detail) or "none"] += 1
        yield {"kind": kind, "id": i, "sources": detail}


class Inventory:
    def __init__(self):
        self.report = {"schema": 1, "polestarCommit": RELEASE, "zipSha256": ARCHIVE, "packCounts": {},
                       "evidenceRows": Counter(), "references": Counter(), "journal": Counter(),
                       "fieldCoverage": {}, "comparison": {}, "typedLinks": {}, "availability": "unknown", "serverDisabled": "unknown"}
        self.rows = {}
        self.used = set()
        self.entity_stats = defaultdict(Counter)

    def row(self, i):
        return self.rows.setdefault(positive(i), {"id": i, "sources": {}, "availability": "unknown", "serverDisabled": "unknown"})

    def add(self, i, channel, value):
        self.row(i).setdefault("evidence", {}).setdefault(channel, []).append(value)
        self.report["evidenceRows"][channel] += 1

    def reference(self, origin, predicate, target):
        self.row(origin)
        self.row(target).setdefault("incoming", []).append([predicate, origin])
        self.report["references"][predicate] += 1

    def entity(self, source, role, kind, n, missing):
        require(kind in ("item", "npc", "object"), f"unexpected entity {kind}")
        key = kind, positive(n)
        self.used.add(key)
        stats = self.entity_stats[f"{source}.{role}.{kind}"]
        stats["links"] += 1
        catalog = self.entities[source]
        if key not in catalog:
            stats["missing"] += 1
            missing.append([role, kind, n])
        elif kind == "item":
            links = catalog[key].get("sources", [])
            stats["withLocatedSource"] += any(catalog.get(k, {}).get("points") for k in links)
        elif catalog[key].get("points"):
            stats["withUiPoints"] += 1

    def primary(self, source, quests):
        fields, obj_fields, counts = Counter(), Counter(), Counter()
        for i, q in quests.items():
            sources = self.row(i)["sources"]
            require(source not in sources, "duplicate primary ID")
            sources[source] = q
            fields.update(q.keys())
            for key in LINKS:
                for target in q.get(key, []):
                    self.reference(i, f"{source}.{key}", target)
            if "parent" in q:
                self.reference(i, f"{source}.parent", q["parent"])
            for o in q.get("objectives", []):
                counts[o["kind"]] += 1
                obj_fields.update(o.keys())
                if "point" in o and not in_bounds(o["point"]):
                    counts["outsideMap"] += 1
            missing = []
            for role, kind, n in references(q, source):
                self.entity(source, role, kind, n, missing)
            if missing:
                q["unresolvedEntities"] = missing
            if source == "codex":
                q["searchListed"] = i in self.search
        self.report["fieldCoverage"][source] = {
            "quests": len(quests), "withField": fields, "objectives": counts,
            "objectiveFields": obj_fields, "kinds": Counter(q.get("kind", "unencoded")
                                                          for q in quests.values()) if source == "codex" else {},
            "questsWithObjectivePoint": sum(any("point" in o for o in q.get("objectives", []))
                                             for q in quests.values()),
            "side": Counter(q.get("side", "unknown") for q in quests.values())}

    def journal(self, z):
        instances = catalogs.codex([z.read("Polestar_Codex/Instances1.lua").decode()], "instance")
        pages = set()
        self.report["instances"] = len(instances)
        for i, key, role, details in journal.associations(z.read("Polestar_Codex/Dungeons1.lua").decode(), instances):
            if role == "page":
                pages.add(i)
            for name in ("chain", "after", "afterAny", "closedBy"):
                for target in details.get(name, []):
                    self.reference(i, f"journal.{name}", target)
            if "forQuest" in details:
                self.reference(i, "journal.mark", details["forQuest"])
            missing = []
            for part in ("start", "finish", "startItem"):
                if part not in details:
                    continue
                v = details[part]
                if "id" in v:
                    self.entity("codex", "journal." + part, v.get("kind", "item"), v["id"], missing)
                else:
                    self.report["journal"][part + "NoId"] += 1
                if "map" in v:
                    pt = catalogs.point(v["map"], v.get("f", ""), v["x"], v["y"])
                    self.report["journal"][part + "Points"] += 1
                    self.report["journal"]["outsideMap"] += not in_bounds(pt)
            for obj in details.get("objectives", []):
                if "id" in obj and obj["k"] != "event":
                    self.entity("codex", "journal.objective", ENTITIES[obj["k"]], obj["id"], missing)
            if role == "boss":
                for kind, n in details.items():
                    self.entity("codex", "journal.boss", kind, n, missing)
            if missing:
                details["unresolvedEntities"] = missing
            self.row(i).setdefault("dungeons", []).append(dict(key=key, role=role, **details))
            self.report["journal"][role] += 1
        self.report["journal"]["distinctPageQuests"] = len(pages)

    def load(self, root):
        repo = root / "polestar"
        path = root / "Polestar-0.5.1.zip"
        require(digest(path) == ARCHIVE, "unexpected ZIP digest")
        with ZipFile(path) as z:
            quests, self.entities = packed(z, self.report)
            self.search = catalogs.search_ids(z.read("Polestar_Codex/Index.lua").decode())
            for i in sorted(self.search):
                self.add(i, "search", True)
            self.journal(z)
            catalogs.auxiliary(z, self.add)
            new = z.read("Polestar/Quests/NewQuestIds.lua").decode().split("N.Register(6, [[")[1]
            ids = new.split("]])")[0].replace("\n", "")
            require(len(ids) == 1859*6 and ids.isdigit(), "new quest list")
            for offset in range(0, len(ids), 6):
                self.add(int(ids[offset:offset+6]), "newQuest", True)
            escort = z.read("Polestar/Core/EscortQuests.lua").decode().split("ids =")[1].split("}")[0]
            escorts = re.findall(r"\d+", escort)
            require(len(escorts) == 66, "escort list")
            for i in escorts:
                self.add(int(i), "escort", True)
        tables = forge.publication(repo, self.report)
        quests["forge"], self.entities["forge"] = forge.forge_records(tables)
        self.frame_count = len({r["ui_map"] for r in tables["ui_map"]})
        del tables
        for source in SOURCES:
            self.primary(source, quests[source])
        for (kind, i), row in self.entities["codex"].items():
            for n in row.get("fromQuest", []):
                self.add(n, "itemRewardLink", i)
            for n in row.get("requires", []):
                self.add(n, "itemSourceGate", i)
            if "vendorAfter" in row:
                self.add(row["vendorAfter"], "vendorGate", i)
        forge.evidence(repo, self.add, self.reference)
        self.report["typedLinks"] = self.entity_stats
        self.compare(quests)
        self.supplementary()
        self.reconcile(quests)

    def compare(self, quests):
        for a, b in combinations(SOURCES, 2):
            pair = a + "-" + b
            stats = self.report["comparison"][pair] = {}
            common = quests[a].keys() & quests[b].keys()
            stats["shared"] = len(common)
            for name in SHARED + EXTRA.get((a, b), ()):
                counts = stats[name] = Counter()
                for i in common:
                    result = compare(normalized(quests[a][i], name, a), normalized(quests[b][i], name, b))
                    counts[result] += 1
                    if result not in ("absentBoth", "equal"):
                        diff = self.row(i).setdefault("differences", {}).setdefault(pair, {})
                        diff.setdefault(result, []).append(name)

    def supplementary(self):
        stats = self.report["supplementary"] = defaultdict(Counter)
        for row in self.rows.values():
            ev = row.get("evidence", {})
            cx = row["sources"].get("codex", {})
            for loc in ev.get("locale", []):
                stats["localizedQuestIDs"][loc] += 1
            for pack, field, n in ev.get("guide", []):
                stats[pack][field] += n
            for v in ev.get("observedQuest", []):
                for location in v["locations"]:
                    stats["recordedObjectives"][location["status"]] += 1
                    stats["recordedObjectives"]["points"] += location["points"]
            if not row["sources"]:
                basis = ("removed" if ev.get("correction", [{}])[0].get("remove") else
                         "newQuest" if "newQuest" in ev else "observed" if "observed" in ev else "other")
                stats["outsideByFirstMatch"][basis] += 1
            if "gearQuest" in ev:
                gear, = ev["gearQuest"]
                stats["gear"]["dungeonBit"] += gear["dungeon"] == 1
                stats["gear"]["codexDungeonOrRaid"] += cx.get("kind") in ("dungeon", "raid")
            on_page = any(d["role"] == "page" for d in row.get("dungeons", []))
            if cx or on_page:
                category = "page" if on_page else "noPage"
                stats[category][cx.get("kind", "unencoded")] += 1
            for channel in ev:
                stats["distinctIds"][channel] += 1
                if not row["sources"]:
                    stats["outsideCatalogs"][channel] += 1

    def reconcile(self, quests):
        buckets, flags, hist = Counter(), Counter(), Counter()
        for i, row in self.rows.items():
            sources, evidence = row["sources"], row.get("evidence", {})
            cx = sources.get("codex", {})
            indicators = []
            if evidence.get("correction", [{}])[0].get("remove"):
                indicators.append("removedByForge")
            if cx and not cx["searchListed"]:
                indicators.append("omittedFromSearch")
            if cx.get("unseen"):
                indicators.append("unseen")
            if cx.get("seen"):
                indicators.append("seen")
            if "holiday" in sources.get("questdb", {}):
                indicators.append("holidayFiltered")
            if not sources:
                indicators.append("noPrimaryRecord")
                if not evidence and not row.get("dungeons"):
                    indicators.append("referenceOnly")
            if any(not q.get("start") for q in sources.values()):
                indicators.append("missingStartInSomeSource")
            if any(not q.get("end") for q in sources.values()):
                indicators.append("missingEndInSomeSource")
            if any("unresolvedEntities" in q for q in sources.values()):
                indicators.append("unresolvedEntities")
            row["indicators"] = indicators
            flags.update(indicators)
            buckets["+".join(sources) or "none"] += 1
            for source, q in sources.items():
                if "title" in q:  # no names or quest prose in audit output
                    q["title"] = bool(q["title"])
            for predicate, origin in row.get("incoming", []):
                require(origin in self.rows, "lost reference origin")
                if not sources:
                    hist[predicate] += 1
        for source in SOURCES:
            require({i for i, r in self.rows.items() if source in r["sources"]} == quests[source].keys(),
                    "lost quest record")
        require(Counter(k for r in self.rows.values() for k, _ in r.get("incoming", [])) ==
                self.report["references"], "reference loss")
        require(Counter(k for row in self.rows.values() for k, entries in row.get("evidence", {}).items()
                        for _ in entries) == self.report["evidenceRows"], "evidence loss")
        journal_roles = Counter(d["role"] for r in self.rows.values() for d in r.get("dungeons", []))
        for role in ("page", "chain", "boss", "attunementStep", "attunementGoal", "mark"):
            require(self.report["journal"][role] == journal_roles[role], "journal loss")
        require(journal_roles["page"] == 894 and self.report["instances"] == 35, "journal coverage")
        self.balance(quests)
        self.report.update(ledgerRows=len(self.rows), membership=buckets, indicators=flags,
                           unresolvedQuestReferences=hist, distinctTypedTargets=len(self.used))

    def balance(self, quests):
        # Check actual attached facts against independent upstream totals, including duplicate edges.
        totals = self.report["forge"]["counts"]
        checks = {}
        for source, rows in quests.items():
            n = sum(source in r["sources"] for r in self.rows.values())
            checks[source] = [len(rows), n]
        for table, keys in {
            "quest_start": ("start",), "quest_end": ("end",), "quest_objective": ("objectives",),
            "quest_prereq": ("all", "any", "breadcrumb_all", "breadcrumb_any"),
            "quest_reward": ("rewards", "choices", "rep"), "mechanic": ("mechanics",),
            "step": ("step",), "note": ("note",),
        }.items():
            checks[table] = [totals[table], sum(len(q.get(k, [])) for q in quests["forge"].values() for k in keys)]
        records = self.entities["forge"]
        checks["ui_map"] = [totals["ui_map"], self.frame_count]
        checks["item_source"] = [totals["item_source"], sum(len(r.get("sources", [])) for r in records.values())]
        checks["spawn"] = [totals["spawn"], sum(len(r.get("points", [])) + sum(r.get("unmapped", {}).values())
                                                for r in records.values())]
        for kind in ("npc", "object", "item"):
            checks[kind] = [totals[kind], sum(k == kind for k, _ in records)]
        checks["search"] = [len(self.search), sum("search" in r.get("evidence", {}) for r in self.rows.values())]
        checks["journalPages"] = [894, self.report["journal"]["page"]]
        for name, (read, kept) in checks.items():
            require(read == kept, f"row loss in {name}")
        self.report["inputAndAccounted"] = checks
        self.report["gaps"] = {
            "serverDisableList": "not published", "rawQuestFlags": "not published",
            "installedBuild": "unknown", "totalServerQuests": "unknown"}
        self.report["otherBuilds"] = {"newQuestList": "1.60.1.70862", "itemDB": "1.60.1.70888",
                                      "clientReference": "1.60.1.70790"}


def write_lines(path, rows):
    with path.open("wb") as stream:
        for row in rows:
            stream.write((json.dumps(row, sort_keys=True, separators=(",", ":"), allow_nan=False) + "\n").encode())
    return digest(path)


def generate(root, out, baseline=None):
    require(not out.exists(), "choose a new output directory")
    audit = Inventory()
    audit.load(root)
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out.parent) as tmp:
        stage = Path(tmp)
        audit.report["sha256"] = {
            "master.jsonl": write_lines(stage / "master.jsonl", (audit.rows[i] for i in sorted(audit.rows))),
            "entities.jsonl": write_lines(stage / "entities.jsonl",
                                          entity_audit(audit.entities, audit.used, audit.report))}
        data = (json.dumps(audit.report, indent=2, sort_keys=True, allow_nan=False) + "\n").encode()
        if baseline:
            require(baseline.read_bytes() == data, "inventory drift, review before changing baseline")
        (stage / "coverage.json").write_bytes(data)
        stage.rename(out)
    print(f"{len(audit.rows)} quest IDs, {len(audit.used)} typed targets. Inventory written to {out}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="directory with polestar/ and Polestar-0.5.1.zip")
    parser.add_argument("out", type=Path, help="new local directory under generated/")
    parser.add_argument("--check", action="store_true", help="compare counts and ledger hashes with the report")
    args = parser.parse_args()
    generate(args.root, args.out, REPORT if args.check else None)

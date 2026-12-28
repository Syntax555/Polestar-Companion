"""Offline instance inventory and quest preparation over Polestar 0.5.1."""
import argparse
from collections import Counter, defaultdict
from dataclasses import asdict
import json
from pathlib import Path
import re
from zipfile import ZipFile

from . import catalogs, forge, graph_audit, inventory, journal, spatial, visits
from .catalogs import positive, require
from .geography import Geography
from .graph import Snapshot
from .model import Actor

GUIDE = "Polestar_Guides/Guides.lua"
JOURNAL = "Polestar_Codex/Dungeons1.lua"
ACCESS = "data/codex/attunements.json"
DOORS = "data/codex/entrances.json"
CONDITIONS = ("all", "any", "activePre", "parent", "closedBy", "doneBy", "breadcrumb_all",
              "breadcrumb_any", "classes", "races", "side", "kind", "skill", "rank", "enterFirst",
              "requiredSpell", "excludedSpells", "minLevel", "repeatable", "acceptGate", "holiday",
              "rewardGate", "talkBefore", "timedObjective", "start", "end")


def select(row, *keys):
    return {k: row[k] for k in keys if k in row}


def guide_raids(z):
    """These raids have guide references but no journal entry or encounter IDs."""
    line = z.read(GUIDE).decode().splitlines()[4051]
    steps = json.loads(line.split("stepsSrc = ")[1].removesuffix(",")).splitlines()
    result = {}
    for key, name, n in (("hyjal-summit", "Hyjal Summit", 291), ("the-barrow-deeps", "Barrow Deeps", 298)):
        note = steps[n-1]
        match = re.search(r'All (\d+) (.+?) bosses .*? a new (\d+)-player Forever raid', note)
        require(match and match[2] == name, "guide raid reference changed")
        result[key] = {"key": key, "kind": "raid", "coverage": "guideOnly", "map": None,
                       "players": int(match[3]), "reportedBosses": int(match[1]),
                       "areas": sorted({(k, int(i)) for k, i in re.findall(r'\{(zone|area):(\d+)\}', note)}),
                       "locator": f"{GUIDE}#4052/{n}", "gates": [], "lockout": "unknown"}
    return result


def access_rules(source, pages, keys):
    """Keep authoring rules absent from the compiled journal, with their own locator."""
    compiled = {(key, g["id"]): g for key, page in pages.items() for g in page.get("attunement", ())}
    result = defaultdict(list)
    seen = set()
    for pos, entry in enumerate(source["attunements"]):
        key, name = entry["key"], entry["id"]
        require(key in keys and (key, name) not in seen, "unknown or duplicate gate")
        seen.add((key, name))
        row = select(entry, "id", "kind", "need", "item", "goal", "faction", "optional", "any",
                     "open", "onAccept", "via")
        row.update(locator=f"{ACCESS}#attunements/{pos}", steps=None)
        row.setdefault("goal", [])
        row.setdefault("any", False)
        require(row["need"] in ("each", "one") and (row.get("item") or row["goal"]), "gate terms")
        if "useAt" in entry:
            row["useAt"] = select(entry["useAt"], "kind", "id", "map", "x", "y")
        if "links" in entry:
            row["links"] = {int(q): select(rule, "pre", "preAny") for q, rule in entry["links"].items()}
        if (key, name) == ("stratholme", "key-to-the-city"):
            require(row["item"] == 12382, "service entrance key changed")
            row["door"] = "undead"
        gate = compiled.pop((key, name), None)
        if gate:
            for field in ("goal", "need", "kind", "faction", "optional", "any", "open"):
                require(gate.get(field) == row.get(field), f"gate disagreement {name}/{field}")
            require(gate.get("item", {}).get("id") == row.get("item"), "gate item mismatch")
            row.update(level=gate.get("level"), steps=[])
            for step in gate["steps"]:
                raw = select(step, "kind", "id", "after", "afterAny", "accept", "goal", "chance",
                             "faction", "instance", "minLevel")
                for field in ("item", "npc", "object", "from", "at", "start", "finish", "startItem", "rep"):
                    if field in step:
                        raw[field] = select(step[field], "kind", "id", "inside", "map", "faction", "standing")
                row["steps"].append(raw)
        result[key].append(row)
    require(not compiled, "unmatched compiled gate")
    return result


def closure(ids, edges):
    """Reachability for inspection only. Alternative gates never become prerequisites."""
    seen, todo = set(ids), list(ids)
    while todo:
        for other in edges.get(todo.pop(), ()):
            if other not in seen:
                seen.add(other)
                todo.append(other)
    return seen


class Index:
    def __init__(self, rows, geo, summaries, pages, extras, gates, entrances, access):
        self.rows, self.geo, self.extras = rows, geo, extras
        self.summaries = summaries
        self.instances = {}
        self.links = defaultdict(lambda: defaultdict(list))
        self.parents, self.children = defaultdict(set), defaultdict(set)
        self.conditions = {}
        for q, row in rows.items():
            for link in row.get("dungeons", ()):
                self.links[link["key"]][q].append(link)
            self.conditions[q] = {src: select(data, *CONDITIONS) for src, data in row["sources"].items()}
            for record in self.conditions[q].values():
                for field in ("all", "any", "activePre", "parent"):
                    if field in record:
                        values = [record[field]] if field == "parent" else record[field]
                        for before in values:
                            self.parents[q].add(before)
                            self.children[before].add(q)
        require(self.links.keys() == pages.keys(), "orphan journal link")
        for key in extras:
            extras[key]["gates"] = gates[key]
        for key, page in pages.items():
            result = self._instance(key, page)
            result["gates"] = gates[key]
            result["removed"] = [select(g, "id", "item", "quests") for g in access["removed"] if g["key"] == key]
            result["placements"] = [select(g, "kind", "id") for g in access["inside"] if g["instance"] == key]
            source = entrances[key]
            require(source["instance"] == result["map"], "source entrance map")
            result["authoringEntrance"] = select(source, "map", "x", "y", "z", "A", "H")
            compiled = {(kind, n, wing) for kind, group in result["actors"].items()
                        for n, wing in group.items() if wing}
            authored = {(kind, n, wing) for kind in ("npc", "object")
                        for wing, ids in source.get("wings", {}).get(kind, {}).items() for n in ids}
            require(compiled == authored, "unreconciled wing assignment")
            self.instances[key] = result

    def _instance(self, key, page):
        summary = self.summaries[key]
        require(page["entrance"] == summary["entrance"], "inconsistent entrance")
        area = "instance/" + key
        wings = {v.wing for v in self.geo.actors.values() if v.instance == key and v.wing}
        doors = {name: points for name, points in self.geo.doors.items()
                 if name == area or name.startswith(f"wing/{key}/")}
        wings.update(k.split("/")[-1] for k in doors if k != area)
        members = {a: v for a, v in self.geo.actors.items() if v.instance == key}
        roster, bosses, related = set(), [], defaultdict(list)
        for n, b in enumerate(page["bosses"], 1):
            require(n == b["order"], "boss order")
            row = select(b, "order", "npc", "object", "level", "encounter", "role")
            row["quests"] = [select(q, "how", "id", "item") for q in b["quests"]]
            for kind in ("npc", "object"):
                if kind in b:
                    actor = Actor(kind, b[kind])
                    roster.add(actor)
                    if actor in members and members[actor].wing:
                        row["wing"] = members[actor].wing
            for q in row["quests"]:
                related[q["id"]].append(n)
            bosses.append(row)
        require(len(bosses) == summary["bosses"], "encounter loss")

        work, kills, drops = defaultdict(list), set(), set()
        for task in sorted(self.geo.by_area[area], key=lambda w: w.key()):
            for place in sorted(self.geo.places[task], key=lambda x: x.source):
                if area not in place.areas:
                    continue
                via = place.via
                if via.kind == "npc":
                    if task.role == "kill":
                        kills.add(via)
                    elif task.role == "item":
                        drops.add(via)
                work[task.quest].append({"role": task.role, "slot": task.slot, "id": task.target.id,
                                         "via": via, "requires": place.requires, "source": place.source,
                                         "origins": sorted(self.geo.origins[task]),
                                         "wing": members[via].wing if via in members else None})
        pages = {}
        for raw in page["quests"]:
            q = positive(raw["id"])
            row = journal.quest_record(raw)
            links = [d for d in self.links[key][q] if d["role"] == "page"]
            require(len(links) == 1 and select(links[0], *row) == row, "ledger page mismatch")
            row.update(select(links[0], "unresolvedEntities"))
            row.update(work=work.get(q, []), bosses=related.get(q, []))
            row["wings"] = sorted({x["wing"] for x in row["work"] if x["wing"]} |
                                  {bosses[i-1]["wing"] for i in row["bosses"] if "wing" in bosses[i-1]})
            pages[q] = row
        require(len(pages) == len(page["quests"]) and related.keys() <= pages.keys(), "page loss")
        entry = sorted(q for q, r in self.conditions.items()
                       if r.get("codex", {}).get("enterFirst") == summary["map"])
        # Non-roster evidence is not a universal hostile or respawn flag.
        others = {a for a in members if a.kind == "npc" and a not in roster}
        extra_bosses = {a for a in others if members[a].boss}
        candidates = others - extra_bosses
        return {
            "key": key, **select(summary, "map", "kind", "zone", "minLevel", "maxLevel", "players",
                                 "playersMax", "forever"), "coverage": "journal", "lockout": "unknown",
            "doors": doors, "wings": sorted(wings), "bosses": bosses,
            "actors": {kind: {a.id: v.wing for a, v in members.items() if a.kind == kind}
                       for kind in ("npc", "object")},
            "additionalBossFlags": sorted(a.id for a in extra_bosses),
            "unflaggedNPCs": sorted(a.id for a in candidates),
            "trashCandidates": {"kills": sorted(a.id for a in kills & candidates),
                                "drops": sorted(a.id for a in drops & candidates),
                                "elite": sorted(a.id for a in candidates if members[a].elite)},
            "pages": pages, "entryRequired": entry,
            "otherWork": {q: v for q, v in work.items() if q not in pages},
            "visits": visits.analyze(key, pages, self.rows, self.geo.actors),
        }

    def inspect(self, key):
        if key in self.extras:
            return self.extras[key]
        require(key in self.instances, "unknown instance")
        record = self.instances[key]
        seeds = self.links[key].keys() | record["otherWork"].keys() | set(record["entryRequired"])
        for gate in record["gates"]:
            seeds.update(gate["goal"])
        after = closure(record["pages"].keys() | set(record["entryRequired"]), self.children)
        relevant = closure(seeds | after, self.parents)
        return {**record, "journal": dict(self.links[key]),
                "externalFollowups": sorted(after - record["pages"].keys()),
                "conditions": {q: self.conditions[q] for q in sorted(relevant)},
                "followups": {q: sorted(self.children[q] & relevant) for q in sorted(relevant)
                              if self.children.get(q)}}

    def coverage(self):
        placed = {q for instance in self.instances.values() for q in instance["pages"]}
        kinds = {q for q, v in self.conditions.items() if v.get("codex", {}).get("kind") in ("dungeon", "raid")}
        linked = {q for k, i in self.instances.items() for q in self.links[k].keys() | i["otherWork"].keys()}
        return {"catalogs": {"release": catalogs.RELEASE, "archive": catalogs.ARCHIVE},
                "journal": dict(Counter(v["kind"] for v in self.instances.values())),
                "quests": len(self.rows), "pageQuests": len(placed), "flaggedOffPage": sorted(kinds-placed),
                "withoutJournalOrWork": sorted(kinds-linked),
                "instances": {key: counts(v) for key, v in self.instances.items()}, "otherRaids": self.extras}


def counts(instance):
    pages = instance["pages"].values()
    return {"map": instance["map"], "kind": instance["kind"], "pages": len(pages),
            "bossRows": len(instance["bosses"]), "encounters": sum("encounter" in b for b in instance["bosses"]),
            "wings": len(instance["wings"]), "doors": sum(map(len, instance["doors"].values())),
            "npc": len(instance["actors"]["npc"]), "objects": len(instance["actors"]["object"]),
            "inside": sum(bool(r.get("start", {}).get("inside")) for r in pages),
            "gates": len(instance["gates"]), "reentry": len(instance["visits"]["reentry"]),
            "handoffs": len(instance["visits"]["indoorHandoffs"])}


def report(index):
    """Reproducible summary only. Detailed source rows stay local."""
    lines = ["# Polestar 0.5.1 instance coverage", "",
             "Run `python3 -B -m tools.instances ../scratch generated/phase05 --report` from the repository root.",
             "See the [quest audit](instance-audit.md) and [evidence rules](decisions/007-instances.md).", "",
             "Map is the instance ID. Doors count recorded entrance choices, including wing and faction variants.",
             "Actors count NPCs and objects tagged to this instance. Bosses include optional, rare and event rows.",
             "Encounters count rows with a client encounter ID. Starts count page quests with an indoor starter.",
             "Gates include optional and source-only rules. Returns count evidenced paths requiring re-entry.",
             "Handoffs count direct indoor transitions. Zero indicates no matching evidence.", ""]
    fields = ("map", "doors", "wings", "npc", "objects", "bossRows", "encounters", "pages", "inside",
              "gates", "reentry", "handoffs")
    for kind in ("dungeon", "raid"):
        lines += [f"## {kind.title()}s", "",
                  "| Key | Map | Doors | Wings | NPCs | Objects | Bosses | Encounters | Pages | Starts | Gates | Returns | Handoffs |",
                  "|" + "---|" * (len(fields) + 1)]
        for key, instance in sorted(index.instances.items()):
            if instance["kind"] == kind:
                row = counts(instance)
                lines.append(f"| `{key}` | " + " | ".join(str(row[k]) for k in fields) + " |")
        lines.append("")
    lines += ["## Named outside the journal", ""]
    for key, lead in sorted(index.extras.items()):
        lines.append(f"- `{key}` has {lead['players']} players and {lead['reportedBosses']} bosses "
                     f"according to the guide. Source-only gate count is {len(lead['gates'])}.")
    return "\n".join(lines)


def load(root, directory):
    manifest = json.loads(inventory.REPORT.read_bytes())
    master = directory / "master.jsonl"
    archive = root / "Polestar-0.5.1.zip"
    require(inventory.digest(master) == manifest["sha256"]["master.jsonl"], "ledger digest changed")
    require(inventory.digest(archive) == catalogs.ARCHIVE, "archive digest changed")
    with ZipFile(archive) as z:
        summaries, pages, _ = journal.pages(z.read(JOURNAL).decode())
        actors, items, doors = spatial.read(z)
        extras = guide_raids(z)
        for name, kind in (("rare", "npc"), ("treasure", "object"), ("mount", "item"),
                           ("pet", "item"), ("recipe", "item"), ("tabard", "item")):
            text = z.read(f"Polestar_Codex/{name.title()}s1.lua").decode()
            for i, (_, fields) in catalogs.codex([text], name).items():
                if kind == "item":
                    require(i not in items, "duplicate item")
                    items[i] = tuple(spatial.item_sources(fields))
                else:
                    actor = Actor(kind, i)
                    require(actor not in actors, "duplicate actor")
                    actors[actor] = spatial.actor_data(kind, fields)
    require(not extras.keys() & pages.keys(), "raid needs reconciliation")
    require(len({s["map"] for s in summaries.values()}) == len(pages), "duplicate instance map")
    require(all(v.instance is None or v.instance in pages for v in actors.values()), "unknown actor instance")
    require(all(s.instance is None or s.instance in pages for v in items.values() for s in v), "source instance")
    geo, rows = Geography({}, actors, items, doors), {}
    with master.open(encoding="utf-8") as stream:
        for line in stream:
            row = json.loads(line)
            geo.add(row)
            rows[row["id"]] = row
    require(len(rows) == manifest["ledgerRows"], "quest loss")
    access = forge.decode(forge.read(root / "polestar", ACCESS))
    gates = access_rules(access, pages, pages.keys() | extras.keys())
    entries = forge.decode(forge.read(root / "polestar", DOORS))["entrances"]
    entrances = {e["key"]: e for e in entries}
    require(len(entries) == len(entrances) and entrances.keys() == pages.keys(), "entrance coverage")
    return Index(rows, geo, summaries, pages, extras, gates, entrances, access)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("directory", type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--instance")
    mode.add_argument("--report", action="store_true")
    parser.add_argument("--side", choices=["A", "H"], help="also review the page with only this faction known")
    args = parser.parse_args()
    index = load(args.root, args.directory)
    if args.report:
        require(not args.side, "use --side with --instance")
        print(report(index))
        raise SystemExit
    result = index.inspect(args.instance) if args.instance else index.coverage()
    if args.side:
        require(args.instance in index.instances, "readiness requires a journal page")
        graph, _ = graph_audit.load(args.directory)
        result["review"] = visits.readiness(result, graph, Snapshot(side=args.side))
    print(json.dumps(result, default=asdict, indent=2, allow_nan=False, sort_keys=True))

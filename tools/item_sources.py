"""Read-only Phase 10 lookup over pinned, local Polestar data. Never evaluate pack Lua."""
import argparse
from collections import defaultdict
from dataclasses import asdict, replace
import json
from pathlib import Path
import re
from zipfile import ZipFile

from . import catalogs, forge, inventory, spatial
from .acquisition import Band, Cost, Listing, Method, Use
from .catalogs import positive, require
from .model import Actor, Item, Quest

# All locators below are relative to these inputs. Never export the index to the addon.
INPUTS = {"archive": catalogs.ARCHIVE, "release": catalogs.RELEASE,
          "codex": "1.60.1.70888", "questdb": None, "forge": "1.60.1.71346",
          "disenchant": "1.60.1.70532", "rights": "review-only"}
GROUPS = {"item": 6, "mount": 1, "pet": 1, "recipe": 1, "tabard": 1}
CHANNELS = {182: "gather", 186: "gather", 393: "skinning", 356: "fishing", 333: "disenchant"}


def optional(value):
    return positive(int(value)) if value else None


def rate(value):
    return float(value) if value != "" else None


def codex_methods(fields, path):
    drops = {s.index: s for s in spatial.item_sources(fields)}
    for i, field in enumerate(fields[7:], 7):
        tag, parts = field[0], field[1:].split(",")
        n = 3 if tag in "vdcr" else 2
        require(tag in "do" or len(parts) == n + 1, "unexpected source tail")
        require(re.fullmatch("[acdgjlpqruwe]+", parts[n]), "unknown provenance")
        origin = dict(locator=f"{path}/{i}", provenance=parts[n])
        key, value = positive(int(parts[0])), parts[1]
        if tag in "do":
            s = drops[i]
            yield Method("drop" if tag == "d" else "object", via=s.actor, chance=rate(value),
                         requires=tuple(map(Quest, s.requires)), instance=s.instance, **origin)
        elif tag == "v":
            require(parts[2] in ("", "1"), "invalid stock flag")
            price = (Cost("copper", int(value)),) if value else ()
            yield Method("vendor", via=Actor("npc", key), price=price,
                         limited=True if parts[2] else None, **origin)
        elif tag == "q":
            require(value in ("", "1"), "invalid choice flag")
            yield Method("reward", via=Quest(key), choice=value == "1", **origin)
        elif tag == "g":
            yield Method("gift", via=Actor("npc", key), spell=int(value), **origin)
        elif tag == "c":
            yield Method("craft", spell=key, skill=int(value), rank=optional(parts[2]), **origin)
        elif tag == "r":
            yield Method("reputation", faction=key, standing=int(value),
                         via=Actor("npc", int(parts[2])) if parts[2] else None, **origin)
        elif tag == "p":
            yield Method("pvp", pvp_rank=key, via=Actor("npc", int(value)) if value else None, **origin)
        elif tag == "n":
            yield Method("container", via=Item(key), chance=rate(value), **origin)
        elif tag == "w":
            yield Method("world", min_level=key, max_level=int(value), **origin)


def questdb_methods(fields, path):
    # Q.GetItem uses two counted lists, then the remaining IDs are vendors.
    pos = 1
    for kind in ("npc", "object"):
        count = int(fields[pos])
        pos += 1
        require(0 <= count and pos + count * 2 <= len(fields), "QuestDB source count")
        for _ in range(count):
            yield Method("drop" if kind == "npc" else kind, f"{path}/{pos}",
                         Actor(kind, int(fields[pos])), chance=rate(fields[pos+1]))
            pos += 2
    for i in range(pos, len(fields)):
        yield Method("vendor", f"{path}/{i}", Actor("npc", int(fields[i])))


def method_key(row):
    via = row.via
    return row.channel, via.id if via else 0, row.spell or 0, row.locator


class Index:
    """Index by item ID. Preserve every source record, including conflicting rates."""

    def __init__(self):
        self.records = defaultdict(list)
        self.methods = defaultdict(list)
        self.uses = defaultdict(list)
        self.codex = {}
        self.quest_items = {}
        self.sellers = {}
        self.faction_side = {}
        self.quests = {}
        self.nodes = {}
        self.recipes = defaultdict(list)
        self.trainers = {}
        self.crafts = defaultdict(list)

    def add_quest(self, row):
        q = Quest(row["id"])
        require(q.id not in self.quests, "duplicate quest")
        sources = row.get("sources", {})
        self.quests[q.id] = sources.get("codex", {})
        for reader, source in sources.items():
            path = f"master.jsonl#{q.id}/sources/{reader}"
            for field in ("rewards", "choices"):
                for n, value in enumerate(source.get(field, ())):
                    item, count = value if reader == "forge" else (value, None)
                    self.methods[positive(item)].append(Method(
                        "reward", f"{path}/{field}/{n}", q, choice=field == "choices", count=count))
            for n, obj in enumerate(source.get("objectives", ())):
                ref = f"{path}/objectives/{n}"
                if obj["kind"] == "item":
                    self.uses[positive(obj["id"])].append(Use(
                        "objective", ref, q, count=obj.get("count")))
                for role in ("use", "madeFrom", "summon"):
                    for j, item in enumerate(obj.get(role, ())):
                        self.uses[positive(item)].append(Use(role, f"{ref}/{role}/{j}", q))
                if "reagent" in obj:
                    item, count, npc = obj["reagent"]
                    self.uses[positive(item)].append(Use("spent", ref+"/reagent", q, count=count, consumed=True))
                    # Lookup/Guide.lua names the collection NPC without stating a loot mechanic.
                    self.methods[item].append(Method("collect", ref+"/reagent", Actor("npc", npc)))
            for n, (kind, item) in enumerate(source.get("start", ())):
                if kind == "item":
                    self.uses[positive(item)].append(Use("start", f"{path}/start/{n}", q))
            for n, (item, count) in enumerate(source.get("bring", ())):
                self.uses[positive(item)].append(Use("bring", f"{path}/bring/{n}", q, count=count))
            for n, item in enumerate(source.get("handsOver", ())):
                self.uses[positive(item)].append(Use("handsOver", f"{path}/handsOver/{n}", q))
            if "endItem" in source:
                self.uses[positive(source["endItem"])].append(Use("endItem", f"{path}/endItem", q))

    def add_codex(self, group, item, fields):
        require(item not in self.codex and len(fields) >= 7, "duplicate or short item")
        match = re.fullmatch(r"\d*([nr]?)", fields[0])
        require(match, "unexpected status")
        status = {"n": "noSource", "r": "retired", "": None}[match[1]]
        path = f"codex/{group}/{item}"
        self.records[item].append(path)
        self.codex[item] = (status, path, *map(optional, fields[3:7]))
        self.methods[item].extend(codex_methods(fields, path))
        if group == "recipe" and fields[2]:
            self.recipes[positive(int(fields[2]))].append(item)

    def seller(self, row, header, reps):
        _, path, faction, standing, skill, rank = header
        side, after, npc = self.sellers.get(row.via, (None, None, None))
        purchase = row.channel in ("vendor", "pvp")
        if not purchase:
            faction = standing = skill = rank = None
        joins = [npc] if npc else []
        exact = [r for r in reps if r.via and r.via == row.via]
        if not exact and faction and side in ("A", "H") and self.faction_side.get(faction) not in (None, side):
            exact = [r for r in reps if r.via and self.faction_side.get(r.faction) == side]
        terms = {(g.faction, g.standing) for g in exact}
        if terms:
            faction, standing = next(iter(terms)) if len(terms) == 1 else (None, None)
            joins.extend(sorted(g.locator for g in exact))
        if path and (skill or faction):
            joins.append(path)
        return replace(row, side=side, after=after if purchase else None, skill=skill, rank=rank,
                       faction=faction, standing=standing, disputed_standing=len(terms) > 1, joins=tuple(joins))

    def listing(self, item):
        header = self.codex.get(positive(item), (None,) * 6)
        methods = self.methods.get(item, ())
        reps = [r for r in methods if r.channel == "reputation"]
        gates = {}
        for r in methods:
            if r.requires:
                require(gates.setdefault(r.via, r).requires == r.requires, "ambiguous source gate")
        result = []
        for row in methods:
            if row.channel in ("vendor", "gift", "pvp"):
                row = self.seller(row, header, reps)
            elif row.channel == "reward":
                q = self.quests.get(row.via.id, {})
                side = q.get("side")
                if "rewardGate" in q or side in ("A", "H"):
                    faction, standing = q.get("rewardGate", (None, None))
                    row = replace(row, faction=faction, standing=standing,
                                  side=side if side in ("A", "H") else None,
                                  joins=(f"master.jsonl#{row.via.id}/sources/codex",))
            elif row.channel in ("drop", "object"):
                if not row.requires and row.via in gates:
                    gate = gates[row.via]
                    row = replace(row, requires=gate.requires, joins=(gate.locator,))
                if row.via in self.nodes or (item, row.via) in self.nodes:
                    line, rank, ref = self.nodes.get(row.via, self.nodes.get((item, row.via)))
                    row = replace(row, channel=CHANNELS[line], skill=line, rank=rank, joins=row.joins+(ref,))
            result.append(row)
        uses = sorted(self.uses.get(item, ()), key=lambda u: (u.role, u.quest.id if u.quest else u.spell, u.locator))
        return Listing(Item(item), tuple(sorted(self.records.get(item, ()))), header[0],
                       self.quest_items.get(item), tuple(sorted(result, key=method_key)), tuple(uses))

    def inspect(self, item):
        listing = self.listing(item)
        spells = {r.spell for r in listing.methods if r.channel == "craft"}
        recipes = {s: {"items": sorted(self.recipes.get(s, ())), "trainers": self.trainers.get(s, ()),
                       "guideReagents": self.crafts.get(s, ())} for s in sorted(spells)}
        return {"inputs": INPUTS, **listing.lookup(), "recipes": recipes}


def guides(index, text):
    # Parse only the numeric fields of literal collect/craft goals. No Lua evaluation.
    for number, line in enumerate(text.splitlines(), 1):
        if "stepsSrc = " not in line or ("gather = " not in line and "reagents = " not in line):
            continue
        steps = json.loads(line.split("stepsSrc = ", 1)[1].removesuffix(","))
        for offset, goal in enumerate(steps.splitlines(), 1):
            ref = f"Polestar_Guides/Guides.lua#{number}/{offset}"
            if "gather = " in goal:
                item = re.match(r'\s*\{ t = "collect", item = (\d+),', goal)
                params = re.search(r'gather = \{ ([^{}]+) \}', goal)
                require(item and params, "invalid gathering goal")
                if "skillLine" not in params[1]:
                    continue  # level-only farm advice
                skill = re.search(r'rank = (\d+), skill = "[^"]+", skillLine = (\d+)$', params[1])
                require(skill, "bad gathering rank")
                rank, line_id = map(int, skill.groups())
                key = positive(int(item[1]))
                target = re.search(r'fromKind = "(npc|object)", fromId = (\d+)', goal)
                actor = Actor(target[1], int(target[2])) if target else None
                # Rank can differ by guide. Only join an otherwise unclassified fishing location.
                if actor and line_id == 356 and actor not in index.nodes:
                    prior = index.nodes.setdefault((key, actor), (line_id, rank, ref))
                    require(prior[:2] == (line_id, rank), "conflicting guide node")
                index.methods[key].append(Method(CHANNELS[line_id], ref, actor, skill=line_id, rank=rank))
            elif "reagents = " in goal:
                prefix, tail = goal.split("reagents = ", 1)
                spell = re.match(r'\s*\{ t = "craft", spell = (\d+),', prefix)
                inputs = re.match(r'\{ (.+?) \} \}', tail)
                require(spell and inputs, "bad crafting goal")
                parts = re.findall(r'\{ item = (\d+), itemName = "[^"]*", count = (\d+) \}', inputs[1]+" }")
                require(parts and len(parts) == inputs[1].count("{"), "unparsed craft input")
                key = positive(int(spell[1]))
                costs = tuple((positive(int(i)), positive(int(n))) for i, n in parts)
                index.crafts[key].append((ref, costs))
                for i, count in costs:
                    index.uses[i].append(Use("reagent", ref, spell=key, count=count, consumed=True))


def read_pack(index, z):
    def group(name, n=1):
        files = [z.read(f"Polestar_Codex/{name.title()}s{i}.lua").decode() for i in range(1, n+1)]
        return catalogs.codex(files, name)

    for name, count in GROUPS.items():
        for item, (_, fields) in group(name, count).items():
            index.add_codex(name, item, fields)
    for name, n in (("npc", 3), ("rare", 1)):
        for actor, (_, fields) in group(name, n).items():
            gates = [Quest(int(x[1:])) for x in fields[7:] if x.startswith("v")]
            require(len(gates) <= 1, "vendor gate")
            index.sellers.setdefault(Actor("npc", actor), (fields[2] or None, next(iter(gates), None),
                                                           f"codex/{name}/{actor}"))
    for number, (_, fields) in group("faction").items():
        index.faction_side[number] = {"": None, "Alliance": "A", "Horde": "H"}[fields[0]]

    text = z.read("Polestar_Codex/RecipeTrainers1.lua").decode()
    match = re.search(r'C.Register\("recipeTrainer", (".*"), nil, (\d+), (\d+)\)\s*$', text)
    require(match, "trainer registration")
    raw = catalogs.entries(json.loads(match[1]))
    require((min(raw), max(raw)) == (int(match[2]), int(match[3])), "trainer bounds")
    for spell, row in raw.items():
        index.trainers[spell] = tuple(map(positive, catalogs.numbers(row.removeprefix("\t"))))

    data = z.read("Polestar_QuestDB/Items.lua").decode()
    for item, fields in catalogs.questdb(data, "items").items():
        path = f"questdb/items/{item}"
        index.records[item].append(path)
        index.methods[item].extend(questdb_methods(fields, path))

    kinds = z.read("Polestar/Core/GatherData.lua").decode().split("kinds = {")[1].split("\n\t},")[0]
    for i, line in enumerate(kinds.strip().splitlines()):
        _, skill, rank, *objects = json.loads("[" + line.strip()[1:-2] + "]")
        require(objects and skill in (182, 186, 356), "invalid gathering kind")
        for number in objects:
            actor = Actor("object", number)
            require(actor not in index.nodes, "duplicate gathering object")
            index.nodes[actor] = (skill, positive(rank), f"Polestar/Core/GatherData.lua#kinds/{i}")
    guides(index, z.read("Polestar_Guides/Guides.lua").decode())


def read_release(index, repo):
    def table(name):
        data = forge.read(repo, f"forever-db/data/{name}.jsonl")
        for line in data.splitlines():
            yield forge.decode(line)

    for row in table("item"):
        item = positive(row["id"])
        index.records[item].append(f"forge/item/{item}")
        if "quest_item" in row:
            require(type(row["quest_item"]) is bool, "quest flag")
            index.quest_items[item] = row["quest_item"]
    for n, row in enumerate(table("item_source"), 1):
        actor = Actor(row["kind"], row["id"])
        channel = "drop" if actor.kind == "npc" else "object"
        index.methods[positive(row["item"])].append(Method(
            channel, f"forge/item_source.jsonl#{n}", actor, chance=rate(row.get("chance", ""))))

    bands = forge.decode(forge.read(repo, "data/disenchant.json"))["bands"]
    for n, band in enumerate(bands):
        for j, loot in enumerate(band["loot"]):
            gate = Band(band["class"], band["quality"], *band["ilvl"],
                        loot["min"], loot["max"], band.get("inferred", False))
            index.methods[positive(loot["item"])].append(Method(
                "disenchant", f"data/disenchant.json#bands/{n}/loot/{j}", skill=333,
                band=gate, chance=rate(loot["chance"])))


def load(root, directory):
    manifest = json.loads(inventory.REPORT.read_bytes())
    master = directory / "master.jsonl"
    archive = root / "Polestar-0.5.1.zip"
    require(inventory.digest(master) == manifest["sha256"]["master.jsonl"], "ledger digest changed")
    require(inventory.digest(archive) == catalogs.ARCHIVE, "archive digest changed")
    index = Index()
    with master.open(encoding="utf-8") as stream:
        for line in stream:
            index.add_quest(json.loads(line))
    require(len(index.quests) == manifest["ledgerRows"], "quest loss")
    with ZipFile(archive) as z:
        read_pack(index, z)
    read_release(index, root / "polestar")
    return index


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--item", type=int, required=True)
    args = parser.parse_args()
    print(json.dumps(load(args.root, args.directory).inspect(positive(args.item)),
                     sort_keys=True, indent=2, default=asdict, allow_nan=False))

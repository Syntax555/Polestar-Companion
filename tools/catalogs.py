"""Read the pinned Polestar 0.5.1 text packs without loading any addon code."""
import json
import re
from collections import Counter
from urllib.parse import unquote

RELEASE = "79cbcf04f8bce5496ad9e2faecb8aca1255f2cab"
ARCHIVE = "b0e25a8f6e8e354f6c16d5fda062148c34aa00df2f7819ff516dd3918150762b"
OBJECTIVES = dict(zip("kioes", ("kill", "item", "object", "event", "talk")))
KINDS = dict(zip("cpdrgvey", ("class", "profession", "dungeon", "raid",
                              "group-elite", "pvp", "event", "repeatable")))
ENTITIES = {"kill": "npc", "talk": "npc", "object": "object", "item": "item"}
FLAGS = {"d": "direct", "n": "unseen", "y": "repeatable", "b": "letter",
         "S": "seen", "w": "timedObjective"}
NUMBERS = {"x": "xp", "M": "money", "Q": "requiredSpell", "u": "parent",
           "E": "endItem", "V": "enterFirst"}
LISTS = {"c": "closedBy", "X": "excludedSpells", "A": "activePre", "T": "talkBefore",
         "r": "rewardGate", "G": "acceptGate"}


def require(ok, label):
    if not ok:
        raise ValueError(label)


def positive(n):
    require(type(n) is int and n > 0, f"invalid ID {n!r}")
    return n


def entries(text, key=int):
    rows = {}
    for line in text.strip("\n").split("\n"):
        raw, value = line.split("\t", 1)
        k = key(raw)
        if key is int:
            positive(k)
        require(k not in rows, f"duplicate ID {k}")
        rows[k] = value
    return rows


def questdb(text, group):
    # Reject anything between registrations. Each payload has an initial blank line.
    header, data = text.split('local R = Q.AddChunk\n')
    require("Q.AddChunk" in header and "\t" not in header, group)
    chunks = re.compile(r'R\("(\w+)", (\d+), (\d+), \[\[\n\n(.*?)\n\]\]\)\n', re.S)
    pos = 0
    rows = {}
    for match in chunks.finditer(data):
        require(pos == match.start() and match[1] == group, "unexpected QuestDB chunk")
        chunk = entries(match[4])
        require((min(chunk), max(chunk)) == (int(match[2]), int(match[3])), "QuestDB bounds")
        require(rows.keys().isdisjoint(chunk), "overlapping QuestDB chunks")
        rows.update(chunk)
        pos = match.end()
    require(pos == len(data) and rows, "unparsed QuestDB data")
    return {i: row.split(";") for i, row in rows.items()}


def codex(texts, group):
    rows = {}
    for text in texts:
        # These registrations use literals shared with JSON.
        args = text.split("C.Register(", 1)[1].rstrip()
        require(args.endswith(")"), "incomplete Codex registration")
        name, labels, data, *bounds = json.loads("[" + args[:-1] + "]")
        key = str if group == "instance" else int
        labels, data = entries(labels, key), entries(data, key)
        require(name == group and labels.keys() == data.keys(), "Codex names or group")
        require(bounds == ([] if key is str else [min(data), max(data)]), "Codex bounds")
        require(rows.keys().isdisjoint(data), "overlapping Codex chunks")
        for i, row in data.items():
            rows[i] = (labels[i].split("\t")[-1], row.split(";"))
    return rows


def search_ids(text):
    line, = [line for line in text.splitlines() if line.startswith('C.RegisterIndex("quest", ')]
    blob = line.removeprefix('C.RegisterIndex("quest", "').removesuffix('")')
    require(blob.startswith(r"\002"), "quest index")
    result = set()
    for entry in blob.split(r"\002")[1:]:
        match = re.fullmatch(r".*\\001(\d+),,,\d+\\n", entry)
        require(match, "quest search format")
        i = positive(int(match[1]))
        require(i not in result, "duplicate search ID")
        result.add(i)
    return result


def numbers(s):
    return [int(x) for x in s.removeprefix("{").split(",")] if s else []


def groups(values, width):
    require(len(values) % width == 0, f"incomplete group of {width}")
    return [values[i:i+width] for i in range(0, len(values), width)]


def compact(d):
    return {k: v for k, v in d.items() if v is not None and v != [] and v != ""}


def point(m, frame, x, y):
    require(frame in ("", "e", "l"), f"unexpected frame {frame}")
    # Deliberately keep out-of-bounds observations.
    return [positive(int(m)), frame or "l", float(x), float(y)]


def questdb_quest(fields):
    require(1 <= len(fields) <= 22 and fields[0].startswith("'"), "QuestDB quest layout")
    f = [""] + fields + [""] * (22 - len(fields))

    def refs(s):
        return [["npc" if n > 0 else "object", positive(abs(n))] for n in numbers(s)]

    q = {"title": unquote(f[1][1:]), "start": refs(f[7]) + [["item", n] for n in numbers(f[9])],
         "end": refs(f[8]), "side": {1: "A", 2: "H", 0: "unspecified"}[int(f[6] or 0)],
         "objectives": [], "raisedBy": groups(numbers(f[22]), 2)}
    for index, name in ((2, "level"), (3, "minLevel"), (4, "lowMask"), (5, "classes"),
                        (13, "zone"), (15, "skill"), (16, "holiday"), (18, "highMask"),
                        (20, "timeLimit")):
        if f[index]:
            q[name] = int(f[index])
    if f[4] and f[18]:
        q["races"] = int(f[4]) + (int(f[18]) << 32)
    for index, name in ((10, "any"), (11, "closedBy"), (17, "all"), (19, "handsOver"), (21, "doneBy")):
        q[name] = numbers(f[index])
    events = groups(f[14].removeprefix("{").split(",") if f[14] else [], 4)
    used = []
    if f[12]:
        values = [int(x) if x else None for x in f[12].removeprefix("{").split(",")]
        if len(values) % 3 == 2:  # trailing nil is elided by the packer
            values.append(None)
        for k, target, count in groups(values, 3):
            require(k in range(1, 6), "unknown objective")
            obj = {"kind": list(OBJECTIVES.values())[k-1], "count": count}
            if k != 4:
                obj["id"] = positive(target)
            elif target:
                require(1 <= target <= len(events), "bad event index")
                m, frame, x, y = events[target-1]
                obj["point"] = point(m, {"0": "e", "1": "l"}[frame], x, y)
                used.append(target)
            q["objectives"].append(compact(obj))
    require(sorted(used) == list(range(1, len(events)+1)), "orphan event point")
    return compact(q)


def codex_quest(title, f):
    require(len(f) >= 15, "Codex quest layout")
    q = {"title": title, "side": f[2] or "unspecified", "objectives": []}
    for i, name in enumerate(("level", "minLevel", None, "races", "classes", "zone")):
        if name and f[i]:
            q[name] = int(f[i])
    for key, offset, kinds in (("start", 6, ("npc", "object", "item")), ("end", 9, ("npc", "object"))):
        q[key] = [[kind, n] for j, kind in enumerate(kinds) for n in numbers(f[offset+j])]
    for i, name in enumerate(("all", "rewards", "choices", "any"), 11):
        q[name] = numbers(f[i])
    for field in f[15:]:
        code, tail = field[0], field[1:]
        if code in OBJECTIVES:
            target, count, text = tail.split(",", 2)
            obj = {"kind": OBJECTIVES[code], "text": bool(text)}
            if target:
                obj["id"] = positive(int(target))
            if count:
                obj["count"] = int(count)
            q["objectives"].append(obj)
        elif field in FLAGS:
            q[FLAGS[field]] = True
        elif code in NUMBERS:
            q[NUMBERS[code]] = int(tail)
        elif code in LISTS:
            q[LISTS[code]] = numbers(tail)
        elif code in ("h", "q", "v"):
            q[{"h": "how", "q": "acceptNote", "v": "rotation"}[code]] = bool(tail)
        elif code == "K":
            q["kind"] = KINDS[tail]
        elif code in ("l", "Z"):
            names = ("skill", "rank") if code == "l" else ("logArea", "logMap")
            for key, val in zip(names, tail.split(","), strict=True):
                if val:
                    q[key] = int(val)
        elif code in ("B", "R"):
            q["bring" if code == "B" else "rep"] = groups(numbers(tail), 2)
            if code == "R" and not tail:
                q["noRep"] = True
        elif code in "ptajmgfw":
            require(q["objectives"], "orphan objective modifier")
            obj = q["objectives"][-1]
            if code == "p":
                m, x, y, frame = tail.split(",")
                obj["point"] = point(m, frame, int(x)/10, int(y)/10)
            elif code == "w":
                obj.setdefault("elite", []).append(tail)
            elif field == "t":
                obj["tame"] = True
            else:
                obj[{"a": "use", "j": "reagent", "m": "summon", "g": "summonOn",
                     "f": "madeFrom"}[code]] = numbers(tail)
        else:
            raise ValueError(f"unknown Codex field {code!r}")
    return compact(q)


def questdb_entity(kind, f):
    if kind == "item":
        sources = []
        i = 1
        for source in ("npc", "object"):
            count = int(f[i])
            i += 1
            for _ in range(count):
                sources.append((source, positive(int(f[i]))))
                i += 2  # chance can be unknown
        sources.extend(("npc", positive(int(n))) for n in f[i:])
        return {"sources": sources}
    pts = []
    i = 1
    while i < len(f):
        m, frame, n = f[i:i+3]
        i += 3
        for _ in range(int(n)):
            x, y, radius = f[i:i+3]
            pts.append(point(m, {"0": "e", "1": "l"}[frame], x, y) + [float(radius)])
            i += 3
    return {"points": pts}


def codex_entity(kind, f):
    # Source-specific tails follow the spawn groups. A vendor gate is a quest reference.
    if kind == "item":
        sources, gated, rewards = [], [], []
        status = {"r": "retired", "n": "noSource"}.get(f[0][-1:])
        for field in f[7:]:
            tag, parts = field[0], field[1:].split(",")
            require(tag in "vdoqgcrpnw", "unknown item source")
            if tag == "q":
                rewards.append(positive(int(parts[0])))
            if tag in "vdo":
                sources.append(("object" if tag == "o" else "npc", positive(int(parts[0]))))
            if tag in "do":
                gate = 4 if tag == "d" else 3
                if len(parts) > gate:
                    gated.extend(numbers(unquote(parts[gate])))
        return compact({"sources": sources, "requires": gated, "fromQuest": rewards,
                        "status": status, "sourceTypes": dict(Counter(x[0] for x in f[7:]))})
    result = {"points": []}
    if kind == "npc" and f[4]:
        result["instance"] = unquote(f[4])
    for field in f[7 if kind == "npc" else 2:]:
        if not field:
            continue
        if field[0].isdigit():
            m, frame, *coords = field.split(",")
            for x, y in groups(coords, 2):
                result["points"].append(point(m, frame, float(x)/10, float(y)/10))
        elif field.startswith("v"):
            result["vendorAfter"] = positive(int(field[1:]))
        elif field.startswith("i"):
            result["instance"] = unquote(field[1:])
        elif field.startswith("z"):
            heights = field[1:].split(",")
            require(len(heights) == len(result["points"]), "height count mismatch")
            result["heights"] = sum(bool(x) for x in heights)
        else:
            require(field[0] in "cwtm", "unparsed entity extension")
    return result


def auxiliary(z, add):
    # These are positive reference channels only. Neither implies an available quest.
    for path in sorted(z.namelist()):
        if re.fullmatch(r"Polestar_\w{4}/Names\.lua", path):
            text = z.read(path).decode()
            seen = set()
            chunks = re.findall(r'R\("quest", (\d+), (\d+), \[\[\n\n(.*?)\n\]\]\)', text, re.S)
            require(len(chunks) == text.count('R("quest",'), "unreadable quest names")
            for lo, hi, data in chunks:
                labels = entries(data)
                require(seen.isdisjoint(labels) and (min(labels), max(labels)) == (int(lo), int(hi)),
                        "locale bounds")
                seen.update(labels)
                for i in labels:
                    add(i, "locale", path[9:13])
        if re.fullmatch(r"Polestar_Guides(?:_Alliance|_Horde)?/Guides\.lua", path):
            text = z.read(path).decode()
            # Include deferred stepsSrc literals. Do not interpret Lua, conditions or quest prose.
            keys = r"\b(quest|q|pre|preAll|closedBy) = "
            fields = re.findall(keys + r"(\d+|\{ [\d, ]+ \})", text)
            require(len(fields) == len(re.findall(keys, text)), "guide reference layout")
            counts = Counter((int(n), key) for key, values in fields for n in re.findall(r"\d+", values))
            for (i, key), count in counts.items():
                add(i, "guide", [path.split("/")[0], key, count])

    text = z.read("Polestar_ItemDB/Forever.lua").decode()
    for name, count in (("quests", 1230), ("src", 2151)):
        block = text.split("\n" + name + " = {\n")[1].split("\n},")[0]
        rows = entries("\n".join(line for line in block.splitlines() if "\t" in line))
        require(len(rows) == count, "gear coverage")
        for i, row in rows.items():
            if name == "quests":
                head, choices, items, _ = row.split("|", 3)
                keys = ("level", "req", "side", "area", "races", "classes", "dungeon")
                rec = dict(zip(keys, map(int, head.split()), strict=True))
                add(i, "gearQuest", dict(rec, choices=numbers(choices), items=numbers(items)))
            else:
                for token in row.split():
                    if token.startswith("q"):
                        add(int(token[1:]), "gearSource", i)

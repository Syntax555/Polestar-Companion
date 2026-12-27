"""Read the pinned Codex dungeon pages as literals. Never execute Lua or a page string."""
import json
import re


def literal(text):
    """Only field maps, arrays, JSON strings, booleans and numbers occur in these pages."""
    decoder = json.JSONDecoder()
    key = re.compile(r'(\w+)=|\["([\w-]+)"\]=|\[(\d+)\]=')

    def value(i):
        if text[i] != "{":
            return decoder.raw_decode(text, i)
        i += 1
        table = {} if key.match(text, i) else []
        while text[i] != "}":
            if isinstance(table, dict):
                m = key.match(text, i)
                if not m:
                    raise ValueError("mixed dungeon table")
                name = m[1] or m[2] or int(m[3])
                if name in table:
                    raise ValueError(f"duplicate dungeon key {name}")
                table[name], i = value(m.end())
            else:
                item, i = value(i)
                table.append(item)
            if text[i] == "}":
                break
            if text[i] != ",":
                raise ValueError(f"bad dungeon delimiter {text[i-40:i+40]}")
            i += 1
        return table, i + 1

    result, end = value(0)
    if end != len(text):
        raise ValueError("unparsed dungeon data")
    return result


def pages(text):
    metadata, payload = text.split('D.Register("dungeon", {\n')
    summaries, pages = payload.removesuffix('})\n').split('}, {\n')
    sections = []
    for section in (summaries, pages):
        entries = {}
        for line in section.splitlines():
            match = re.fullmatch(r'(?:\["([\w-]+)"\]|(\w+))=(.+),', line)
            if not match:
                raise ValueError("bad journal entry")
            key = match[1] or match[2]
            if key in entries:
                raise ValueError(f"duplicate journal entry {key}")
            raw = match[3]
            if raw.startswith('"'):
                raw = json.loads(raw).removeprefix('return ')
            entries[key] = literal(raw)
        sections.append(entries)
    summaries, pages = sections
    if summaries.keys() != pages.keys() or len(pages) != 35:
        raise ValueError("journal pages differ")
    marks = re.findall(r'([AH]) = "([^"]+)"', metadata)
    if [side for side, _ in marks] != ["A", "H"]:
        raise ValueError("journal faction lists")
    return summaries, pages, marks


def quest_record(row):
    """Keep distinct page-specific facts. A page may select just one of several givers."""
    rec = {k: row[k] for k in ("inside", "direct", "chain", "closedBy", "after", "afterAny",
                                "goal", "faction", "level", "minLevel") if k in row}
    for key in ("start", "finish", "startItem"):
        if key in row:
            ref = row[key]
            rec[key] = {k: v for k, v in ref.items() if k in ("kind", "id", "inside", "map", "x", "y", "f")}
    if "objectives" in row:
        rec["objectives"] = [{k: v for k, v in o.items() if k in ("k", "id", "n")}
                             for o in row["objectives"]]
    return rec


def associations(text, instances):
    summaries, records, marks = pages(text)
    if summaries.keys() != instances.keys():
        raise ValueError("unmatched instance keys")
    for key, page in records.items():
        if int(instances[key][1][3]) != summaries[key]["map"]:
            raise ValueError("instance map mismatch")
        for quest in page["quests"]:
            yield quest["id"], key, "page", quest_record(quest)
        for qid, quest in (page["chain"] or {}).items():
            if qid != quest["id"]:
                raise ValueError("chain quest key mismatch")
            yield qid, key, "chain", quest_record(quest)
        for boss in page["bosses"]:
            for q in boss["quests"]:
                yield q["id"], key, "boss", {k: v for k, v in (
                    ("npc", boss.get("npc")), ("object", boss.get("object")),
                    ("item", q.get("item"))) if v is not None}
        for gate in page.get("attunement", []):
            for qid in gate["goal"]:
                yield qid, key, "attunementGoal", {"gate": gate["id"]}
            for step in gate["steps"]:
                if step["kind"] == "quest":
                    yield step["id"], key, "attunementStep", quest_record(step)
    for side, entries in marks:
        for entry in entries.split(";"):
            qid, key, *tail = entry.split(":")
            if key not in records or (len(tail) > 1 and tail[1:] != ["b"]):
                raise ValueError("unknown journal mark")
            details = {"side": side}
            if tail:
                details.update(forQuest=int(tail[0]), breadcrumb=len(tail) == 2)
            yield int(qid), key, "mark", details

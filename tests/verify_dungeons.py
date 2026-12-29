"""Verify Phase 18 trace inputs against the pinned journal and three quest catalogs."""
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import addon, instances
from tools.catalogs import require
from tools.model import Actor


def check_page(q, page, row, name):
    label = f"{name} journal comparison for {q}"
    require(page["minLevel"] == row["minLevel"] and page["faction"] == row["side"], label)
    for endpoint, field in (("start", "start"), ("finish", "end")):
        actor = page[endpoint]
        require(actor["inside"] is False and row[field] == [[actor["kind"], actor["id"]]], label)
    if q in (1654, 1806, 95036):
        require(row["classes"] == 2 and row["races"] == (16 if q == 95036 else 5), label)
    actual = [(o.get("n", n), o["kind"], o.get("id")) for n, o in enumerate(row.get("objectives", ()), 1)]
    expected = [(n, o["k"], o.get("id")) for n, o in enumerate(page.get("objectives", ()), 1)]
    require(actual == expected, label)
    # QuestDB omits the opaque event's count. Do not silently fill it in.
    for source, target in zip(row.get("objectives", ()), page.get("objectives", ())):
        if source["kind"] != "event":
            require(source["count"] == target.get("n", 1), f"{label} objective quantity")


def check_sources(index, pages):
    # Verify the exact data used by the packaged Lua scenarios. Trace levels
    # are quest gates, independent of recommended party levels or guide order.
    result = subprocess.run(["lua5.1", "tests/dungeons.lua", addon.SOURCE, "--facts"],
                            cwd=addon.ROOT, check=True, text=True, capture_output=True)
    by_map = {d["map"]: d for d in pages}
    pages = {q: p for dungeon in by_map.values() for q, p in dungeon["pages"].items()}
    expected = {(q, 1) for q in pages.keys() | {389, 7938}} - {(95036, 1)}
    expected.update({(387, 2), (387, 3), (95036, 2)})
    checks = [(303, 22, 0), (392, 16, 391), (2041, 15, 0)]
    for line in result.stdout.splitlines():
        m, q, slot, level, before, npc, zone, actor, encounter, item = map(int, line.split())
        dungeon = by_map[m]
        expected.remove((q, slot))
        checks.append((q, level, before))
        if q in (389, 7938):
            require((m, npc) == ((34, 1646) if q == 389 else (36, 0)), "linked quest scope")
            continue
        page = dungeon["pages"][q]
        if npc:
            require((page["start"]["kind"], page["start"]["id"]) == ("npc", npc), f"pickup {q}")
        if zone:
            require(page["start"]["map"] == zone, f"pickup map {q}")
        if actor:
            require(any(w["via"] == Actor("npc", actor) and (w["slot"] or 1) == slot for w in page["work"]),
                    f"objective actor {q}.{slot}")
        if encounter:
            require(any(b.get("npc") == actor and b.get("encounter") == encounter
                        for b in dungeon["bosses"]), f"encounter {q}")
        if item:
            require(page["startItem"]["id"] == item, f"starter {q}")
    require(not expected, "missing trace rows")
    for q, level, before in checks:
        sources = index.rows[q]["sources"]
        require(sources.keys() == {"codex", "forge", "questdb"}, f"missing catalog for {q}")
        for name, row in sources.items():
            require(row["minLevel"] == level and not row.get("all") and
                    row.get("any", []) == ([before] if before else []), f"{name} gate for {q}")
            if q in pages:
                check_page(q, pages[q], row, name)
            elif q in (389, 392):
                start, end = (1646, 1719) if q == 389 else (1719, 1646)
                require(row["start"] == [["npc", start]] and row["end"] == [["npc", end]], "Stormwind")
            elif q == 7938:
                require(row["start"] == [["item", 19424]] and row["end"] == [["object", 180024]]
                        and row.get("repeatable") is (None if name == "questdb" else True), "7938")


def verify(root, directory):
    index = instances.load(root, directory)
    dm, stock = (index.instances[key] for key in ("deadmines", "stormwind-stockade"))
    require((dm["map"], stock["map"]) == (36, 34), "dungeon maps")
    require(set(stock["pages"]) == {377, 378, 386, 387, 388, 391} and set(dm["pages"]) ==
            {166, 167, 168, 214, 373, 1654, 1806, 2040, 92753, 95036}, "trace scope")
    check_sources(index, (dm, stock))
    dusk = stock["pages"][377]
    require(dusk["start"] == dusk["finish"] and (dusk["start"]["id"], dusk["start"]["map"]) == (270, 1431),
            "Duskwood pickup and return")

    # Check encounter scope explicitly. Optional journal rows need no encounter ID.
    def bosses(dungeon):
        return {b["npc"]: b.get("encounter") for b in dungeon["bosses"]}

    optional = {b["npc"]: b.get("encounter") for b in dm["bosses"] if b.get("role") == "optional"}
    require(bosses(dm)[639] == 2747 and optional == {642: None, 1725: None}, "Deadmines bosses")
    require(bosses(stock) == {1696: 2756, 1666: 2757, 1717: 2758, 1663: 2759, 1716: 2760, 1720: None},
            "Stockade encounters")
    require({q for q, page in dm["pages"].items() if not page["work"]} == {167, 168, 1806, 92753},
            "outer mine, follow-up or unplaced event misclassified")
    for q, slot in ((1654, 1), (95036, 2)):
        require([(w["slot"], w["id"], w["via"]) for w in dm["pages"][q]["work"]] ==
                [(slot, 6994, Actor("npc", 641))], f"Paladin objective {q}")

    # Off-page item links indicate possible sources. Preserve the lone direct turn-in.
    for dungeon, total, expected in ((dm, 41, [(7938, "turnin", Actor("object", 180024))]), (stock, 39, [])):
        other = dungeon["otherWork"]
        direct = [(q, w["role"], w["via"]) for q, work in other.items() for w in work if w["role"] != "item"]
        require(len(other) == total and direct == expected, f'{dungeon["key"]} additional work')
    require(len(dm["otherWork"].keys() & stock["otherWork"].keys()) == 21, "shared item candidates")
    print("PASS 16 journal quests, Stormwind handoffs, level and class gates, boss IDs and 59 off-page IDs")


if __name__ == "__main__":
    verify(*map(Path, sys.argv[1:]))

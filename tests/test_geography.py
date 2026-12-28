"""Reduced numerical fixtures from Polestar 0.5.1. Full sources in verify_clusters.py."""
from dataclasses import replace
from pathlib import Path
import tempfile
import unittest

from tools import clusters, model as m, spatial, walks
from tools.geography import Geography, Placement, Work
from tools.spatial import ActorData, Spot


def record(q, **fields):
    return {"id": q, "sources": {"codex": fields}}


def item(i, point=None):
    return {"kind": "item", "id": i, **({"point": point} if point else {})}


def supplies(*fields):
    return tuple(spatial.item_sources([""] * 7 + list(fields)))


def empty(actors=None, items=None, doors=None):
    return Geography({("era", 1429): 0, ("live", 1429): 0}, actors or {}, items or {}, doors or {})


def elwynn(x, y, z=None):
    return Spot(m.Location.from_percent(1429, "e", x, y), z)


def mines():
    g = empty(items={981: supplies("d327,58.75,,lqp"), 773: supplies("d476,9.09,,lqp")})
    g.add(record(47, objectives=[item(773, [1429, "l", 40, 80.6])]))
    g.add(record(87, start=[["npc", 247]], end=[["npc", 246]], objectives=[item(981)]))
    g.add(record(91723, objectives=[{"kind": "kill", "id": 476}]))
    g.doors.update({"mine/57": (elwynn(39.5, 82.4),), "mine/54": (elwynn(61.6, 54.1),)})
    for q, key, slot, point in ((87, "mine/57", 21118, elwynn(41.71, 78.03, 12.8)),
                                (91723, "mine/54", 21302, elwynn(61.15, 49.26, 62.2))):
        work, = (w for w in g.quests[q] if w.slot)
        g.place(work, Placement(f"{clusters.GUIDE}:{slot}", (point,), (key,)))
    return g


class GeographyTests(unittest.TestCase):
    def test_real_mines_are_separate_and_require_the_correct_door_and_floor(self):
        g = mines()
        for q, area, start, end, yards, n, z in (
            (87, 57, (39.5, 82.4), (41.71, 78.03, 12.8), 186.115, 25, 14.389),
            (91723, 54, (61.6, 54.1), (61.15, 49.26, 62.2), 138.956, 17, 62.681),
        ):
            key = f"mine/{area}"
            query = clusters.inspect(g, key)
            row, = query["work"]
            self.assertEqual(row["quest"], q)
            self.assertIsNone(row["walk"])
            walk = dict(area=area, start=(1429, "e", *start), target=(1429, "e", *end),
                        yards=yards, points=n, end_z=z)
            for change in (dict(area=54 if area == 57 else 57), dict(start=(1429, "l", *start)),
                           dict(target=(1429, "e", *end[:2], None)), dict(points=2), dict(yards=float("nan"))):
                with self.assertRaises(ValueError):
                    g.attach_walk(q, walk | change)
            g.attach_walk(q, walk)
            self.assertEqual(clusters.inspect(g, key)["work"][0]["walk"]["points"], n)
        self.assertEqual(len(g.by_area["region/0"]), 3)
        self.assertEqual(len(g.by_area["zone/1429"]), 3)
        # 476 may drop quest 47's item. It does not relocate the task.
        jasper = clusters.inspect(g, "mine/54")
        self.assertEqual([x["work"]["quest"] for x in jasper["possibleDrops"]], [47])
        self.assertEqual([x["quest"] for x in jasper["work"]], [91723])

    def test_actor_namespaces_and_gated_item_start(self):
        g = mines()
        g.add(record(37, end=[["object", 55]]))
        g.add(record(7481, objectives=[{"kind": "object", "id": 179544}]))
        g.supplies[247816] = supplies("o562114,100,lq")
        g.add(record(91732, objectives=[item(247816)]))
        g.supplies[16790] = supplies("d4802,33,,lqpw,6563")
        g.add(record(6564, start=[["item", 16790]]))
        for kind, number, verb, quest in (("npc", 247, "pickup", 87), ("npc", 246, "turnin", 87),
                                          ("npc", 327, "drop", 87), ("npc", 476, "kill", 91723),
                                          ("object", 55, "turnin", 37), ("object", 179544, "object", 7481),
                                          ("object", 562114, "loot", 91732)):
            self.assertEqual({w.quest for w in g.by_actor[m.Actor(kind, number)][verb]}, {quest})
        self.assertNotIn(m.Actor("npc", 55), g.by_actor)
        drop, = clusters.inspect_actor(g, m.Actor("npc", 4802))["relations"]["drop"]
        self.assertEqual((drop["quest"], drop["role"], drop["links"][0]["requires"]), (6564, "pickup", (6563,)))

    def test_no_outdoor_spawn_leaks_into_a_wing(self):
        # Object 142145 also spawns outside Dire Maul on several maps.
        obj = m.Actor("object", 142145)
        exterior = Spot(m.Location.from_percent(1419, "e", 62.8, 56))
        g = empty({obj: ActorData((exterior,), "dire-maul", "east")}, {11514: supplies("o142145,,l")})
        g.add(record(4105, objectives=[item(11514)]))
        wing = clusters.inspect(g, "wing/dire-maul/east")
        self.assertEqual(wing["work"][0]["placements"][0]["spots"], [])
        self.assertEqual(clusters.inspect(g, "zone/1419")["work"][0]["quest"], 4105)
        self.assertFalse(g.by_area.get("region/0"))  # no frame declared in this slice
        self.assertIn(("era", 1419), g.unmapped)

    def test_alternatives_and_conflicts_survive_permutation(self):
        facts = {"codex": [{"kind": "event", "id": 4103, "point": [1412, "l", 39.5, 44.1]}],
                 "forge": [{"kind": "talk", "n": 2, "id": 4103}],
                 "questdb": [{"kind": "event", "point": [1412, "l", 39.5, 44.1]}]}
        def query(keys):
            g = empty()
            g.add({"id": 9264, "sources": {k: {"objectives": [item(22892)] + facts[k]} for k in keys}})
            talk, = g.by_actor[m.Actor("npc", 4103)]["talk"]
            self.assertEqual(talk.slot, 2)
            self.assertEqual(len(g.quests[9264]), 4)
            self.assertEqual(len(g.origins[Work(9264, "item", 1, m.Item(22892))]), 3)
            return clusters.inspect_quest(g, 9264)
        self.assertEqual(query(facts), query(reversed(facts)))

    def test_unknown_does_not_invent_coordinates(self):
        g = empty()
        g.add({"id": 2955, "sources": {}})
        self.assertTrue(clusters.inspect_quest(g, 2955)["inLedger"])
        self.assertFalse(clusters.inspect_quest(g, 2955)["primary"])
        self.assertFalse(clusters.inspect_quest(g, 87)["inLedger"])
        self.assertFalse(clusters.inspect(g, "mine/57")["known"])
        self.assertEqual(g.by_area, {})
        with self.assertRaises(ValueError):
            g.add(record(2955))
        with self.assertRaises(ValueError):
            g.place(Work(87, "item", 1, m.Item(981)), Placement("test", ()))
        with self.assertRaises(ValueError):
            Work(87, "item", 1, m.Actor("npc", 327))

    def test_alternate_event_spots_are_not_averaged(self):
        g = empty()
        g.add({"id": 62, "sources": {name: {"objectives": [{"kind": "event", "point": [1429, "e", x, y]}]}
                                    for name, x, y in (("codex", 39.5, 80.3), ("questdb", 40.6, 82.3))}})
        work, = g.quests[62]
        self.assertEqual({s for p in g.places[work] for s in p.spots}, {elwynn(39.5, 80.3), elwynn(40.6, 82.3)})
        self.assertNotIn("mine/57", g.by_area)
        self.assertFalse(g.walks)

    def test_curated_anchors_are_faction_scoped_proposals(self):
        g = empty()
        g.add(record(151, objectives=[item(1528, [1436, "l", 46, 38.3])]))
        row = dict(id="621-westfall-oats-on-the-sack", quest=151, objective=1, faction="Alliance",
                   at=dict(map=1436, x=56.9, y=20.7, frame="era"),
                   note="Reduced fixture", source=[dict(kind="pfquest", ref="object 2724")])
        g.corrections([row])
        edit, = g.edits[151]
        self.assertEqual(edit.faction, "Alliance")
        work, = g.matches(edit)
        original, = g.places[work]
        self.assertEqual(original.spots[0].location.frame, "live")
        self.assertEqual(edit.points[0].location.frame, "era")
        self.assertFalse(g.matches(replace(edit, objective="complete")))
        for mutation in (dict(source=[]), dict(faction="other"), dict(quest=2955), dict(objective=0),
                         dict(at=row["at"] | {"frame": "world"}), dict(path={})):
            with self.assertRaises(ValueError):
                g.corrections([row | mutation | {"id": "test mutation"}])

    def test_search_path_is_ordered_and_does_not_establish_a_walk(self):
        g = empty()
        g.add(record(7729, objectives=[{"kind": "kill", "id": 5846}]))
        points = [[43.12, 40.38], [44.79, 51.93], [34.28, 46.33], [40.52, 51.14], [40.6, 53.6]]
        row = dict(id="searing-surface-taskmasters", quest=7729, objective=1, faction="Alliance",
                   path=dict(map=1427, frame="era", points=points),
                   note="Reduced fixture", source=dict(kind="client", ref="5846"))
        g.corrections([row])
        proposal, = clusters.inspect_quest(g, 7729)["proposals"]
        self.assertEqual([p["x"] for p in proposal["points"]], [x / 100 for x, _ in points])
        self.assertFalse(g.walks)
        with self.assertRaises(ValueError):
            g.corrections([row])
        with self.assertRaises(ValueError):
            g.corrections([row | {"path": row["path"] | {"points": points[:1]}}])
        self.assertEqual(len(g.edits[7729]), 1)

    def test_reject_unverified_archive_and_executable_guide(self):
        with tempfile.TemporaryDirectory() as tmp:
            (Path(tmp) / "Polestar-0.5.1.zip").write_bytes(b"wrong")
            with self.assertRaisesRegex(ValueError, "pinned"):
                walks.verify(Path(tmp))
            (Path(tmp) / "master.jsonl").write_text("{}")
            with self.assertRaisesRegex(ValueError, "ledger digest"):
                clusters.load(Path(tmp), Path(tmp))
        with self.assertRaises(ValueError):
            clusters.goal('{ t = "goto", map = load() },')
        with self.assertRaises(ValueError):
            clusters.guide_work(mines(), {"t": "complete", "quest": 87})

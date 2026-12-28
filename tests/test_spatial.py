"""Reduced numeric fixtures from Polestar 0.5.1 Codex records."""
import unittest

from tools import spatial
from tools.model import Actor, Location


class Spatial(unittest.TestCase):
    def test_spawn_order_and_vertical_evidence(self):
        # NPCs 327, 476 and 240 in Elwynn. The last has a blank frame.
        goldtooth = spatial.actor_data("npc", [""] * 7 + ["1429,e,417,780", "z12.8", "c1"])
        self.assertEqual(goldtooth.points,
                         (spatial.Spot(Location.from_percent(1429, "e", 41.7, 78), 12.8),))
        spawns = spatial.actor_data("npc", [""] * 7 + ["1429,e,635.3,583.2,612.6,516.6", "z65.3,57.6"])
        self.assertEqual([p.z for p in spawns.points], [65.3, 57.6])
        self.assertAlmostEqual(spawns.points[1].location.x, 0.6126)
        marshal = spatial.actor_data("npc", [""] * 7 + ["1429,,421,659", "z56.8"])
        self.assertEqual(marshal.points[0].location.frame, "live")
        tools = spatial.actor_data("object", ["", "", "1429,e,612,516"])  # 562114
        self.assertIsNone(tools.points[0].z)

    def test_raw_outlier_not_clamped_or_reassigned(self):
        # NPC 8964 has two valid positions and one Y outside the map.
        row = spatial.actor_data("npc", [""] * 7 + [
            "1428,e,291.4,291.5,292,336", "1427,e,357.3,1008.5", "z298.6,,298.6", "c3"])
        self.assertEqual([p.z for p in row.points], [298.6, None])
        outside, = row.outside
        self.assertEqual(outside[:3], (2, 1427, "e"))
        self.assertEqual(outside[4:], (100.85, 298.6))

    def test_bad_evidence_fails_closed(self):
        for tail in (["z12.8,12.8"], ["zinf"], ["z12.8", "z12.8"], ["wwest"]):
            with self.assertRaises(ValueError):
                spatial.actor_data("npc", [""] * 7 + ["1429,e,417,780"] + tail)
        with self.assertRaises(ValueError):
            spatial.actor_data("object", ["", "", "1429,e,nan,516"])
        with self.assertRaises(ValueError):
            tuple(spatial.item_sources([""] * 7 + ["d4802,33,,lqpw,0"]))

    def test_drop_sources_preserve_index_gate_and_instance(self):
        # Item 13468's vendor, drop and object compete. Only two yield actor work.
        fields = [""] * 7 + ["v263384,4000,,l", "d11447,,,qp", "o176589,100,lqp"]
        rows = list(spatial.item_sources(fields))
        self.assertEqual([(r.actor, r.index) for r in rows], [(Actor("npc", 11447), 8),
                                                               (Actor("object", 176589), 9)])
        for field, gate, instance in (("d4802,33,,lqpw,6563", (6563,), None),
                                      ("d10374,,blackrock-spire,qp", (), "blackrock-spire"),
                                      ("o141979,3.5,lqp,,uldaman", (), "uldaman")):
            src, = spatial.item_sources([""] * 7 + [field])
            self.assertEqual((src.requires, src.instance), (gate, instance))

    def test_wings_and_alternate_doors(self):
        boss = spatial.actor_data("npc", [""] * 4 + ["scarlet-monastery", "", "", "wcathedral"])
        self.assertEqual((boss.instance, boss.wing, boss.points), ("scarlet-monastery", "cathedral", ()))
        obj = spatial.actor_data("object", ["", "", "idire-maul", "wwest"])
        self.assertEqual((obj.instance, obj.wing), ("dire-maul", "west"))
        main, alternate = spatial.entrances("1416,88,596,,,1416,147,630")
        self.assertIsNone(main.faction)
        self.assertEqual(alternate.faction, "A")
        self.assertAlmostEqual(alternate.location.x, 0.147)
        self.assertEqual(next(spatial.entrances("1426,220,387,,,248")).z, 248.0)
        # Mutation of the same Gnomeregan record. A corpse return point is not a door.
        self.assertFalse(tuple(spatial.entrances("1426,220,387,,a,248")))
        self.assertFalse(tuple(spatial.entrances("")))

"""Reduced 0.5.1 records. Item observations, skill states and offers are synthetic."""
from dataclasses import replace
import json
from pathlib import Path
import tempfile
import unittest

from tools import acquisition as a, item_sources as src, model as m
from tools.graph import Snapshot

FISH = m.Item(787)
NPC = m.Actor("npc", 1678)
FIXTURE = m.Source("synthetic", "phase10", None, "1", "blocked")
READ = a.Observed(FISH, m.Scope("character", "fixture"),
                  m.Evidence(FIXTURE, "fixture", "mock", "confirmed", "native", 1),
                  item_class=0, bind_type=0, exchange_allowed=True)
FISH_FIELDS = ["1", "1", "", "", "", "", "", "v1678,25,,qp", "c7752,185,1,e"]


def fish():
    index = src.Index()
    index.add_codex("item", FISH.id, FISH_FIELDS)
    index.sellers[NPC] = ("A", None, "codex/npc/1678")
    return index.listing(FISH.id)


def offer(channel, **values):
    via = NPC if channel == "vendor" else None
    data = dict(key="row", stock=10, price=(a.Cost("copper", 25),), lot=1, current=True, complete=True)
    return a.Offer(m.Supply(FISH, channel, via), **(data | values))


def quote(row, observed=READ, **player):
    result = fish().lookup(Snapshot(**player), replace(observed, offers=(row,)))
    return result["offers"][0][1]


class Acquisition(unittest.TestCase):
    def test_tradeable_bound_unknown_and_restricted(self):
        for channel in ("auction", "trade"):
            row = offer(channel, bound=False)
            for bind, expected in ((0, "candidate"), (2, "candidate"), (3, "candidate"),
                                   (1, "blocked"), (4, "blocked"), (None, "unknown"), (99, "unknown")):
                self.assertEqual(quote(row, replace(READ, bind_type=bind)).state, expected)
            self.assertEqual(quote(row, replace(READ, item_class=12)).state, "blocked")
            self.assertEqual(quote(row, replace(READ, item_class=None)).state, "unknown")
            self.assertEqual(quote(row, replace(READ, exchange_allowed=False)).state, "blocked")
            self.assertEqual(quote(row, replace(READ, exchange_allowed=None)).state, "unknown")
            self.assertEqual(quote(replace(row, bound=True), replace(READ, bind_type=2)).state, "blocked")
        self.assertIn("offeredCopy", quote(offer("trade")).unknown)
        self.assertEqual(quote(offer("auction")).state, "candidate")
        self.assertEqual(fish().lookup()["exchange"].state, "unknown")

    def test_quest_flag_and_binding_do_not_erase_owned_stock(self):
        result = replace(fish(), quest_item=True).lookup(
            observed=replace(READ, bags=1, offers=(offer("auction"),)))
        self.assertIn("questItem", result["offers"][0][1].blocked)
        self.assertEqual(result["deficit"], 0)
        self.assertTrue(fish().lookup(observed=replace(READ, bind_type=4))["questItem"])
        self.assertIsNone(fish().lookup()["questItem"])
        self.assertFalse(fish().lookup(observed=READ)["questItem"])

    def test_bank_requires_open_coherent_totals(self):
        obs = replace(READ, bags=3, including_bank=7, bank_open=True, offers=(offer("auction"),))
        result = fish().lookup(observed=obs, count=10)
        self.assertEqual((result["bags"], result["bank"], result["deficit"]), (3, 4, 3))
        self.assertEqual(replace(obs, including_bank=3).bank, 0)
        for missing in (dict(bank_open=False), dict(bags=None), dict(including_bank=None),
                        dict(including_bank=2)):
            unknown = replace(obs, **missing)
            self.assertIsNone(unknown.bank)
            self.assertIsNone(unknown.deficit(10))
        self.assertEqual(replace(obs, bank_open=False).deficit(3), 0)

    def test_stock_lots_prices_currency_and_staleness(self):
        row = offer("auction", price=(a.Cost("copper", 999),), lot=10)
        self.assertEqual(quote(row).state, "candidate")
        self.assertIn("price", quote(replace(row, price=())).unknown)
        self.assertIn("price", quote(replace(row, lot=None)).unknown)
        self.assertEqual(quote(replace(row, current=False, stock=0)).state, "unknown")
        self.assertEqual(quote(replace(row, complete=False, stock=0)).state, "unknown")
        self.assertEqual(quote(replace(row, stock=0)).state, "blocked")
        self.assertEqual(quote(replace(row, stock=None)).state, "unknown")
        costs = (a.Cost("currency", 2, 1), a.Cost("item", 1, 2447), a.Cost("copper", 0))
        vendor = offer("vendor", price=costs)
        self.assertEqual(quote(vendor, replace(READ, bind_type=1), side="A").state, "candidate")
        self.assertIn("side", quote(vendor, side="H").blocked)
        self.assertEqual(quote(vendor, side="A", skills={185: 0}).state, "candidate")

    def test_profession_is_local_and_no_retraining(self):
        ls = fish()
        craft, vendor = ls.methods
        self.assertEqual(vendor.price, (a.Cost("copper", 25),))
        self.assertIsNone(vendor.limited)
        player = Snapshot(side="A", skills={185: 0}, spells={7752: False})
        self.assertEqual(a.assess(craft, player).blocked, ("recipe", "skill"))
        self.assertEqual(a.assess(vendor, player).state, "candidate")
        self.assertEqual(a.assess(craft, Snapshot()).unknown, ("recipe", "skill"))
        self.assertEqual(dict(player.skills), {185: 0})
        # Synthetic specialization requirement using a spell ID documented by Codex.
        gated = replace(craft, specialization=9787)
        skilled = Snapshot(skills={185: 1}, spells={7752: True})
        self.assertEqual(a.assess(craft, skilled).state, "candidate")
        self.assertEqual(a.assess(gated, skilled).unknown, ("specialization",))
        for value in (False, True):
            player = replace(skilled, spells={7752: True, 9787: value})
            self.assertEqual(a.assess(gated, player).state, "candidate" if value else "blocked")

    def test_reward_alternative_and_choice(self):
        index = src.Index()
        index.add_codex("item", 733, ["1", "5"] + [""] * 5 + ["q38,,lqp", "c2543,185,75,e"])
        index.add_quest({"id": 38, "sources": {"codex": {"side": "A"}, "forge": {"rewards": [[733, 3]]}}})
        index.add_quest({"id": 6, "sources": {"forge": {"choices": [[60, 1]]}}})
        rows = index.listing(733).lookup(Snapshot(side="A", skills={185: 0}))["methods"]
        self.assertEqual(rows[0]["gates"].blocked, ("skill",))
        self.assertEqual([r["gates"].unknown for r in rows[1:]], [("questReward",)] * 2)
        self.assertFalse(rows[-1]["source"].choice)
        self.assertEqual(rows[-1]["source"].count, 3)
        self.assertTrue(index.listing(60).methods[0].choice)

    def test_gates_do_not_disappear_on_a_second_catalog(self):
        index = src.Index()
        index.add_codex("item", 16790, [""] * 7 + ["d4802,33,,lqpw,6563"])
        index.methods[16790].extend(src.questdb_methods(["name", "1", "4802", "33", "0"], "questdb"))
        for row in index.listing(16790).methods:
            self.assertEqual(row.requires, (m.Quest(6563),))
            for active, done, expected in ((False, False, "blocked"), (True, False, "candidate"),
                                           (False, True, "candidate")):
                player = Snapshot(active={6563: active}, completed={6563: done})
                self.assertEqual(a.assess(row, player).state, expected)
            self.assertEqual(a.assess(row, Snapshot(active={6563: False})).state, "unknown")

    def test_vendor_standing_and_completed_only(self):
        index = src.Index()
        index.add_codex("item", 16768, ["2", "", "", "576", "6", "", "",
                                          "v11555,150000,,qp", "r576,6,11555,u"])
        row = index.listing(16768).methods[-1]
        self.assertEqual(a.assess(row, Snapshot(reputation={576: (5, None)})).blocked, ("standing",))
        self.assertEqual(a.assess(row, Snapshot(reputation={576: (6, 0)})).state, "candidate")
        index.add_codex("item", 2880, [""] * 7 + ["v14637,100,,lqp"])
        index.sellers[m.Actor("npc", 14637)] = ("AH", m.Quest(7003), "codex/npc/14637")
        vendor, = index.listing(2880).methods
        self.assertEqual(a.assess(vendor, Snapshot(active={7003: True})).unknown, ("vendorAfter",))
        self.assertEqual(a.assess(vendor, Snapshot(completed={7003: True})).state, "candidate")

    def test_profession_nodes_and_disputed_evidence(self):
        index = src.Index()
        index.add_codex("item", 13468, [""] * 7 + ["v263384,4000,,l", "d11447,,,qp", "o176589,100,lqp"])
        index.nodes[m.Actor("object", 176589)] = (182, 300, "node")
        rows = index.listing(13468).methods
        self.assertEqual([(r.channel, r.rank) for r in rows], [("drop", None), ("gather", 300), ("vendor", None)])
        self.assertIn("skill", a.assess(rows[1], Snapshot(skills={182: 299})).blocked)
        index.add_codex("item", 17348, [""] * 7 + ["v13216,1000,,qp", "r2798,6,13216,w", "r2799,6,13216,w"])
        vendor = index.listing(17348).methods[-1]
        self.assertIsNone(vendor.faction)
        self.assertIn("disputedStanding", a.assess(vendor, Snapshot()).unknown)
        self.assertEqual(len(vendor.joins), 2)

    def test_reagent_consumption_and_unresolved_source(self):
        index = src.Index()
        index.add_quest({"id": 96018, "sources": {"codex": {"objectives": [
            {"kind": "event", "use": [271882], "reagent": [255667, 4, 264149]}]}}})
        use, = index.listing(255667).uses
        self.assertEqual((use.count, use.consumed), (4, True))
        self.assertEqual(index.listing(255667).methods[0].channel, "collect")
        self.assertIsNone(index.listing(271882).uses[0].consumed)
        index.add_quest({"id": 81570, "sources": {"forge": {"objectives": [
            {"kind": "item", "id": 217281, "count": 1}]}}})
        result = index.listing(217281).lookup()
        self.assertEqual((result["sources"], result["records"]), ("unknown", ()))
        self.assertIsNone(result["uses"][0].consumed)

    def test_rates_and_order(self):
        rows = list(src.questdb_methods(["name", "1", "15747", "109.5", "1", "400008", "0", "1678"], "fixture"))
        self.assertEqual([r.channel for r in rows], ["drop", "object", "vendor"])
        self.assertEqual([r.percent for r in rows], [None, None, None])
        self.assertEqual(rows[0].chance, 109.5)
        index = src.Index()
        index.methods[787] = rows
        first = index.listing(787)
        rows.reverse()
        self.assertEqual(index.listing(787), first)
        offers = (offer("trade"), offer("auction"))
        self.assertEqual(first.lookup(observed=replace(READ, offers=offers)),
                         first.lookup(observed=replace(READ, offers=offers[::-1])))

    def test_reject_invalid_or_cross_scoped_evidence(self):
        for bad in (dict(bags=True), dict(including_bank=-1), dict(scope=m.Scope("catalog")),
                    dict(offers=(offer("auction"),) * 2), dict(evidence=replace(READ.evidence, confidence="unknown")),
                    dict(offers=(replace(offer("trade"), supply=m.Supply(m.Item(981), "trade")),))):
            with self.assertRaises(ValueError):
                replace(READ, **bad)
        for bad in (dict(stock=-1), dict(lot=0), dict(price=(a.Cost("copper", 1),)*2)):
            with self.assertRaises(ValueError):
                offer("auction", **bad)
        with self.assertRaises(ValueError):
            a.Cost("currency", 2)
        with self.assertRaises(ValueError):
            fish().lookup(observed=replace(READ, item=m.Item(981)))
        for value in ("nan", "inf", "-inf"):
            with self.assertRaises(ValueError):
                a.Method("drop", "fixture", NPC, chance=float(value))

    def test_untrusted_input_fails_closed(self):
        for bad in ("?", "v1678,-1,,qp", "v1678,25,2,qp", "d327,58.75,,z", "c2543,185,75,e,tail"):
            with self.assertRaises(ValueError):
                list(src.codex_methods([""] * 7 + [bad], "fixture"))
        with self.assertRaises(ValueError):
            list(src.questdb_methods(["name", "1", "327"], "fixture"))
        with self.assertRaises(ValueError):
            src.guides(src.Index(), "stepsSrc = " + json.dumps("gather = os.execute()"))
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory / "master.jsonl").write_text("{}")
            with self.assertRaisesRegex(ValueError, "ledger digest"):
                src.load(directory, directory)

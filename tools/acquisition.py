"""Offline item-source checks. A candidate is never proof of live availability."""
from dataclasses import dataclass
from math import isfinite
from typing import Literal

from . import model as m
from .catalogs import positive, require
from .graph import Snapshot


@dataclass(frozen=True, slots=True)
class Cost(m.Record):
    """One component of a price for the stated lot, never an implicit unit price."""
    kind: Literal["copper", "currency", "item"]
    amount: m.Count
    id: int | None = None

    def __post_init__(self):
        m.Record.__post_init__(self)
        if self.kind == "copper":
            require(self.id is None, "copper has no token ID")
        else:
            positive(self.id)


@dataclass(frozen=True, slots=True)
class Offer(m.Record):
    supply: m.Supply
    key: str  # seller listing, auction item key/row or specific trade stack
    stock: int | None = None
    price: tuple[Cost, ...] = ()
    lot: int | None = None
    current: bool = False
    complete: bool = False
    bound: bool | None = None  # the offered instance, never the character's own copy

    def __post_init__(self):
        m.Record.__post_init__(self)
        require(self.supply.channel in ("auction", "trade", "vendor"), "not an offer")
        if self.stock is not None:
            require(self.stock >= 0, "negative stock")
        if self.lot is not None:
            positive(self.lot)
        if self.supply.channel == "vendor":
            require(self.bound is None, "binding belongs to offered player copies")
        require(len({(v.kind, v.id) for v in self.price}) == len(self.price), "duplicate cost")


@dataclass(frozen=True, slots=True)
class Observed(m.Record):
    """One current, character-scoped item read. Unknown or restricted fields are None."""
    item: m.Item
    scope: m.Scope
    evidence: m.Evidence
    bags: int | None = None
    including_bank: int | None = None
    bank_open: bool | None = None
    item_class: int | None = None
    bind_type: int | None = None
    exchange_allowed: bool | None = None
    offers: tuple[Offer, ...] = ()

    def __post_init__(self):
        m.Record.__post_init__(self)
        require(self.scope.kind == "character" and self.evidence.basis == "native"
                and self.evidence.confidence == "confirmed",
                "scoped item observation required")
        for value in (self.bags, self.including_bank, self.item_class, self.bind_type):
            require(value is None or value >= 0, "invalid item observation")
        require(all(o.supply.item == self.item for o in self.offers), "mixed items")
        require(len({(o.supply, o.key) for o in self.offers}) == len(self.offers), "duplicate offer")

    @property
    def bank(self):
        if self.bank_open and self.including_bank is not None and self.bags is not None:
            if self.including_bank >= self.bags:
                return self.including_bank - self.bags
        return None

    def deficit(self, count):
        """Return the exact shortfall from owned stock only when knowable."""
        positive(count)
        if self.bags is not None and self.bags >= count:
            return 0
        if self.bank is None:
            return None
        return max(0, count - self.bags - self.bank)


@dataclass(frozen=True, slots=True)
class Use(m.Record):
    role: Literal["objective", "bring", "start", "endItem", "handsOver", "reagent",
                  "madeFrom", "use", "summon", "spent"]
    locator: str
    quest: m.Quest | None = None
    spell: int | None = None
    count: int | None = None
    consumed: bool | None = None

    def __post_init__(self):
        m.Record.__post_init__(self)
        if self.role == "reagent":
            positive(self.spell)
            require(self.quest is None, "unexpected quest")
        else:
            require(self.quest is not None and self.spell is None, "expected quest")
        if self.count is not None:
            positive(self.count)


@dataclass(frozen=True, slots=True)
class Band(m.Record):
    """One input is destroyed. Output quantity is conditional on the loot roll."""
    item_class: m.ID
    quality: m.ID
    low: m.ID
    high: m.ID
    minimum: m.ID
    maximum: m.ID
    inferred: bool

    def __post_init__(self):
        m.Record.__post_init__(self)
        require(self.low <= self.high and self.minimum <= self.maximum, "invalid loot band")


@dataclass(frozen=True, slots=True)
class Method(m.Record):
    channel: Literal["vendor", "drop", "collect", "object", "reward", "gift", "craft", "reputation",
                     "pvp", "container", "world", "gather", "skinning", "fishing", "disenchant"]
    locator: str
    via: m.Actor | m.Item | m.Quest | None = None
    provenance: str | None = None
    chance: float | None = None  # reported percent, may be outside 0..100
    instance: str | None = None
    requires: tuple[m.Quest, ...] = ()
    after: m.Quest | None = None
    side: str | None = None
    faction: int | None = None
    standing: int | None = None
    disputed_standing: bool = False
    pvp_rank: int | None = None
    skill: int | None = None
    rank: int | None = None
    spell: int | None = None
    specialization: int | None = None  # required spell, only with explicit evidence
    choice: bool | None = None
    count: int | None = None
    price: tuple[Cost, ...] = ()
    limited: bool | None = None
    min_level: int | None = None
    max_level: int | None = None
    band: Band | None = None
    joins: tuple[str, ...] = ()

    def __post_init__(self):
        m.Record.__post_init__(self)
        for value in (self.skill, self.rank, self.spell, self.specialization, self.count,
                      self.faction, self.standing, self.pvp_rank, self.min_level, self.max_level):
            if value is not None:
                positive(value)
        require(self.side in (None, "A", "H", "AH"), "invalid side")
        require(self.chance is None or isfinite(self.chance), "non-finite rate")
        require((self.faction is None) == (self.standing is None) and
                (self.standing is None or self.standing <= 8), "standing")
        require(self.rank is None or self.skill is not None, "rank without skill")
        if self.channel in ("drop", "collect", "vendor", "gift", "object"):
            kind = "object" if self.channel == "object" else "npc"
            require(isinstance(self.via, m.Actor) and self.via.kind == kind, "invalid actor")
        elif self.channel == "container":
            require(isinstance(self.via, m.Item), "invalid container")
        elif self.channel == "reward":
            require(isinstance(self.via, m.Quest), "invalid reward")
        elif self.channel == "craft":
            positive(self.spell)
        if self.channel in ("craft", "skinning", "fishing", "gather", "disenchant"):
            positive(self.skill)

    @property
    def percent(self):
        return self.chance if self.chance is not None and 0 < self.chance <= 100 else None


@dataclass(frozen=True, slots=True)
class Check:
    state: str
    blocked: tuple[str, ...]
    unknown: tuple[str, ...]


def check(flags):
    blocked = tuple(sorted(k for k, v in flags.items() if v is False))
    unknown = tuple(sorted(k for k, v in flags.items() if v is None))
    return Check("blocked" if blocked else "unknown" if unknown else "candidate", blocked, unknown)


def assess(method, player, status=None):
    """Check only reported acquisition gates. Never select a quest or learn a skill."""
    flags = {}
    if status in ("retired", "noSource"):
        flags["catalogStatus"] = None
    if method.disputed_standing:
        flags["disputedStanding"] = None
    if method.channel == "reputation":
        flags["sellerTerms"] = None
    if method.channel == "collect":
        flags["collectionMechanic"] = None
    if method.skill:
        rank = player.skills.get(method.skill)
        flags["skill"] = None if rank is None else rank >= (method.rank or 1)
        if method.rank is None:
            flags["rank"] = None
    if method.channel == "craft":
        flags["recipe"] = player.spells.get(method.spell)
    if method.specialization:
        flags["specialization"] = player.spells.get(method.specialization)
    if method.side in ("A", "H"):
        flags["side"] = None if player.side is None else player.side == method.side
    if method.faction:
        rep = player.reputation.get(method.faction)
        flags["standing"] = None if rep is None else rep[0] >= method.standing
    if method.pvp_rank:
        flags["pvpRank"] = None
    if method.after:
        flags["vendorAfter"] = player.completed.get(method.after.id)
    for quest in method.requires:
        held, done = player.active.get(quest.id), player.completed.get(quest.id)
        flags[f"heldOrCompleted/{quest.id}"] = True if held or done else (
            False if held is False and done is False else None)
    if method.channel == "reward":
        flags["questReward"] = None  # no proof of eligibility, reset or reward selection
    if method.channel == "disenchant":
        flags["destructiveInput"] = None
    if method.chance == 0:
        flags["unknownRate"] = None
    elif method.chance is not None and method.percent is None:
        flags["invalidRate"] = None
    return check(flags)


def exchange(quest_item, observed=None, offer=None):
    """Ordinary AH/trade only. Binding on use/equip is conditional on the copy."""
    flags = {}
    if quest_item is True:
        flags["questItem"] = False
    kind = observed.item_class if observed else None
    binding = observed.bind_type if observed else None
    flags["itemClass"] = None if kind is None else kind != 12
    flags["binding"] = True if binding in (0, 2, 3) else False if binding in (1, 4) else None
    flags["exchangeAllowed"] = observed.exchange_allowed if observed else None
    if offer:
        if offer.supply.channel == "trade" or offer.bound is not None:
            flags["offeredCopy"] = None if not offer.current or offer.bound is None else not offer.bound
    return check(flags)


def review_offer(offer, listing, observed, player):
    """Check an individual quote without combining listings or assuming affordability."""
    if offer.supply.channel == "vendor":
        gates = [assess(r, player, listing.status) for r in listing.methods
                 if r.channel == "vendor" and r.via == offer.supply.via]
        if not gates:
            gates.append(check({"vendorTerms": None}))
    else:
        gates = [exchange(listing.quest_item, observed, offer)]
    flags = {key: None for result in gates for key in result.unknown}
    flags.update({key: False for result in gates for key in result.blocked})
    if not offer.current:
        flags["stale"] = None
    elif offer.stock is None or (not offer.complete and offer.stock == 0):
        flags["stock"] = None
    else:
        flags["stock"] = offer.stock >= (offer.lot or 1)
    if not offer.complete:
        flags["partial"] = None
    if offer.supply.channel != "trade" and (not offer.price or not offer.lot):
        flags["price"] = None
    return check(flags)


@dataclass(frozen=True)
class Listing:
    item: m.Item
    records: tuple[str, ...]
    status: str | None
    quest_item: bool | None
    methods: tuple[Method, ...]
    uses: tuple[Use, ...]

    def lookup(self, player=Snapshot(), observed=None, count=1):
        positive(count)
        require(isinstance(player, Snapshot), "player snapshot required")
        quest_item = self.quest_item
        if observed is not None:
            require(isinstance(observed, Observed) and observed.item == self.item, "wrong item")
            if observed.item_class == 12 or observed.bind_type == 4:
                quest_item = True
            elif quest_item is None and observed.item_class is not None and observed.bind_type in (0, 1, 2, 3):
                quest_item = False
        has_source = any(r.channel != "reputation" for r in self.methods)
        return {
            "id": self.item.id, "records": self.records, "status": self.status,
            "questItem": quest_item, "catalogQuestItem": self.quest_item,
            "sources": "reported" if has_source else "unknown",
            "uses": self.uses, "exchange": exchange(self.quest_item, observed),
            "methods": [{"source": row, "percent": row.percent, "gates": assess(row, player, self.status)}
                        for row in self.methods],
            "observation": (observed.scope, observed.evidence) if observed else None,
            "itemClass": observed.item_class if observed else None,
            "bindType": observed.bind_type if observed else None,
            "bankOpen": observed.bank_open if observed else None,
            "bags": observed.bags if observed else None, "bank": observed.bank if observed else None,
            "need": count, "deficit": observed.deficit(count) if observed else None,
            "offers": [(o, review_offer(o, self, observed, player)) for o in sorted(
                observed.offers if observed else (),
                key=lambda o: (o.supply.channel, o.supply.via.id if o.supply.via else 0, o.key))],
        }

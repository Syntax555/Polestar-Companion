-- Item and quest links are checked against the pinned sources in
-- verify_acquisition.py. Player state, offer terms, yields and times are mocks.
local fixture = dofile("tests/fixtures/character.lua")
local function claim(quest, slot, item, count)
    return { quest = quest, slot = slot, kind = "item", item = item, count = count }
end
local light = claim(768, 1, 2318, 12)
local leather = claim(769, 1, 2318, 4)
local thread = claim(769, 2, 2320, 4)
local medium = claim(8513, 1, 2319, 10)
local gloves = claim(1582, 1, 4239, 1)
local leatherA = claim(8511, 1, 2318, 10)
local questItem = claim(87, 1, 981, 1)
local spend1, spend2 = claim(96018, 2, 255667, 4), claim(96018, 3, 255667, 4)

if arg[2] == "--facts" then
    for _, row in ipairs({ light, leather, thread, medium, gloves, leatherA, questItem, spend1, spend2 }) do
        print(row.quest, row.slot, row.item, row.count)
    end
    return
end

local function offer(key, kind, copper, seconds, stock)
    return { key = key, kind = kind, current = true, available = true, safe = true, complete = true,
        leg = 1, lot = 1, stock = stock, copper = copper, seconds = seconds, uncertainty = 0 }
end

local function skin(key, minimum)
    local o = offer(key, "gather", 0, 5, 20)
    o.skill, o.minRank = 393, minimum
    return o
end

local function auction(key, f, price, count, item)
    local o = offer(key, "auction", price, 1, count)
    o.session, o.observed, o.expires, o.item = f.auction, f.now - 1, f.now + 30, item or 2318
    o.evidence, o.complete, o.priceKind = "observed", true, "unit"
    return o
end

local function craft(key, spell, rank, inputs)
    local o = offer(key, "craft", 0, 2, 20)
    o.spell, o.skill, o.minRank, o.inputs = spell, 165, rank, inputs
    return o
end

local function setup(suffix)
    local c, f, e, _, ns = fixture(suffix)
    f:login()
    f.settings = e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS
    f.settings("ah on")
    f:fire("AUCTION_HOUSE_SHOW")
    f:fire("COMMODITY_SEARCH_RESULTS_UPDATED", 2318)
    f.auction = c.AuctionStamp()
    f.items, f.stored, f.ranks, f.known, f.cash = {}, {}, {}, {}, 3000
    local function forbidden() f.automated = true error("unexpected transaction") end
    e.BuyMerchantItem, e.AcceptTrade = forbidden, forbidden
    e.C_AuctionHouse = { SendSearchQuery = forbidden, PlaceBid = forbidden,
        StartCommoditiesPurchase = forbidden, ConfirmCommoditiesPurchase = forbidden }
    e.GetMoney = function() return f.cash end
    e.C_Item.GetItemCount = function(item, bank)
        local bags = f.items[item] or 0
        return bank and bags + (f.stored[item] or 0) or bags
    end
    e.C_Bank.CanUseBank = function() return f.usable == true end
    e.C_SkillInfo = { GetSkillLineInfoByID = function(id)
        return { isHeader = false, skillID = id, rank = f.ranks[id], maxRank = 300 }
    end }
    e.C_SpellBook = { IsSpellKnown = function(spell) return f.known[spell] end }
    e.C_TradeSkillUI = { IsRecipeProfessionLearned = function() return f.learned end }
    local run = { safe = true, freeSlots = 6, budget = 2500, secondsPerCopper = 0.01,
        legs = { { travel = 0, overlap = 0 }, { travel = 40, overlap = 0 } } }
    local data = {}
    function f.set(_, item, ...)
        local row = { id = item, current = true, keep = 0, stackRoom = 0, stackSize = 20,
            class = 7, binding = 0, exchangeAllowed = true, offers = { ... } }
        data[item] = row
        return row
    end
    local function plan(needs, inspect)
        run.serial, run.at = c.Stamp()
        local result, reason = ns.Materials.Plan(needs, run, inspect or function(id) return data[id] end)
        assert(not f.automated)
        return result, reason
    end
    return f, run, plan, ns
end

local function gathering(suffix)
    local f, run, plan = setup(suffix)
    local gather, vendor = skin(1, 50), offer(2, "vendor", 200, 1, 10)
    vendor.vendor, vendor.leg = 14846, 2
    local row = f:set(2319, vendor, gather)
    f.ranks[393] = 0
    local noSkill = plan({ medium })
    assert(noSkill.state == "feasible" and noSkill.steps[1].vendor == 14846 and noSkill.cost.copper == 2000)
    assert(noSkill.rejected[2319][1].reason == "rank" and f.ranks[393] == 0 and not f.items[2319])
    vendor.stock = 9
    local short = plan({ medium })
    assert(short.state == "blocked" and short.rejected[2319][2].reason == "stock" and not short.steps)
    vendor.stock = nil
    assert(plan({ medium }).state == "unknown")
    vendor.stock, vendor.complete = 10, false
    assert(plan({ medium }).rejected[2319][2].reason == "partial")
    vendor.complete, vendor.currency = true, "item"
    assert(plan({ medium }).state == "unknown")
    vendor.currency, f.ranks[393] = nil, 49
    assert(plan({ medium }).steps[1].kind == "vendor")
    f.ranks[393] = 50
    f:fire("SKILL_LINES_CHANGED")
    local skilled = plan({ medium })
    assert(skilled.steps[1].kind == "gather" and skilled.cost.seconds == 50 and skilled.cost.copper == 0)
    gather.uncertainty = 4
    assert(plan({ medium }).steps[1].kind == "vendor")
    gather.uncertainty, run.legs[2].overlap = 0, 35
    local nearby = plan({ medium })
    assert(nearby.steps[1].kind == "vendor" and nearby.cost.seconds == 15 and nearby.cost.score == 35)
    run.secondsPerCopper = 0.1
    assert(plan({ medium }).steps[1].kind == "gather")
    run.secondsPerCopper, run.budget = 0.01, 600
    local mixed = plan({ medium })
    assert(mixed.cost.copper == 600 and mixed.cost.slots == 1 and #mixed.steps == 2)
    assert(mixed.items[2319].incoming == 10 and mixed.cost.score == 49)
    row.offers = { gather, vendor }
    local again = plan({ medium })
    assert(again.cost.score == mixed.cost.score and again.steps[1].key == mixed.steps[1].key)
    f.cash = 0
    assert(plan({ medium }).cost.copper == 0)
    f.ranks[393] = nil
    assert(plan({ medium }).state == "unknown")
    if suffix == "" then
        print("Medium Leather | no Skinning: vendor 2000 copper | rank 50: gather 10 | overlap and cap: buy 3, gather 7")
    end
end

local function market(suffix)
    local f, _, plan, ns = setup(suffix)
    local ah = auction(1, f, 50, 4)
    local row = f:set(2318, ah)
    local missing, listener = fixture(suffix, nil, nil, "AUCTION_HOUSE_CLOSED")
    listener:login()
    listener:fire("AUCTION_HOUSE_SHOW")
    assert(not missing.AuctionStamp())
    local function rejected(reason)
        local result = plan({ leather })
        assert(result.rejected[2318][1].reason == reason and not result.steps and not result.items)
    end
    f:fire("AUCTION_HOUSE_CLOSED")
    assert(not ns.Character.AuctionStamp())
    rejected("listing")
    f:fire("AUCTION_HOUSE_SHOW")
    rejected("listing")
    ah.session = ns.Character.AuctionStamp()
    f:fire("ITEM_SEARCH_RESULTS_UPDATED")
    rejected("listing")
    ah.session, ah.item = ns.Character.AuctionStamp(), 2319
    rejected("listing")
    ah.item, ah.complete = 2318, false
    rejected("listing")
    ah.complete, ah.expires = true, f.now
    rejected("listing")
    ah.expires, ah.observed = f.now + 10, f.now + 1
    rejected("listing")
    ah.observed, ah.copper = f.now, 0
    rejected("buyout")
    ah.copper, ah.evidence = 50, "estimate"
    local estimate = plan({ leather })
    assert(estimate.state == "unknown" and estimate.estimates[1].label == "estimate" and not estimate.steps)
    ah.evidence, ah.stock = "observed", 3
    rejected("stock")
    ah.stock, ah.lot, ah.priceKind = 5, 5, "stack"
    local lot = plan({ leather })
    assert(lot.cost.copper == 50 and lot.items[2318].surplus == 1 and lot.steps[1].quantity == 5)
    ah.bound = "unreadable"
    rejected("exchange")
    ah.bound = true
    rejected("bound")
    ah.bound, row.binding = false, 1
    rejected("bound")
    row.binding = nil
    rejected("exchange")
    row.binding, row.exchangeAllowed = 2, false
    rejected("exchange")
    row.exchangeAllowed = true
    local trade = offer(2, "trade", 0, 1, 4)
    row.offers = { trade }
    assert(plan({ leather }).state == "unknown")
    trade.bound = true
    assert(plan({ leather }).state == "blocked")
    trade.bound = false
    assert(plan({ leather }).steps[1].kind == "trade")
    -- Quest binding blocks ordinary exchange, including a bargain price.
    local bound = f:set(981, trade, ah)
    bound.class, bound.binding, bound.questItem = 12, 4, true
    assert(plan({ questItem }).state == "blocked")
    f.items[981] = 1
    local owned = plan({ questItem })
    assert(owned.state == "feasible" and #owned.steps == 0 and owned.items[981].carried == 1)
end

local function reservations(suffix)
    local f, run, plan = setup(suffix)
    local bank, listing = offer(1, "bank", 0, 1), auction(2, f, 10, 2)
    local row = f:set(2318, bank, listing)
    f.items[2318], f.stored[2318], f.usable = 11, 3, true
    f:fire("BANKFRAME_OPENED")
    f.settings("ah off")
    local disabled = plan({ light, leather })
    assert(not disabled.steps and disabled.rejected[2318][2].reason == "auctionDisabled")
    listing.evidence = "estimate"
    assert(#plan({ light, leather }).estimates == 0)
    listing.evidence = "observed"
    f.settings("ah on")
    f.settings("budget 19")
    assert(plan({ light, leather }).state == "blocked" and run.budget == 2500)
    f.settings("budget 20")
    local result = plan({ light, leather })
    assert(result.state == "feasible" and result.cost.copper == 20 and result.cost.slots == 1)
    assert(result.claims[768][1].count == 12 and result.claims[769][1].count == 4)
    assert(result.items[2318].required == 16 and result.items[2318].carried == 11 and result.items[2318].incoming == 5)
    row.keep = 1
    assert(plan({ leather, light }).state == "blocked")
    row.keep, run.freeSlots, row.stackRoom = 0, 0, 4
    assert(plan({ leather, light }).state == "blocked")
    row.stackRoom = 5
    assert(plan({ leather, light }).cost.slots == 0)
    f.usable = false
    assert(plan({ light, leather }).state == "unknown")
    f:fire("BANKFRAME_CLOSED")
    local closed = plan({ light, leather })
    assert(closed.state == "unknown" and closed.rejected[2318][1].reason == "staleBank")
    assert(not closed.steps and f.items[2318] == 11)
    -- Separate uses of the same reagent on a single quest also add up.
    f:set(255667)
    f.items[255667] = 4
    assert(not plan({ spend1, spend2 }).items)
    f.items[255667] = 8
    assert(plan({ spend2, spend1 }).items[255667].required == 8)
    if suffix == "" then print("Light Leather | 12 + 4 reserved | 11 carried + 3 usable bank + 2 observed AH") end
end

local function recipes(suffix)
    local f, run, plan = setup(suffix)
    f.ranks[165], f.learned, f.known[3756], f.known[2881] = 40, true, true, true
    local glovesRecipe = craft(1, 3756, 40, { [2318] = 3, [2320] = 2 })
    local makeLeather = craft(1, 2881, 1, { [2934] = 3 })
    local vendor = offer(1, "vendor", 10, 1, 2)
    vendor.vendor, vendor.leg = 66, 2
    f:set(4239, glovesRecipe)
    local hides = f:set(2318, makeLeather)
    f:set(2320, vendor)
    f:set(2934)
    f.items[2318], f.items[2934] = 10, 9
    local result = plan({ gloves, leatherA })
    assert(result.state == "feasible" and result.cost.copper == 20 and result.cost.slots == 3)
    assert(result.items[2318].required == 13 and result.items[2318].incoming == 3)
    assert(result.items[2934].required == 9 and result.steps[#result.steps].spell == 3756)
    assert(result.steps[#result.steps].inputs[2318] == 3 and f.items[2318] == 10)
    f.items[2934] = 8
    assert(not plan({ leatherA, gloves }).steps) -- cannot reuse claimed leather
    f.items[2934], f.known[2881] = 9, nil
    assert(plan({ gloves, leatherA }).state == "unknown")
    f.known[2881] = false
    assert(plan({ gloves, leatherA }).rejected[2318][1].reason == "recipe")
    f.known[2881], run.freeSlots = true, 2
    assert(plan({ leatherA, gloves }).state == "blocked")
    run.freeSlots = 3
    -- Synthetic back edge. A rejected branch must not poison an unrelated source.
    makeLeather.inputs = { [4239] = 1 }
    local cycle = plan({ gloves })
    assert(cycle.rejected[2318][1].reason == "cycle")
    f.items[2318] = 0
    assert(not plan({ gloves }).steps)
    hides.offers[2] = auction(2, f, 10, 3)
    local fallback = plan({ gloves })
    assert(fallback.state == "feasible" and fallback.cost.copper == 50)
    if suffix == "" then print("Recipe 3756 | reserve 13 leather across quests and crafting | recipe 2881 requires 9 scraps") end
end

local function combined(suffix)
    local f, run, plan = setup(suffix)
    local a, b = auction(1, f, 10, 4), auction(1, f, 10, 4, 2320)
    a.leg, b.leg, run.legs[2].overlap = 2, 2, 12
    local hide = f:set(2318, a)
    f:set(2320, b)
    run.budget = 79
    assert(plan({ leather, thread }).state == "blocked")
    run.budget, run.freeSlots = 80, 1
    assert(plan({ thread, leather }).state == "blocked")
    run.freeSlots = 2
    local both = plan({ thread, leather })
    assert(both.cost.travel == 40 and both.cost.overlap == 12 and both.cost.seconds == 36)
    assert(both.cost.copper == 80 and both.cost.slots == 2)
    local other = auction(2, f, 10, 4)
    other.leg, hide.offers = 2, { other, a }
    assert(plan({ leather }).steps[1].key == 1)
    hide.offers = { a, other }
    assert(plan({ leather }).steps[1].key == 1)
    -- The cheapest per-item method can strand another claim. Compare
    -- whole plans before allocating the final copper.
    a.seconds, a.copper, other.copper, other.seconds = 0, 20, 10, 5
    local affordable = plan({ thread, leather })
    assert(affordable.cost.copper == 80)
    for _, step in ipairs(affordable.steps) do
        if step.item == 2318 then assert(step.key == 2) end
    end
end

-- Cross-check complete plans against direct enumeration of four units.
local function compare(suffix)
    local f, run, plan = setup(suffix)
    local gather, buy, trade = skin(1, 1), auction(2, f, 100, 3), offer(3, "trade", 0, 2, 2)
    f.ranks[393], gather.stock, trade.bound, trade.uncertainty = 1, 2, false, 2
    buy.leg, trade.leg = 2, 2
    f:set(2318, trade, gather, buy)
    for budget = 0, 300, 100 do
        for travel = 0, 12 do
            run.budget, run.legs[2].overlap = budget, 40 - travel
            local best
            for bought = 0, budget / 100 do
                for traded = 0, 2 do
                    local gathered = 4 - bought - traded
                    if gathered >= 0 and gathered <= 2 then
                        local score = gathered * 5 + bought * 2 + traded * 4 + travel
                        best = math.min(best or score, score)
                    end
                end
            end
            local result = plan({ leather })
            assert(not result.limited and result.cost.score == best and result.cost.copper <= budget)
        end
    end
end

local function guard(suffix)
    local f, run, plan, ns = setup(suffix)
    local gather = skin(1, 1)
    f.ranks[393] = 1
    local row = f:set(2318, gather)
    -- NPC 2318 and item 2318 occupy different namespaces.
    assert(not plan({ { quest = 537, slot = 1, kind = "kill", item = 2318, count = 4 } }))
    assert(not plan({ leather, leather }))
    assert(not plan({ [2] = light }))
    assert(not plan({ claim(768, 1, 2318, 0) }))
    run.safe = false
    assert(not plan({ light }))
    run.safe = true
    assert(plan({ light }, function() error("unavailable") end).state == "unknown")
    local changed, why = plan({ light }, function()
        f:fire("BAG_UPDATE_DELAYED")
        return row
    end)
    assert(not changed and why == "changed")
    assert(not ns.Materials.Plan({ light }, run, function() return row end))
    gather.current = false
    assert(plan({ light }).state == "unknown")
    gather.current, gather.uncertainty = true, nil
    assert(plan({ light }).rejected[2318][1].reason == "time")
    gather.uncertainty, gather.seconds = 0, 0/0
    assert(plan({ light }).state == "unknown")
    gather.seconds, row.stackRoom = 1, nil
    assert(plan({ light }).state == "unknown")
    row.stackRoom = 0
    row.offers[2] = gather
    assert(not plan({ light }))
    for k = 1, 6 do row.offers[k] = auction(k, f, 10, 12) end
    run.freeSlots = 0
    local constrained = plan({ light })
    assert(constrained.state == "blocked" and not constrained.steps)
    run.freeSlots = 2
    local limited = plan({ light })
    assert(limited.limited and limited.attempts == 128 and limited.state == "feasible")
    for _, o in ipairs(row.offers) do o.stock = 2 end
    row.offers[6].stock = 1
    local unfinished = plan({ light })
    assert(unfinished.limited and unfinished.state == "unknown" and not unfinished.steps and not unfinished.items)
    for _, o in ipairs(row.offers) do o.stock = 12 end
    if suffix == "" and arg[2] == "--bench" then
        local times = {}
        for i = 1, 200 do
            local start = os.clock()
            assert(plan({ light }).limited)
            times[i] = (os.clock() - start) * 1000
        end
        table.sort(times)
        print(("200 capped reviews, CPU ms | median %.3f | p95 %.3f | max %.3f"):format(
            times[100], times[190], times[200]))
    end
    row.offers[7] = gather
    assert(not plan({ light }))
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    gathering(suffix)
    market(suffix)
    reservations(suffix)
    recipes(suffix)
    combined(suffix)
    compare(suffix)
    guard(suffix)
end
print("PASS: both manifests, professions, observed offers, binding, shared stock, bank, recipes, budget and capacity")

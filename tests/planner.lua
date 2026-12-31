-- The source replay checks these IDs and endpoints. Costs, task readiness
-- and all character observations below are simulations.
local fixtures = {
    -- minimum level, predecessor, closure, pickup NPC, hand-in NPC, pickup map, hand-in map
    [298] = { 10, 0, 0, 1344, 1105, 1432, 1432 },
    [301] = { 10, 298, 0, 1105, 1356, 1432, 1455 },
    [302] = { 10, 301, 0, 1356, 1105, 1455, 1432 },
    [2041] = { 15, 0, 2040, 6569, 6579, 1455, 1453 },
    [2040] = { 15, 0, 0, 6579, 6579, 1453, 1453 },
    [3448] = { 45, 0, 0, 2916, 8507, 1455, 1455 },
    [3449] = { 45, 3448, 0, 8507, 8392, 1455, 1447 },
    [3461] = { 45, 3449, 0, 8392, 8507, 1447, 1455 },
}
local ids = { 298, 301, 302, 2041, 2040, 3448, 3449, 3461 }
if arg[2] == "--facts" then
    for _, q in ipairs(ids) do print(q, unpack(fixtures[q])) end
    return
end

local fixture = dofile("tests/fixtures/character.lua")
local function cost(n)
    return { travel = n, combat = 0, waiting = 0, group = 0, revisit = 0 }
end

local function fact(q, n)
    local f = fixtures[q]
    local zone = f and f[7] or 1
    return { current = true, feasible = true, safe = true, region = zone == 1447 and 1 or 0,
        zone = zone, area = f and f[5] or 1, cost = cost(n or 1) }
end

local function setup(ns, list)
    local d = { rules = {}, flags = {}, sites = {}, who = { side = "A", level = 60, raceBit = 1 } }
    for _, q in ipairs(list) do
        d.rules[q] = { complete = true }
        d.flags[q] = { active = false, completed = false, repeatable = false, sessionDisabled = false }
        d.sites[q] = fact(q)
    end
    local function rule(q)
        if d.fail then error("provider offline") end
        return d.rules[q]
    end
    local function observe(kind, key)
        if kind == "identity" then return d.who end
        if kind == "flags" then return d.flags[key] end
        if kind == "offer" then return { offered = d.offered == key } end
    end
    local p = assert(ns.Planner.New(#list, rule, observe))
    function d.refresh(_, q) return assert(p:Refresh(q, d.sites[q])) end
    function d.all()
        for _, q in ipairs(list) do d:refresh(q) end
        return assert(p:Review())
    end
    return p, d
end

local function loss(ns)
    local p, d = setup(ns, { 2040, 298, 2041 })
    d.rules[2041].closedBy = { 2040 }
    d.sites[2041].cost, d.sites[2041].urgent = cost(200), true
    d:refresh(2040)
    d:refresh(298)
    local missing, why = p:Review()
    assert(not missing and why == "coverage")
    d:refresh(2041)
    local first = p:Review()
    assert(first.total == 3 and first.available == 2 and first.selected.quest == 2041)
    assert(first.selected.reason == "protect" and p:Explain(2040).risk == 2041)
    d.sites[2041].safe = nil
    d:refresh(2041)
    assert(p:Review().selected.quest == 298 and p:Explain(2040).reason == "loss")
    assert(not p:Acknowledge(first))
    d.flags[2041].completed = true
    local changes = p:Invalidate("flags", 2041)
    assert(#changes == 1 and changes[1] == 2041)
    assert(p:Explain(2041).reason == "stale" and not p:Review())
    d:refresh(2041)
    assert(p:Explain(2040).reason == "candidate" and p:Review().available == 2)

    local other, h = setup(ns, { 363, 364 })
    h.who.side, h.who.raceBit = "H", 2
    h.rules[363].closedBy, h.rules[363].races, h.rules[364].races = { 364 }, 16, 8589934770
    assert(h:all().selected.quest == 364 and other:Explain(363).current == "ineligible")
    h.who.raceBit = nil
    h:all()
    assert(other:Explain(364).risk == 363)

    local choice, ch = setup(ns, { 1282, 1302, 1284 })
    ch.rules[1282].closedBy, ch.rules[1302].closedBy = { 1302 }, { 1282 }
    ch.rules[1284].any = { 1282, 1302 }
    assert(ch:all().state == "held" and not choice:Explain(1284).prerequisite)
    assert(choice:Explain(1302).risk == 1282 and choice:Explain(1282).risk == 1302)

    local parent, hp = setup(ns, { 533, 535 })
    hp.rules[535].parent = 533
    assert(hp:all().state == "held" and parent:Explain(533).keep == 535)
    hp.sites[533].pickupOnly = true
    assert(hp:all().selected.pickupOnly)
    hp.flags[533].active, hp.sites[533].pickupOnly = true, nil
    assert(hp:all().selected.quest == 535 and parent:Explain(533).reason == "keepActive")
    hp.flags[535].completed = true
    assert(hp:all().selected.quest == 533)
end

-- Relocate a heap member, then change which parent can unlock work.
-- Published reports and input facts must never alias the shared ranking row.
local function shared(ns)
    local p, d = setup(ns, { 298, 301, 302 })
    d.rules[301].all = { 298 }
    d.sites[301].after, d.sites[301].afterQuest = cost(1), 298
    local old = d:all()
    assert(old.selected.quest == 298 and old.selected.unlocks == 1)
    old.selected.cost.travel, old.selected.unlocks = 9, 0
    d.sites[298].cost.travel = 15
    local current = p:Review()
    assert(current.selected.cost.travel == 1 and current.selected.unlocks == 1)
    d.sites[298].area = d.sites[302].area
    d:refresh(298)
    assert(p:Review().selected.quest == 302)
    d.sites[301].afterQuest, d.rules[301].all = 302, { 302 }
    d:refresh(301)
    assert(p:Review().selected.unlocks == 1 and current.selected.preview.quest == 301)
    d.sites[302].safe = false
    d:refresh(302)
    assert(p:Review().available == 1 and p:Review().selected.quest == 298)
    assert(p:Review().selected.unlocks == 0 and current.selected.unlocks == 1)
end

local function dependencies(ns)
    local p, d = setup(ns, { 298, 301, 3448, 3449 })
    d.rules[301].any, d.rules[3449].any = { 298 }, { 3448 }
    d.sites[298], d.sites[3448] = fact(298, 14), fact(3448, 1)
    d.sites[301].after, d.sites[301].afterQuest = cost(2), 298
    d.sites[3449].after, d.sites[3449].afterQuest = cost(60), 3448
    local first = d:all()
    assert(first.available == 2 and first.selected.quest == 298 and first.selected.mean == 8)
    assert(first.selected.preview.quest == 301 and first.selected.preview.conditional)
    assert(first.candidates[2].preview.region == 1 and first.candidates[2].region == 0)
    assert(p:Explain(301).current == "locked" and p:Explain(301).prerequisite == 298)
    d.sites[301].after.revisit = 90
    assert(p:Review().selected.quest == 298) -- provider mutation is not a refresh
    d:refresh(301)
    assert(p:Review().selected.quest == 3448)
    d.sites[3449].after.waiting = nil
    d:refresh(3449)
    assert(p:Review().selected.quest == 3448 and not p:Review().selected.preview)
    d.flags[298].completed = true
    local affected = p:Invalidate("flags", 298)
    assert(table.concat(affected, ",") == "298,301")
    p:Invalidate("task", 301) -- overlapping batches need one refresh per ID
    d:refresh(298)
    assert(not p:Review())
    d:refresh(301)
    assert(p:Explain(301).current == "available" and p:Review().total == 4)
    assert(first.selected.cost.total == 14 and first.selected.preview.cost.total == 2)

    d.rules[3448].minLevel, d.who.level = 45, 44
    d:refresh(3448)
    assert(p:Explain(3448).current == "locked")
    d.who.level, d.sites[3448].xp = 45, 100000
    d:refresh(3448)
    d.sites[301].xp = 0
    assert(p:Review().selected.quest == 301) -- equal seconds, numeric tie
    for _, key in ipairs({ "travel", "combat", "waiting", "group", "revisit" }) do
        d.sites[301].cost = cost(1)
        d.sites[301].cost[key] = 50
        d:refresh(301)
        assert(p:Review().selected.quest == 3448)
    end
end

local function fairness(ns)
    -- Same synthetic locality for all eight. Two fit the normal cut.
    local p, d = setup(ns, ids)
    for _, q in ipairs(ids) do d.sites[q] = fact(298, q) end
    local report = d:all()
    assert(report.limited and #report.candidates == 2 and report.available == 8)
    for _ = 1, 20 do assert(p:Review().selected.age == 0) end
    local foreign, other = setup(ns, ids)
    assert(not p:Acknowledge(other:all()) and not foreign:Acknowledge(report))
    local served = {}
    for step = 1, #ids + 4 do
        report = p:Review()
        local winner = report.selected
        served[winner.quest] = true
        if step >= 5 then assert(winner.reason == "age") end
        assert(p:Acknowledge(report) and not p:Acknowledge(report))
        d:refresh(winner.quest)
    end
    for _, q in ipairs(ids) do
        assert(served[q] and p:Explain(q).current == "available")
    end
    local urgent, mixed = setup(ns, { 2040, 2041, 298 })
    mixed.rules[2041].closedBy = { 2040 }
    mixed.sites[2041].urgent = true
    mixed:all()
    for _ = 1, 4 do assert(urgent:Acknowledge(urgent:Review())) end
    assert(urgent:Review().selected.quest == 298 and urgent:Explain(2040).risk == 2041)
    local repeatable, rep = setup(ns, { 16, 298 })
    rep.flags[16].repeatable, rep.flags[16].completed, rep.flags[16].reset = true, true, true
    rep.sites[16].cost = cost(0)
    assert(rep:all().selected.quest == 298)
    rep.flags[298].completed = true
    rep:all()
    assert(repeatable:Review().selected.reason == "repeat")
    rep.flags[16].reset, rep.offered = nil, 16
    rep:refresh(16)
    assert(repeatable:Explain(16).gate == "offer" and repeatable:Review().state == "held")
end

local function paired(ns)
    local p, d = setup(ns, { 298, 3448 })
    d.sites[3448].cost = cost(10)
    d:all()
    local calls = 0
    local function price(a, b)
        calls = calls + 1
        assert(a ~= b)
        return fact(b, a == 298 and 50 or 2)
    end
    local best = p:Review(price).selected
    assert(calls == 2 and best.reason == "order" and best.quest == 3448)
    assert(best.against == 298 and best.saved == 39)
    local unavailable = p:Review(function(a, b)
        if a == 298 then return price(a, b) end
        error("unknown leg")
    end)
    assert(unavailable.selected.quest == 298)
    local changed, why = p:Review(function(a, b)
        p:Invalidate("task", 298)
        return price(a, b)
    end)
    assert(not changed and why == "changed" and not p:Review())
    d:refresh(298)
    assert(p:Review().selected.quest == 298)
end

local function scheduled(ns, env)
    local p, d = setup(ns, { 298, 301 })
    d.rules[301].any = { 298 }
    d:all()
    local s, frame, now = ns.Scheduler, {}, 0
    function frame:SetScript(name, fn) self[name] = fn end
    function frame.RegisterEvent() return true end
    function frame.UnregisterAllEvents() end
    env.CreateFrame = function() return frame end
    env.debugprofilestop = function() now = now + 1 return now end
    assert(s.Start(function(changes, draft)
        if not draft.ids then
            draft.ids = p:Invalidate("flags", changes.quests[1])
            draft.index = 1
        end
        local q = draft.ids[draft.index]
        if q then
            d:refresh(q)
            draft.index = draft.index + 1
            return false
        end
        draft.review = assert(p:Review())
        return true
    end))
    s.Invalidate("quest", 298)
    frame:OnUpdate()
    assert(not s.Plan() and not p:Review())
    frame:OnUpdate()
    frame:OnUpdate()
    local original = s.Plan()
    assert(original.review.selected.quest == 298)
    d.flags[298].completed = true
    s.Invalidate("quest", 298)
    frame:OnUpdate()
    local previous, _, current = s.Plan()
    assert(not current and previous == original and not p:Acknowledge(original.review))
    s.Invalidate("quest", 298) -- supersede the partial draft
    frame:OnUpdate()
    frame:OnUpdate()
    frame:OnUpdate()
    local updated, _, ready = s.Plan()
    assert(ready and updated.review.selected.quest == 301 and p:Acknowledge(updated.review))
    assert(original.review.selected.quest == 298 and not frame.OnUpdate)
    s.Stop()
end

local function guards(ns)
    assert(not ns.Planner.New(8193, function() end, function() end))
    local p, d = setup(ns, { 298, 301 })
    d.sites[298].cost.travel, d.sites[301].current = 0/0, false
    assert(d:all().state == "held" and p:Explain(298).reason == "cost")
    assert(not p:Refresh(0) and not p:Refresh(302, fact(302)))
    d.sites[298].cost, d.sites[301].current, d.sites[301].zone = cost(0), true, nil
    d.flags[298].active, d.flags[298].sessionDisabled = true, true
    assert(d:all().state == "held" and p:Explain(298).reason == "conflict" and p:Explain(301).reason == "place")
    d.flags[298].sessionDisabled = false
    d.rules[298].disabled = true
    assert(d:all().state == "held")
    d.rules[298], d.rules[301] = nil, nil
    assert(d:all().state == "held" and p:Explain(301).current == "unknown")
    d.fail = true
    local row, why = p:Refresh(298)
    assert(not row and why == "provider" and not p:Review())
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    local _, f, env, _, ns = fixture(suffix)
    f:login()
    loss(ns)
    shared(ns)
    dependencies(ns)
    fairness(ns)
    guards(ns)
    paired(ns)
    scheduled(ns, env)
    dofile("tests/planner_compare.lua")(ns, fixtures, suffix)
end
print("PASS: both manifests, global locks, conditional lookahead, shared costs, fairness and invalidation")

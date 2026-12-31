-- Stormwind endpoints and travel links are replayed in verify_travel.py.
-- Access, player state, fares, timings, stop order and joins are simulated.
local fixture = dofile("tests/fixtures/character.lua")
local city, westfall, inn = 1453, 1436, "Stormwind City"
local chain = {
    -- pickup actor (0 for an item), hand-in actor, predecessor, minimum level
    [373] = { 0, 1646, 0, 16 }, [389] = { 1646, 1719, 373, 16 }, [391] = { 1719, 1719, 389, 16 },
    [392] = { 1719, 1646, 391, 16 }, [387] = { 1719, 1719, 0, 22 }, [388] = { 1721, 1721, 0, 22 },
}

local function leg(kind, from, to, n, copper)
    return { kind = kind, from = from, to = to, seconds = n, copper = copper or 0,
        current = true, hostile = false, access = true }
end
local function route(key, ...)
    return { key = key, connected = true, legs = { ... } }
end
local function job(key, kind, stop, q)
    return { key = key, kind = kind, stop = stop, quest = q, map = city, current = true, matches = true,
        access = true, lossClear = true, ready = true, seconds = 2, copper = 0 }
end
local function quest(q, kind)
    return job(q, kind, chain[q][kind == "turnin" and 2 or 1], q)
end
local function network()
    local flight = leg("flight", westfall, city, 80, 100)
    flight.network, flight.origin, flight.destination = 1415, 4, 2
    local boat = leg("boat", 1439, city, 67)
    local tram = leg("tram", 1455, city, 74)
    boat.wait, tram.wait, boat.faction, tram.faction = 25, 16, "Alliance", "Alliance"
    local portal = leg("portal", 1416, city, 6.5)
    portal.race, portal.faction, portal.open = "Skyborne", "Alliance", true
    local teleport = leg("teleport", westfall, city, 10)
    teleport.classID, teleport.spell, teleport.reagent, teleport.quantity = 8, 3561, 17031, 1
    teleport.reserved, teleport.ready = 0, true
    local hearth = leg("hearth", westfall, city, 10)
    hearth.bind, hearth.uniqueBind = inn, true
    return flight, boat, tram, portal, teleport, hearth
end

if arg[2] == "--facts" then
    for q, row in pairs(chain) do print("quest", q, unpack(row)) end
    for _, v in ipairs({ network() }) do
        print(v.kind, v.from, v.to, v.seconds, v.origin or 0, v.destination or 0,
            v.spell or 0, v.reagent or 0, v.quantity or 0, v.race or "-", v.bind or "-")
    end
    return
end

local function setup(suffix)
    local c, f, e, ledger, ns = fixture(suffix)
    f:login()
    f.settings = e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS
    f.settings("ah on")
    f.map, f.level, f.cash, f.bind = westfall, 27, 200, inn
    f.items, f.finished, f.skillRank = { [6948] = 1, [17031] = 1 }, {}, 50
    f.nodes = { { nodeID = 4, isUndiscovered = false }, { nodeID = 2, isUndiscovered = false } }
    f.cooldown, f.clock, f.enabled = 0, 100, true
    local function forbidden() f.acted = true error("unexpected action") end
    local api = { version = 1, Navigate = forbidden, Cancel = forbidden }
    f.calls = 0
    function api.Estimate(a, b, d, map, x, y)
        f.calls = f.calls + 1
        assert(a == nil and b == nil and d == nil and map == city and x == 0.576 and y == 0.478)
        if f.event then f:fire(f.event) end
        if f.raise then error("offline") end
        return f.eta, f.reason
    end
    e.Polestar = { Nav = { API = api } }
    e.UseItemByName, e.CastSpellByID, e.TakeTaxiNode, e.BuyTrainerService = forbidden, forbidden, forbidden, forbidden
    e.C_Map = { GetBestMapForUnit = function() return f.map end,
        GetPlayerMapPosition = function() return { x = 0.4, y = 0.5 } end }
    e.UnitOnTaxi = function() return f.flying == true end
    e.UnitFactionGroup = function() return f.side or "Alliance" end
    e.UnitRace = function() return "Example", f.race or "Human", 1 end
    e.UnitClass = function() return "Example", "MAGE", f.class or 8 end
    e.GetMoney = function() return f.cash end
    e.GetBindLocation = function() return f.bind end
    e.GetTime = function() return f.clock end
    e.C_Item.GetItemCount = function(item) return f.items[item] end
    e.C_Item.GetItemCooldown = function(item)
        assert(item == 6948)
        return f.cooldown == 0 and 0 or 90, f.cooldown, f.enabled
    end
    e.C_TaxiMap = { GetTaxiNodesForMap = function(map) if map == 1415 then return f.nodes end end }
    e.C_MountJournal = { GetMountInfoByID = function(id)
        return "example", nil, nil, nil, f.usable, nil, nil, nil, nil, nil, f.collected, id
    end }
    e.C_SpellBook = { IsSpellKnown = function(id) return id == 3561 and f.known end }
    e.C_Spell = { IsSpellUsable = function() return f.cast end }
    e.C_SkillInfo = { GetSkillLineInfoByID = function(id)
        return { isHeader = false, skillID = id, rank = f.skillRank, maxRank = 300 }
    end }
    e.C_QuestLog.IsOnQuest = function(q) return f.log[q] == true end
    e.C_QuestLog.ReadyForTurnIn = function(q) return f.finished[q] == true end
    e.C_QuestLog.IsComplete = e.C_QuestLog.ReadyForTurnIn
    e.C_QuestLog.GetQuestObjectives = function(q)
        if q == 391 then return { { type = "item", numFulfilled = 1, numRequired = 1, finished = true } } end
        return {}
    end
    ledger.Rules = function(q)
        local d = chain[q]
        return { complete = true, minLevel = d[4], any = d[3] > 0 and { d[3] } or nil, side = "A" }
    end
    local run = { safe = true, budget = 200, timed = false, secondsPerCopper = 0.5, freeLogSlots = 3,
        city = { map = city, faction = "Alliance", current = true, hostile = false, access = true, x = 0.576, y = 0.478 },
        visits = { [1] = 3, [2] = 6, [1646] = 9, [1719] = 10, [1721] = 11 },
        tasks = { job(1, "bank", 1) }, routes = { route(1, leg("walk", westfall, city, 180)) } }
    local function plan(routes)
        if routes then run.routes = routes end
        run.serial, run.at = c.Stamp()
        local result, why = ns.City.Plan(run)
        assert(not f.acted)
        return result, why
    end
    return f, run, plan, api, ns
end

-- Verified travel records are supplied by verify_starts.py. Both ends are
-- assumed accessible for this test so the leg's own restriction must decide.
if arg[2] == "--services" then
    for _, suffix in ipairs({ "", "_Camelot" }) do
        local f, run, _, _, ns = setup(suffix)
        for row in io.lines(arg[3]) do
            local fields = {}
            for v in row:gmatch("%S+") do fields[#fields+1] = v end
            local service = leg(fields[3], tonumber(fields[4]), tonumber(fields[5]), tonumber(fields[6]))
            service.wait, service.open = tonumber(fields[7]), true
            if fields[8] == "both" then service.neutral = true else service.faction = fields[8] end
            if fields[9] ~= "-" then service.race = fields[9] end
            f.side, f.race, f.map = fields[1], fields[2], service.from
            run.city.faction, run.city.map, run.routes = nil, service.to, { route(1, service) }
            local result = assert(ns.Travel.Compare(run, 0, 0))
            assert(result.state == fields[10], row)
            if result.route then assert(result.route.total == service.seconds + service.wait) end
            assert(not f.acted)
        end
    end
    return
end

local function airships(suffix)
    local f, run, _, _, ns = setup(suffix)
    local ship = leg("zeppelin", 1411, 1420, 131)
    ship.faction, ship.wait = "Horde", 188
    f.side, f.race, f.map = "Horde", "Orc", ship.from
    run.city.map, run.city.faction, run.routes = ship.to, nil, { route(1, ship) }
    local function compare() return assert(ns.Travel.Compare(run, 0, 0)) end
    assert(compare().route.total == 319)
    f.side, f.race = "Alliance", "Human"
    assert(compare().alternatives[1].reason == "faction" and compare().state == "blocked")
    f.side, f.race = "Horde", "Scourge"
    ship.from, ship.to, ship.seconds = 1420, 1411, 105
    assert(compare().state == "unknown")
    f.map, run.city.map = ship.from, ship.to
    assert(compare().route.total == 293)
    ship.wait = nil
    assert(compare().alternatives[1].reason == "schedule")
    ship.wait, ship.hostile = 188, true
    assert(compare().state == "blocked")
    ship.hostile, ship.access = false, nil
    assert(compare().state == "unknown")
    ship.access, ship.neutral = true, true
    assert(compare().state == "unknown")
    ship.faction, ship.neutral = nil, nil
    for _, kind in ipairs({ "boat", "tram", "zeppelin", "airship" }) do
        ship.kind = kind
        assert(compare().state == "unknown")
    end
    -- Zephras Isle departures are faction-specific. The onward portal
    -- independently checks the race token. The transfer walk is synthetic.
    local sky, walk, portal = leg("airship", 2521, 1416, 131), leg("walk", 1416, 1416, 20),
        leg("portal", 1416, 1453, 6.5)
    sky.wait, sky.faction = 189, "Alliance"
    portal.race, portal.faction, portal.open = "Skyborne", "Alliance", true
    f.map, run.city.map, run.routes = sky.from, portal.to, { route(1, sky, walk, portal) }
    f.race = "Skyborne"
    assert(compare().state == "blocked")
    f.side = "Alliance"
    assert(compare().route.total == 346.5)
    f.race = "Human"
    assert(compare().alternatives[1].reason == "race" and compare().state == "blocked")
    f.race, sky.access = "Skyborne", nil
    assert(compare().state == "unknown")
    sky.access, portal.open = true, nil
    assert(compare().state == "unknown")
    local horde = leg("airship", 2521, 1412, 147)
    horde.wait, horde.faction = 170, "Horde"
    run.city.map, run.routes = horde.to, { route(1, horde) }
    assert(compare().state == "blocked")
    f.side = "Horde"
    assert(compare().route.total == 317)
    assert(not f.acted)
end

local function journeys(suffix)
    local f, run, plan = setup(suffix)
    local flight, boat, tram, portal, teleport, hearth = network()
    local walk = run.routes[1]
    local mount = leg("mount", westfall, city, 115)
    mount.mount = 1 -- synthetic mount
    local routes = { walk, route(2, flight), route(3, mount), route(4, hearth), route(5, teleport) }
    f.cooldown = 300
    local first = plan(routes)
    assert(first.route.key == 2 and first.route.total == 85 and first.route.score == 135)
    assert(first.route.legs[1].destination == 2 and first.alternatives[1].total == 185)
    f.nodes[2].isUndiscovered = true
    f:fire("TAXI_NODE_STATUS_CHANGED")
    assert(plan().route.key == 1 and plan().alternatives[2].reason == "undiscovered")
    f.nodes[2].isUndiscovered = false
    f.nodes[1].isUndiscovered = true
    assert(plan().route.key == 1)
    f.nodes[1].isUndiscovered = false
    flight.destination = 7 -- absent from this observation
    assert(plan().alternatives[2].state == "unknown")
    flight.destination, flight.copper = 2, nil
    assert(plan().alternatives[2].reason == "fare")
    flight.copper = 100
    f.collected, f.usable = true, true
    assert(plan().route.key == 3)
    run.secondsPerCopper = 0
    assert(plan().route.key == 2)
    f.cash = 99
    assert(plan().route.key == 3)
    f.usable = false
    assert(plan().route.key == 1)
    f.cash, run.budget = 200, 99
    assert(plan().alternatives[2].reason == "budget")
    f.cooldown = 30
    local stone = plan()
    assert(stone.route.key == 4 and stone.route.legs[1].wait == 20 and stone.route.total == 35)
    run.limit = 34
    assert(not plan().route)
    run.limit, f.clock = nil, 120
    assert(plan().route.total == 15)
    f.enabled = false
    assert(plan().alternatives[4].reason == "cooldown")
    f.enabled, hearth.uniqueBind = true, nil
    assert(plan().alternatives[4].state == "unknown")
    hearth.uniqueBind, f.cooldown, f.bind = true, 0, "Other"
    f:fire("HEARTHSTONE_BOUND")
    assert(plan().route.key == 1)
    f.bind, f.items[6948] = inn, 0
    assert(plan().alternatives[4].reason == "stone")
    f.known, f.cast = true, true
    assert(plan().route.key == 5)
    teleport.reserved = 1
    assert(plan().alternatives[5].reason == "reagent")
    teleport.reserved, f.class = 0, 1
    assert(plan().alternatives[5].reason == "class")
    f.class, f.known = 8, false
    assert(plan().route.key == 1)
    f.known, teleport.ready = true, false
    assert(plan().route.key == 1)
    teleport.ready, f.items[6948], run.timed = true, 1, true
    assert(plan().route.key == 1)
    run.timed = false
    f.cooldown = 60
    local approach = leg("walk", westfall, westfall, 20)
    local delayed = plan({ route(1, approach, hearth) })
    assert(delayed.route.legs[2].wait == 10 and delayed.route.total == 45)
    local another = leg("hearth", city, city, 10)
    assert(plan({ route(1, hearth, another) }).alternatives[1].reason == "repeatCast")
    f.map = 1439
    local sea = plan({ route(6, boat) })
    assert(sea.route.total == 97 and sea.route.legs[1].wait == 25)
    boat.wait = nil
    assert(plan().state == "unknown")
    f.map = 1455
    assert(plan({ route(7, tram) }).route.total == 95)
    f.map = 1416
    assert(plan({ route(8, portal) }).state == "blocked")
    f.race = "Skyborne"
    assert(plan().route.total == 11.5)
    portal.open = false
    assert(plan().state == "blocked")
    f.map = westfall
    local link = leg("walk", westfall, 1455, 100)
    assert(plan({ route(9, link, tram) }).route.total == 195)
    link.hostile = true
    assert(plan().alternatives[9].reason == "hostile")
    link.hostile, link.to = false, 1439
    assert(plan().state == "unknown")
    run.city.hostile = true
    assert(plan().reason == "hostile")
    run.city.hostile, f.side = false, "Horde"
    assert(plan().reason == "faction")
    if suffix == "" then print("Travel | flight, mount, hearth, boat, tram, zeppelin, airship, portal, teleport, faction and fare checks") end
end

local function stormwind(suffix, emit)
    local f, run, plan = setup(suffix)
    local flight = network()
    local bank, vendor, auction = job(1, "bank", 1), job(2, "vendor", 1), job(3, "auction", 1)
    local class, prof, prep = job(4, "class", 2), job(5, "profession", 2), job(6, "dungeon", 2)
    local learn, train = job(7, "classTraining", 2), job(8, "professionTraining", 2)
    class.classID, prof.skill, prep.instance = 8, 164, 34
    learn.classID, train.skill, learn.copper, train.seconds = 8, 164, 5000, 900
    vendor.copper, auction.copper = 30, 30
    f.log[373], f.finished[373] = true, true
    local returnLetter, pickup = quest(373, "turnin"), quest(389, "pickup")
    run.tasks = { learn, vendor, auction, train, bank, returnLetter, pickup, quest(388, "pickup"),
        class, prof, prep, quest(387, "pickup") }
    run.limit, run.budget = 137, 160
    if suffix == "" and arg[2] == "--bench" then
        local times = {}
        for i = 1, 200 do
            local start = os.clock()
            assert(plan({ route(1, flight) }).state == "feasible")
            times[i] = (os.clock() - start) * 1000
        end
        table.sort(times)
        print(("200 Stormwind reviews, CPU ms | median %.3f | p95 %.3f | max %.3f"):format(
            times[100], times[190], times[200]))
    end
    local result = plan({ route(1, flight) })
    assert(result.state == "feasible" and result.work == 57 and result.spending == 60)
    assert(#result.stops == 5 and #result.stops[1].tasks == 3 and result.stops[1].tasks[1].kind == "bank")
    assert(result.stops[2].tasks[3].instance == 34 and result.stops[3].tasks[1].quest == 373)
    assert(#result.optional == 2 and result.route.copper == 160 and result.route.total == 137)
    assert(#result.held == 1 and result.held[1].after == 373 and not f.flags[373])
    f.settings("budget 159")
    assert(plan().state == "blocked" and run.budget == 160)
    f.settings("budget wallet")
    f.settings("ah off")
    f.settings("group defer")
    local held = plan().held
    assert(held[1].reason == "auctionDisabled" and held[2].reason == "groupDeferred")
    f.settings("group allow")
    f.settings("ah on")
    run.budget = 159
    assert(plan().state == "blocked" and not plan().stops)
    run.budget, run.limit = 160, 136
    assert(plan().state == "blocked")
    run.limit, run.tasks = nil, { train, learn }
    local idle = plan()
    assert(idle.state == "idle" and #idle.optional == 2 and not idle.route)
    f.skillRank = 0
    run.tasks = { prof, train, class }
    local noSkill = plan()
    assert(noSkill.held[1].reason == "profession" and noSkill.optional[1].reason == "profession")
    assert(noSkill.stops[1].tasks[1].kind == "class")
    f.map, run.tasks = city, { pickup }
    local localTrip = route(1, leg("walk", city, city, 15))
    assert(plan({ localTrip }).state == "held")
    local function finish(q)
        f.log[q], f.flags[q] = nil, true
        f:fire("QUEST_TURNED_IN", q)
    end
    finish(373)
    assert(plan().stops[1].tasks[1].quest == 389)
    f.log[389], f.finished[389] = true, true
    f:fire("QUEST_ACCEPTED", 389)
    run.tasks = { quest(391, "pickup"), quest(389, "turnin"), quest(387, "pickup") }
    local warden = plan()
    assert(#warden.stops == 1 and warden.work == 14 and warden.held[1].after == 389)
    assert(warden.stops[1].tasks[1].quest == 389 and warden.stops[1].tasks[2].quest == 387)
    finish(389)
    run.tasks, run.freeLogSlots = { quest(391, "pickup") }, 0
    assert(plan().held[1].reason == "log")
    run.freeLogSlots = 1
    assert(plan().stops[1].tasks[1].quest == 391)
    f.log[391] = true
    f:fire("QUEST_ACCEPTED", 391)
    run.tasks = { quest(391, "turnin"), quest(392, "pickup") }
    assert(plan().state == "held")
    f.finished[391] = true
    f:fire("QUEST_LOG_UPDATE")
    assert(plan().stops[1].tasks[1].quest == 391 and plan().held[1].after == 391)
    finish(391)
    run.tasks = { quest(392, "pickup") }
    assert(plan().stops[1].tasks[1].quest == 392)
    run.tasks[1].lossClear = false
    assert(plan().held[1].reason == "loss")
    if emit then
        emit("cross-zone", "westfall-stormwind", ("%s stops=%d seconds=%d copper=%d turnin=%d heldAfter=%d"):format(
            result.state, #result.stops, result.route.total, result.route.copper,
            result.stops[3].tasks[1].quest, result.held[1].after))
        local tasks = warden.stops[1].tasks
        emit("cross-zone", "warden", ("order=%d,%d heldAfter=%d"):format(
            tasks[1].quest, tasks[2].quest, warden.held[1].after))
    elseif suffix == "" then print("Stormwind | 9 errands, 5 stops, 1 fare, 2 optional | recheck 373 -> 389 -> 391 -> 392") end
end

local function unknowns(suffix)
    local f, run, plan, api, ns = setup(suffix)
    local walk = leg("walk", westfall, city)
    walk.useNav = true
    local first, second = route(10, walk), route(9, walk)
    f.eta = 100
    assert(plan({ first }).state == "unknown" and f.calls == 0)
    first.navMatch, second.navMatch = true, true
    walk.hostile = nil
    assert(plan().state == "unknown" and f.calls == 0)
    walk.hostile = false
    assert(plan({ first, second }).route.key == 9 and f.calls == 1)
    assert(plan({ second, first }).route.key == 9 and f.calls == 2)
    for _, why in ipairs({ "busy", "invalid", "unknown" }) do
        f.eta, f.reason = nil, why
        local unavailable = plan()
        assert(unavailable.state == "unknown" and unavailable.alternatives[9].reason == why)
        assert(not unavailable.route and not unavailable.stops)
    end
    f.reason, f.eta = nil, 0/0
    assert(plan().state == "unknown")
    f.eta, f.raise = 100, true
    assert(plan().state == "unknown")
    f.raise, api.version = false, 2
    assert(plan().alternatives[9].reason == "nav")
    assert(plan({ first, route(2, leg("walk", westfall, city, 120)) }).route.key == 2)
    api.version, f.event = 1, "PLAYER_MONEY"
    local changed, why = plan()
    assert(not changed and why == "changed")
    assert(not ns.City.Plan(run))
    f.event, f.combat = nil, true
    assert(plan().state == "unknown")
    f.combat, f.flying = false, true
    assert(plan().reason == "inTransit")
    f.flying = false
    assert(plan({}).reason == "noRoute")
    assert(not plan({ first, first }))
    local oversized = {}
    for i = 1, 9 do oversized[i] = route(i, walk) end
    assert(not plan(oversized))
    assert(plan({ route(2, walk, walk, walk, walk, walk) }).state == "unknown")
    local duplicate = quest(389, "pickup")
    local original = run.tasks
    run.tasks = { duplicate, job(2, "turnin", 1719, 389) }
    assert(not plan({ first }))
    run.tasks = original
    run.safe = false
    assert(not plan({ first }))
    run.safe, run.tasks[2] = true, run.tasks[1]
    assert(not plan())
    run.tasks[2], run.city.x = nil, 57.6
    assert(not plan())
    run.city.x, run.tasks[1].current = 0.576, false
    assert(plan().state == "held")
end

if ... == "baseline" then return stormwind end

for _, suffix in ipairs({ "", "_Camelot" }) do
    journeys(suffix)
    airships(suffix)
    stormwind(suffix)
    unknowns(suffix)
end
print("PASS: both manifests, city batches, optional training, travel capabilities and unknown routes")

-- Phase 05 IDs. Complete rules, disablement, reset windows and player
-- observations are controlled examples, never claims about the server.
local addon, folder = "PolestarCompanion", arg[1] .. "/"

local function loadLedger(suffix)
    local ns, env = {}, {
        type = type, ipairs = ipairs, pairs = pairs, math = math, assert = assert, pcall = pcall,
        table = table, next = next, tonumber = tonumber, SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(),
    }
    env._G = env
    for file in io.lines(folder .. addon .. suffix .. ".toc") do
        if file:match("%.lua$") then setfenv(assert(loadfile(folder .. file)), env)(addon, ns) end
    end
    assert(env.SLASH_POLESTARCOMPANIONLEDGER1 == "/pcledger")
    return ns
end

local function model(ledger)
    local data = { flags = {}, skill = {}, recipe = {}, holiday = {}, reputation = {}, offer = {},
        identity = { level = 15, side = "H", classBit = 1024, raceBit = 32 } }
    local rules = {
        [27] = { zone = 1412, minLevel = 16, side = "H", classes = 1024 },
        [28] = { zone = 1412, logZone = 1450, any = { 27 } },
        [90] = { zone = 1431, skill = 185, skillRank = 50 },
        [282] = { closedBy = { 287 } }, [287] = {},
        [555] = { choice = 7321, closedBy = { 7321 } },
        [7321] = { choice = 555, closedBy = { 555 } },
        [16] = { repeatable = true }, [172] = { holiday = 10 },
        [5201] = { rep = { faction = 589, standing = 4, points = 1500 } },
        [533] = {}, [535] = { parent = 533 }, [2] = { races = 2 ^ 33, maxLevel = 60 },
        [5] = { disabled = true }, [4604] = { any = { 2955, 4605 } }, [4605] = {},
        [2842] = { active = 2841, all = { 27, 28 } }, [2841] = {},
        [95042] = { doneBy = { 95111 } }, [95111] = {},
    }
    for id, rule in pairs(rules) do
        rule.complete, rule.confirmed = true, true
        data.flags[id] = { active = false, completed = false, repeatable = rule.repeatable or false }
    end
    local reads = {}
    local book = ledger.New(function(id) reads[id] = (reads[id] or 0) + 1 return rules[id] end,
        function(kind, key)
            if kind == "identity" then return data.identity end
            return data[kind][key]
        end)
    local function expect(id, now, lifetime, why)
        local entry = book:Refresh(id)
        assert(entry.current == now and entry.lifetime == lifetime and entry.reason == why,
            id .. " " .. entry.current .. " / " .. entry.lifetime .. " / " .. entry.reason)
        assert(entry.lifetimeReason and #entry.reasons > 0)
        return entry
    end
    return book, rules, data, reads, expect
end

local function progress(ledger)
    local book, rules, d, reads, expect = model(ledger)
    expect(27, "locked", "potential", "level/16")
    expect(28, "locked", "potential", "any")
    assert(book.totals.total == 2 and book.totals.goals == 2 and book.totals.credited == 0)
    assert(book.zones[1412].total == 1 and book.zones[1450].total == 1)
    d.identity.level = 16
    assert(table.concat(book:Affected("identity")) == "27")
    assert(expect(27, "available", "potential", "open").canAccept)
    d.flags[27].active = true
    expect(27, "active", "potential", "log")
    d.flags[27].active, d.flags[27].completed = false, true
    assert(table.concat(book:Affected("flags", 27), ",") == "27,28")
    for _, q in ipairs(book:Affected("flags", 27)) do book:Refresh(q) end
    assert(book.rows[28].current == "available" and not book.rows[28].ever and reads[28] == 2)
    assert(book.rows[27].current == "completed" and book.totals.earned == 1)
    expect(27, "completed", "completed", "flag")
    rules[28].logZone = nil
    book:Refresh(28)
    assert(book.totals.total == 2 and book.zones[1450].total == 0 and book.zones[1412].total == 2)
    assert(book.totals.earned == 1 and book.zones[1412].credited == 1)
    assert(not pcall(book.Refresh, book, 0) and book.totals.total == 2)
    assert(expect(2955, "unknown", "unknown", "unresolved").ever == nil)
    d.flags[2955] = { completed = true, active = false }
    expect(2955, "completed", "completed", "flag")
    assert(book.rows[2955].bucket == "unknown" and book.totals.credited == 2 and book.totals.earned == 1)
    d.flags[2955] = nil
    expect(4604, "unknown", "unknown", "any")
    d.flags[4605].completed = true
    expect(4604, "available", "potential", "open")
    d.flags[95111].active = true
    assert(not expect(95042, "unknown", "unknown", "proxy/95111").ever)
    d.flags[2841].active = true
    expect(2842, "locked", "potential", "all/28")
    d.flags[28].completed = true
    expect(2842, "available", "potential", "open")
end

local function gates(ledger)
    local book, rules, d, _, expect = model(ledger)
    expect(5, "disabled", "disabled", "server")
    expect(2, "ineligible", "ineligible", "race")
    d.identity.raceBit, d.identity.level = 2 ^ 33, 60
    expect(2, "available", "potential", "open")
    d.identity.level = 61
    expect(2, "ineligible", "ineligible", "maximum/60")
    d.identity.level, d.identity.classBit = 60, 1
    expect(27, "ineligible", "ineligible", "class")
    d.identity.classBit, d.identity.side = 1024, "A"
    expect(27, "ineligible", "ineligible", "faction")
    d.identity.side = nil
    expect(27, "unknown", "unknown", "faction")
    d.identity.side = "H"
    expect(27, "available", "potential", "open") -- grey quests remain
    expect(172, "unknown", "unknown", "holiday/10")
    d.holiday[10] = { open = false }
    expect(172, "deferred", "potential", "holiday/10")
    d.holiday[10].open = true
    expect(172, "available", "potential", "open")
    d.reputation[589] = { reaction = 4, standing = 2499, lower = 1000 }
    expect(5201, "locked", "potential", "reputation/589")
    d.reputation[589].standing = 2500
    expect(5201, "available", "potential", "open")
    expect(90, "unknown", "unknown", "profession/185")
    d.skill[185] = { rank = 0 }
    assert(expect(90, "deferred", "conditional", "profession/185").bucket == "conditional")
    d.skill[185].rank = 49
    expect(90, "locked", "potential", "rank/185")
    d.skill[185].rank = 50
    expect(90, "available", "potential", "open")
    d.flags[90].completed = true
    expect(90, "completed", "completed", "flag")
    local earned = book.totals.earned
    d.skill[185].rank, d.flags[90].completed = 0, nil
    assert(table.concat(book:Affected("skill", 185)) == "90")
    expect(90, "deferred", "completed", "profession/185")
    assert(book.totals.earned == earned and book.rows[90].ever and d.skill[185].rank == 0)
    rules[90].skill, rules[90].reqSpell = nil, 9787
    d.recipe[9787] = { spellKnown = false }
    expect(90, "locked", "completed", "spell/9787")
    assert(#book:Affected("skill", 185) == 0)
    d.recipe[9787].spellKnown, rules[90].exclSpells = true, { 17039 }
    d.recipe[17039] = { spellKnown = true }
    expect(90, "exclusive", "completed", "specialization/17039")
end

local function choices(ledger)
    for _, first in ipairs({ 555, 7321 }) do
        local book, rules, d, _, expect = model(ledger)
        local other = rules[first].choice
        local open = expect(first, "exclusive", "exclusive", "choice/" .. other)
        assert(open.canAccept and open.choice == other)
        d.flags[first].active = true
        local blocked = expect(other, "exclusive", "exclusive", "closedBy/" .. first)
        assert(blocked.canAccept == false and book.totals.goals == 0)
        d.flags[first].active, d.flags[first].completed = false, true
        expect(first, "completed", "completed", "flag")
        expect(other, "missed", "missed", "closedBy/" .. first)
        assert(book.totals.total == 2 and book.totals.credited == 1 and book.totals.goals == 0)
    end
    local book, rules, d, _, expect = model(ledger)
    d.flags[287].completed = true
    expect(282, "missed", "missed", "closedBy/287")
    for _, blockers in ipairs({ { 287, 2955 }, { 2955, 287 } }) do
        rules[282].closedBy = blockers
        expect(282, "exclusive", "unknown", "closedBy/287")
    end
    rules[282].closedBy = { 287 }
    rules[282].disputed = true
    expect(282, "exclusive", "unknown", "closedBy/287")
    rules[282].disputed = nil
    rules[282].confirmed = false
    expect(282, "exclusive", "exclusive", "closedBy/287")
    rules[282].complete = false
    expect(282, "exclusive", "unknown", "closedBy/287")
    d.flags[533].completed = true
    expect(535, "missed", "missed", "held/533")
    d.flags[533].repeatable = true
    expect(535, "locked", "potential", "held/533")
    expect(16, "repeatable", "potential", "open")
    d.flags[16].completed = true
    expect(16, "unknown", "completed", "reset")
    d.flags[16].reset = false
    expect(16, "deferred", "completed", "reset")
    d.flags[16].reset = true
    expect(16, "repeatable", "completed", "open")
    d.flags[16].active = true
    expect(16, "active", "completed", "log")
    assert(book.totals.buckets.repeatable == 1 and book.totals.credited == 1 and book.totals.earned == 0)
    d.flags[16].active, d.flags[16].repeatable = false, false
    assert(expect(16, "completed", "completed", "flag").repeatable == nil)
    d.flags[287].completed, d.flags[287].active = false, false
    rules[282].complete = true
    expect(282, "available", "potential", "open")
end

local function drift(ns)
    local ledger = ns.Ledger
    local function row(other)
        return { minLevel = 2, all = { other }, any = {}, closedBy = {}, zone = 1429 }
    end
    ns.QuestData.Lookup = function() return row(27) end
    ns.CodexGates = function() return row(28) end
    local rule = ledger.Rules(90)
    assert(rule.disputed and #rule.all == 0)
    ns.Character.Read = function(kind)
        if kind == "identity" then return { state = "known", level = 60 } end
        return { state = "known", active = false, completed = false, repeatable = false }
    end
    ns.Character.Current = function() return true end
    assert(ledger.Lookup(90).reason == "dispute")
    ns.Character.Current = function() return false end
    assert(ledger.Lookup(90).reason == "changed")
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    local ns = loadLedger(suffix)
    progress(ns.Ledger)
    gates(ns.Ledger)
    choices(ns.Ledger)
    drift(ns)
end
print("PASS: both manifests, 11 statuses, lifetime history, choices, repeat windows, zones and incremental counts")

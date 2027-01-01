-- Packaged reader under a simulated client. Every lookup must be explicit.
local addon, folder = "PolestarCompanion", arg[1] .. "/"
local function exercise(suffix)
    local ns, calls, state, printed, locale = {}, 0, "unloaded", "", "enUS"
    local env = {
        assert = assert, type = type, pcall = pcall, pairs = pairs, next = next, table = table,
        GetLocale = function() return locale end, SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(),
        print = function(line) printed = line end,
    }
    env._G = env
    for file in io.lines(folder .. addon .. suffix .. ".toc") do
        if file:match("%.lua$") then setfenv(assert(loadfile(folder .. file)), env)(addon, ns) end
    end
    local access = ns.QuestData
    local function missing(id, reason)
        local row, why = access.Lookup(id)
        assert(not row and why == reason, tostring(why))
    end
    assert(printed == "" and access.Status() == "missing")
    missing(555, "missing")
    for _, bad in ipairs({ 0, -1, 0.1, "555", {}, false, 2147483648, math.huge }) do missing(bad, "invalid") end
    local pack = "Polestar_QuestDB"
    local meta = { schema = 2, quests = 6197, npcs = 5864, objects = 1231, items = 3146 }
    local enabled, registered, version = true, true, "0.5.1"
    local record = { [1] = "fixture", [10] = { 4606, 4605 }, [11] = { 4603, 2953 } }
    local q = {
        ADDON = pack, _data = { meta = meta },
        F = { TITLE = 1, PRE = 10, PRE_ALL = 17, EXCL = 11, DONE_BY = 21 },
        IsLoaded = function() return registered end,
        IsEnabled = function() return enabled end,
        QuestRecord = function(id)
            calls = calls + 1
            if id == 4604 or id == 654 then return record end
        end,
    }
    env.Polestar = { API = { version = 1 }, version = "0.5.1", QuestDB = q }
    missing(4604, "unknown")
    env.C_AddOns = dofile("tests/fixtures/loader.lua")({
        IsAddOnLoaded = function(name)
            assert(name == pack)
            return state ~= "unloaded", state == "ready"
        end,
        GetAddOnMetadata = function(name, key)
            assert(name == pack and key == "Version")
            return version
        end,
    })
    missing(4604, "unloaded")
    state = "loading"
    missing(4604, "loading")
    state, enabled = "ready", false
    missing(4604, "disabled")
    registered, enabled = false, true
    missing(4604, "unknown")
    registered, version = true, "different"
    missing(4604, "incompatible")
    version, meta.schema = "0.5.1", 1
    missing(4604, "incompatible")
    meta.schema, q.FollowUpsReady = 2, function() end
    missing(4604, "incompatible")
    q.FollowUpsReady, q.F.PRE = nil, 11
    missing(4604, "incompatible")
    q.F.PRE = 10
    assert(not access.Catalog())
    local sample = { 27, 28 }
    q.QuestIds = function() return sample end
    assert(not pcall(access.Catalog))
    sample[6197] = 555
    for i = 3, 6196 do sample[i] = 28 end
    local catalog = access.Catalog()
    assert(catalog.current() and catalog.at(2) == 28 and not pcall(catalog.at, 3))
    sample[2] = nil
    assert(not pcall(catalog.at, 2))
    q.QuestIds = function() error("restricted") end
    assert(not catalog.current())
    env.SlashCmdList.POLESTARCOMPANION()
    assert(printed:find("QuestDB ready") and calls == 0)
    locale = "deDE"
    env.SlashCmdList.POLESTARCOMPANION()
    assert(printed:find("QuestDB bereit") and calls == 0)
    local row, reason = access.Lookup(4604)
    assert(calls == 1 and reason == "ok" and row.id == 4604 and row.source == pack)
    assert(row.any[1] == 4605 and row.closedBy[1] == 2953 and #row.all == 0)
    row.any[1] = 0
    assert(access.Lookup(4604).any[1] == 4605 and record[10][1] == 4606)
    missing(2955, "unresolved")

    -- Check a reduced item-only timed start, malformed alternatives and schema drift.
    local previous = record
    record = { [1] = "fixture", [9] = 8524, [20] = 7200 }
    q.F.MIN, q.F.RACES, q.F.CLASSES, q.F.FACTION = 3, 4, 5, 6
    q.F.ZONE, q.F.SKILL, q.F.HOLIDAY, q.F.RACE_HIGH = 13, 15, 16, 18
    q.F.START, q.F.START_ITEM, q.F.LIMIT = 7, 9, 20
    local timed = access.Lookup(654, true)
    assert(timed.timeLimit == 7200 and timed.starterItems[1] == 8524 and timed.itemOnly)
    timed.starterItems[1] = 0
    assert(access.Lookup(654, true).starterItems[1] == 8524)
    for _, field in ipairs({ 7, 9, 20 }) do
        local original = record[field]
        for _, invalid in ipairs({ 0, "8524", { 8524, 8524 }, { [2] = 8524 } }) do
            record[field] = invalid
            local bad, why = access.Lookup(654, true)
            assert(not bad and why == "unknown")
        end
        record[field] = original
    end
    q.F.LIMIT = 19
    assert(not access.Lookup(654, true))
    record = previous
    for _, bad in ipairs({ {}, { 4604 }, { 4605, 4605 }, { [2] = 4605 }, { [41] = 4605 }, "4605" }) do
        record[10] = bad
        missing(4604, "unknown")
    end
    q.QuestRecord = function() error("restricted") end
    missing(4604, "unknown")
    env.C_AddOns.IsAddOnLoaded = function() return true end
    assert(access.Status() == "unknown")
    env.C_AddOns.IsAddOnLoaded = function() error("restricted") end
    assert(access.Status() == "unknown")
end

exercise("")
exercise("_Camelot")

-- Triples are (prerequisite, dependent, predicate). Check first, last, collision
-- replacement, gaps and isolation between generations under every layout.
local new = dofile("tools/Reverse.lua")
local numbers = { 533, 535, 3, 2841, 2842, 4 }
local bytes = string.char(0, 2, 21, 0, 2, 23, 3, 0, 11, 25, 0, 11, 26, 4)
for _, data in ipairs({ numbers, bytes }) do
    for _, slots in ipairs({ 0, 8 }) do
        local query, received = new(data, slots), {}
        local function add(id, tag) received[#received + 1] = id .. "/" .. tag end
        assert(query(533, add) == 1 and query(533, add) == 1)
        assert(query(533 + 8, add) == 0 and query(533, add) == 1)
        assert(query(2841, add) == 1 and query(4604, add) == 0)
        assert(table.concat(received, " ") == "535/3 535/3 535/3 2842/4")
        assert(new({}, slots)(533, add) == 0)
        assert(not pcall(query, -1, add))
    end
end
assert(not pcall(new, "short", 0) and not pcall(new, {}, 9))
print("PASS: QuestDB guard, partial load, isolated query results, locales and reverse readers (mock)")

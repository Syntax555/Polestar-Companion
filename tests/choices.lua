-- Run against both manifests. Optional arg[2] is staged only by verify_choices.py.
local addon = "PolestarCompanion"
local folder = (arg[1] or "addon/" .. addon) .. "/"

local function quest(id, closedBy, parent, active)
    return {
        id = id, objectives = {}, start = {}, ["end"] = {},
        closedBy = closedBy, parent = parent, activePre = active,
    }
end

local function mock()
    local meta = {
        build = "1.60.1.70888", builtAt = "2026-12-21T10:01:28.000Z",
        schema = 1, localExtras = false, counts = { quest = 6197 },
    }
    local rows = {
        [555] = quest(555, { 7321 }), [7321] = quest(7321, { 555 }),
        [282] = quest(282, { 287 }), [287] = quest(287),
        [533] = quest(533), [535] = quest(535, nil, 533),
        [2841] = quest(2841), [2842] = quest(2842, nil, nil, { 2841 }),
        [235] = quest(235, { 6383, 742, 6382 }), [742] = quest(742, { 6383, 235, 6382 }),
        [6382] = quest(6382, { 235, 742 }), [6383] = quest(6383),
    }
    return {
        IsLoaded = function() return true end,
        Meta = function() return meta end,
        Quest = function(id) return rows[id] end,
    }
end

local function replay(host, language)
    -- Stub the host, execute the pinned reader and registrations without game,
    -- filesystem, package or network APIs in the chunks' environment.
    local env = {
        Polestar = host, type = type, tonumber = tonumber, tostring = tostring,
        pairs = pairs, ipairs = ipairs, string = string, math = math, table = table,
        setmetatable = setmetatable, next = next, GetLocale = function() return language end,
    }
    env._G = env
    host.OnInit, host.RegisterEvent = function() end, function() end
    host.Compat = { GetQuestTitle = function() return nil end }
    for _, file in ipairs({ "Polestar/Core/LuaChunks", "Polestar/Core/Names",
                            "Polestar/Lookup/Codex", "Polestar_Codex/Meta",
                            "Polestar_Codex/Quests1", "Polestar_Codex/Quests2" }) do
        setfenv(assert(loadfile(arg[2] .. "/" .. file .. ".lua")), env)("Polestar", host)
    end
    return host.Codex
end

local function exercise(suffix, language)
    local printed, calls, loads, locale = {}, 0, 0, "enUS"
    local host = { version = "0.5.1", API = { version = 1 } }
    host.Data = { Pack = function() loads = loads + 1 end }
    local codex = arg[2] and replay(host, language) or mock()
    host.Codex = codex
    local get = codex.Quest
    codex.Quest = function(id)
        calls = calls + 1
        return get(id)
    end
    codex.Load = function() loads = loads + 1 end
    local env = {
        Polestar = host, SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(), type = type, tonumber = tonumber, assert = assert,
        pcall = pcall, ipairs = ipairs, next = next, table = table,
        GetLocale = function() return locale end,
        print = function(line) printed[#printed + 1] = line end,
    }
    env._G = env
    local ns = {}
    for file in io.lines(folder .. addon .. suffix .. ".toc") do
        if file:match("%.lua$") then
            setfenv(assert(loadfile(folder .. file)), env)(addon, ns)
        end
    end
    assert(calls == 0 and loads == 0 and #printed == 0)
    assert(env.SLASH_POLESTARCOMPANIONCHOICE1 == "/pcchoice")
    local command = assert(env.SlashCmdList.POLESTARCOMPANIONCHOICE)
    local function check(input, expected, reads)
        calls, printed = 0, {}
        command(input)
        local result = table.concat(printed, "\n")
        assert(result:find(expected, 1, true), tostring(input) .. " -> " .. result)
        assert(calls == reads and loads == 0, "unexpected access for " .. tostring(input))
        return result
    end

    if language == "deDE" then
        assert(not host.Names.Ready())
        check("555", "Choice unknown", 0)
        -- Simulate Polestar resolving the language pack on its own, outside the command.
        host.Names.Cached("quest", 555)
        assert(loads == 1 and host.Names.Ready())
        loads = 0
    end
    for _, bad in ipairs({ "", "0", "555 555", "555 0", "555 7321 282", "1.5", "-555",
                           "0x22b", "5e2", "555+", "2147483648", ("5"):rep(33), false }) do
        check(bad, "Use /pcchoice", 0)
    end
    check("555", "Quest 555 may be mutually exclusive with 7321", 2)
    check(" 7321  555 ", "mutually exclusive with 555. Choose before accepting.", 2)
    check("282", "Quest 282 may close if you accept any of these quests — 287. No reverse closure listed.", 2)
    check("287", "compare it with another quest using /pcchoice 287 <ID>", 1)
    local oneWay = check("287 282", "Quest 282 may close", 2)
    assert(not oneWay:find("mutually exclusive"))
    check("533 535", "Check quest 535 before turning in 533", 2)
    check("535", "The Codex lists 533 as required in your log.", 1)
    check("2842 2841", "Check quest 2842 before turning in 2841", 2)
    local neither = check("555 282", "No matching choice", 2)
    assert(neither:find("Other risks unknown") and not neither:find("7321"))
    local original = get(235)
    local mixed = check("235", "mutually exclusive with 742, 6382.", 4)
    assert(mixed:find("— 6383. No reverse closure listed.", 1, true))
    assert(table.concat(original.closedBy, ",") == "6383,742,6382")
    check("2955", "Choice unknown", 1)
    if arg[2] then
        -- Independent Phase 05 decoder supplies numeric expectations only.
        local count = 0
        for line in io.lines(arg[2] .. "/expected.tsv") do
            local id, reads, both, one, held = line:match("^(%d+)\t(%d+)\t([^\t]*)\t([^\t]*)\t(%d*)$")
            local result = check(id, "Other risks unknown", tonumber(reads))
            assert((result:match("mutually exclusive with ([%d, ]+)%.") or "") == both, id)
            assert((result:match("these quests — ([%d, ]+)%.") or "") == one, id)
            assert((result:match("lists (%d+) as required") or "") == held, id)
            count = count + 1
        end
        assert(count == 6197)
    end
    locale = "deDE"
    check("555", "gegenseitig ausschließen", 2)
    check("287 282", "Quest 282 kann", 2)
    check("2841 2842", "2841 im Questlog", 2)
    check("2955", "Entscheidung unklar", 1)
    if arg[2] then
        check("99326", "Weitere Risiken unbekannt", 13)
        return
    end

    env.GetLocale = function() error("unknown locale") end
    env.Polestar = nil
    check("555", "Choice unknown", 0)
    env.Polestar = host
    local function incompatible(object, key, value)
        local originalValue = object[key]
        object[key] = value
        check("555", "Choice unknown", 0)
        object[key] = originalValue
    end
    incompatible(host, "version", "0.5.2")
    incompatible(host, "Names", { Ready = function() return false end })
    incompatible(host.API, "version", 2)
    incompatible(host, "Codex", nil)
    incompatible(codex, "IsLoaded", function() return false end)
    incompatible(codex, "Meta", function() error("unavailable") end)
    incompatible(codex, "Quest", nil)
    local meta = codex.Meta()
    incompatible(meta, "schema", 2)
    incompatible(meta, "build", "1.60.1.70790")
    incompatible(meta, "builtAt", nil)
    incompatible(meta, "localExtras", true)
    incompatible(meta.counts, "quest", 0)
    local q = get(555)
    for _, malformed in ipairs({ { 555 }, { 7321, 7321 }, { [2] = 7321 }, { [13] = 7321 },
                                 { -1 }, { "7321" }, { 0.5 }, {}, false }) do
        q.closedBy = malformed
        check("555", "Choice unknown", 1)
    end
    q.closedBy = { 7321 }
    q.activePre = { 555 }
    check("555", "Choice unknown", 1)
    q.activePre, q.parent = nil, -1
    check("555", "Choice unknown", 1)
    q.parent = nil
    local other = get(7321)
    other.objectives = nil
    check("555", "Choice unknown", 2)
    other.objectives, other.id = {}, 555
    check("555", "Choice unknown", 2)
    codex.Quest = function() error("do not expose this") end
    assert(not check("555", "Choice unknown", 0):find("do not expose"))
    assert(loads == 0)
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    exercise(suffix, "enUS")
    if arg[2] then exercise(suffix, "deDE") end
end
print("Choice checks passed on both manifests (" .. (arg[2] and "Polestar 0.5.1 reader" or "mocks") .. ").")

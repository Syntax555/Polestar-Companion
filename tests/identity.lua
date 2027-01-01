-- Load each packaged manifest in isolated mock sessions. The v2 structure
-- matches Phase 35. All character values, observations and times are synthetic.
local fixture = dofile("tests/fixtures/character.lua")
local owner = "private-player"
local function prior()
    return {
        version = 2, owner = owner,
        turnedIn = { [27] = 1700000001 }, completedAt = { [90] = 1700000002 },
        bank = { [733] = { count = 4, at = 1700000003 } },
        settings = { version = 1, budget = 120, ah = true, pvp = "defer", group = "defer",
            scope = 1429, stability = "steady", performance = "low",
            destination = { kind = "travel", map = 1429, x = 0.3, y = 0.8 } },
    }
end

local function same(actual, expected)
    if type(expected) ~= "table" then return assert(actual == expected) end
    for k, v in pairs(expected) do same(actual[k], v) end
    for k in pairs(actual) do assert(expected[k] ~= nil, k) end
end

local commands = {
    POLESTARCOMPANION = "/pcstatus", POLESTARCOMPANIONCHOICE = "/pcchoice",
    POLESTARCOMPANIONDASH = "/pcdash", POLESTARCOMPANIONDIAG = "/pcdiag",
    POLESTARCOMPANIONGUIDE = "/pcguide", POLESTARCOMPANIONLEDGER = "/pcledger",
    POLESTARCOMPANIONMATERIALS = "/pcmaterials", POLESTARCOMPANIONSETTINGS = "/pcsettings",
    POLESTARCOMPANIONSPIKE = "/pcspike",
}

local function bindings(env)
    local seen = {}
    for key, command in pairs(commands) do
        assert(env["SLASH_" .. key .. "1"] == command and type(env.SlashCmdList[key]) == "function")
    end
    for key in pairs(env.SlashCmdList) do assert(commands[key], key) end
    for key, command in pairs(env) do
        local id = key:match("^SLASH_(.+)1$")
        if key:match("^SLASH_") then
            assert(commands[id] == command and not seen[command:lower()], key)
            seen[command:lower()] = true
        end
    end
end

local function upgrade(suffix, db, locale)
    local c, f, env, ledger, ns = fixture(suffix, db)
    f.locale = locale
    f:login()
    bindings(env)
    env.SlashCmdList.POLESTARCOMPANION("")
    assert(f.captures[1]:find("Polestar Companion", 1, true))
    assert(f.captures[1]:find(locale == "deDE" and "Questabdeckung unbekannt" or "Quest coverage unknown"))
    assert(c.Read("identity").storage == "ready" and ns.Settings.Status() == "ready")
    for k, v in pairs(prior().settings) do same(ns.Settings.Get(k), v) end
    assert(ledger.Lookup(27).ever and ledger.Lookup(90).ever)
    assert(c.Read("quest", 27).turnedInAt == db.turnedIn[27])
    assert(c.Read("quest", 90).completedAt == db.completedAt[90])
    local sample = c.Read("bank", 733)
    assert(sample.state == "stale" and sample.at == db.bank[733].at and sample.count == db.bank[733].count)
    f:fire("PLAYER_LOGOUT")
    assert(env.PolestarCompanionCharDB == db and env.PolestarCompletionistCharDB == nil)
    same(db, prior())
end

local function refused(suffix, reason, corrupt, settings)
    local db, expected = prior(), prior()
    corrupt(db)
    corrupt(expected)
    local c, f, env, _, ns = fixture(suffix, db)
    f:login()
    assert(c.Read("identity").storage == reason and ns.Settings.Status() == (settings or "offline"))
    env.SlashCmdList.POLESTARCOMPANIONSETTINGS("budget 0")
    if settings == "future" then env.SlashCmdList.POLESTARCOMPANIONSETTINGS("reset") end
    if reason ~= "ready" then f:fire("QUEST_TURNED_IN", 298, 0, 0) end
    f:fire("PLAYER_LOGOUT")
    assert(env.PolestarCompanionCharDB == db)
    same(db, expected)
end

local function contested(suffix, change)
    local ns, db = {}, prior()
    local env = setmetatable({
        SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(),
        PolestarCompanionCharDB = db, IsLoggedIn = function() return true end,
        GetLocale = function() return "deDE" end,
    }, { __index = _G })
    env._G = env
    env.print = function(msg) env.warning = msg end
    env.CreateFrame = function() env.created = true end
    change(env)
    local old = env.SlashCmdList.POLESTARCOMPLETIONIST
    for file in io.lines(arg[1] .. "/PolestarCompanion" .. suffix .. ".toc") do
        if file:match("%.lua$") then
            setfenv(assert(loadfile(arg[1] .. "/" .. file)), env)(env.loaderName or "PolestarCompanion", ns)
        end
    end
    assert(ns.blocked and env.warning:find("Polestar Companion pausiert", 1, true))
    for key in pairs(commands) do assert(not env.SlashCmdList[key] and not env["SLASH_" .. key .. "1"]) end
    assert(env.SlashCmdList.POLESTARCOMPLETIONIST == old and not env.created)
    same(db, prior())
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    contested(suffix, function(e) e.C_AddOns = nil end)
    contested(suffix, function(e) e.C_AddOns.DoesAddOnExist = function() return true end end)
    contested(suffix, function(e) e.C_AddOns.DoesAddOnExist = function() error("unknown") end end)
    contested(suffix, function(e) e.C_AddOns.IsAddOnLoaded = function() return true, false end end)
    contested(suffix, function(e) e.C_AddOns.IsAddOnLoaded = function() return false, true end end)
    contested(suffix, function(e) e.C_AddOns.IsAddOnLoaded = function() return false end end)
    contested(suffix, function(e) e.issecretvalue = function() return true end end)
    contested(suffix, function(e) e.PolestarCompletionistCharDB = prior() end)
    contested(suffix, function(e) e.SlashCmdList.POLESTARCOMPLETIONIST = function() end end)
    contested(suffix, function(e) e.loaderName = "OtherFolder" end)
    local _, session, player, _, runtime = fixture(suffix, prior())
    session:login()
    player.C_AddOns.DoesAddOnExist = function() return true end
    player.SlashCmdList.POLESTARCOMPANIONSETTINGS("budget 0")
    player.C_AddOns = dofile("tests/fixtures/loader.lua")()
    player.SlashCmdList.POLESTARCOMPANIONSETTINGS("reset")
    session:fire("QUEST_TURNED_IN", 298, 0, 0)
    assert(runtime.blocked)
    same(player.PolestarCompanionCharDB, prior())
    local db = prior()
    upgrade(suffix, db, "enUS")
    upgrade(suffix, db, "deDE")
    upgrade(suffix, db, "frFR")
    local _, f, env, ledger, ns = fixture(suffix, nil, "private-alt")
    f:login()
    local fresh = env.PolestarCompanionCharDB
    assert(fresh.version == 2 and fresh.owner == f.guid and not next(fresh.bank))
    assert(not ledger.Lookup(27).ever and not ledger.Lookup(90).ever and not ns.Settings.Get("ah"))
    assert(fresh.settings.version == 1 and ns.Settings.Get("budget") == "wallet")

    -- The older v1 bank input was a migration fixture only.
    local v1 = { version = 1, owner = owner, bankAt = 1700000003, bank = { [733] = 4 } }
    local _, legacy, old = fixture(suffix, v1)
    legacy:login()
    local migrated = old.PolestarCompanionCharDB
    assert(migrated ~= v1 and migrated.version == 2 and migrated.owner == owner)
    same(migrated.bank, prior().bank)
    same(migrated.settings, fresh.settings)
    refused(suffix, "version", function(v) v.version = 3 end)
    refused(suffix, "owner", function(v) v.owner = "private-alt" end)
    refused(suffix, "invalid", function(v) v.completedAt = false end)
    refused(suffix, "invalid", function(v) v.bank[733].count = -1 end)
    refused(suffix, "ready", function(v) v.settings.ah = 1 end, "corrupt")
    refused(suffix, "ready", function(v) v.settings.version = 2 end, "future")
end
print("PASS: both TOCs, legacy commands, localized reloads, isolated character history and safe refusal (mock)")

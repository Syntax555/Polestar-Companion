-- Offline Lua 5.1 simulation. Load exactly the files listed by each probe TOC.
local addon = "PolestarCompletionistProbe"
local folder = "tools/" .. addon .. "/"
local db = "PolestarCompletionistProbeDB"
local private = "must-never-be-saved"
local secret = {}
local quest = 86752 -- Paired catalog fixture in docs/research/release.md.

local function setup(suffix)
    local frame = { registered = {} }
    function frame:SetScript(name, fn) self[name] = fn end
    function frame:RegisterEvent(name)
        if name == "BANKFRAME_OPENED" then error(private) end
        if name == "TAXIMAP_OPENED" then return false end
        if name ~= "GROUP_LEFT" then self.registered[name] = true end
    end
    function frame:IsEventRegistered(name) return self.registered[name] end
    local env = setmetatable({
        SlashCmdList = {}, CreateFrame = function() return frame end,
        GetLocale = function() return "deDE" end,
        GetBuildInfo = function() return "1.60.1", "70790", private, 16001 end,
        issecretvalue = function(value) return value == secret end,
        C_AddOns = {
            DoesAddOnExist = function(name) assert(name == "PolestarCompletionist") return false end,
            IsAddOnLoaded = function(name) return name == "Polestar", false end,
        },
        WOW_PROJECT_ID = 1, _VERSION = "Lua 5.1",
    }, { __index = _G })
    env._G = env
    env.print = function(msg) env.message = msg end
    local ns = {}
    for file in io.lines(folder .. addon .. suffix .. ".toc") do
        if file:match("%.lua$") then
            local chunk = assert(loadfile(folder .. file))
            setfenv(chunk, env)
            chunk(addon, ns)
        end
    end
    assert(env.SLASH_POLESTARCOMPLETIONISTPROBE1 == "/pcprobe")
    local function run(arg)
        env.SlashCmdList.POLESTARCOMPLETIONISTPROBE(arg or "")
        assert(env.message:find("Polestar Companion Probe | ", 1, true) == 1)
        return env[db]
    end
    return env, frame, run
end

local function count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

local function checkPrivacy(value)
    assert(value ~= secret and value ~= quest)
    if type(value) == "string" then
        assert(not value:find(private, 1, true))
    elseif type(value) == "table" then
        for key, item in pairs(value) do checkPrivacy(key) checkPrivacy(item) end
    end
end

local function exercise(suffix, marker)
    local env, frame, run = setup(suffix)
    local invoked, timer, now = 0, nil, 1
    local function forbidden() invoked = invoked + 1 end
    env.UnitGUID, env.RequestRaidInfo = forbidden, forbidden
    env.UpdateAddOnCPUUsage, env.QueryAuctionItems = forbidden, forbidden
    env.C_QuestLog = {
        GetAllCompletedQuestIDs = function() return { quest } end,
        GetNumQuestLogEntries = function() return 2, 1 end,
        GetInfo = function(index)
            return { isHeader = index == 1, questID = quest, title = private }
        end,
        IsOnQuest = function(id) assert(id == quest) return true end,
        IsQuestFlaggedCompleted = function() return false end,
        GetQuestObjectives = function(id) assert(id == quest) return {} end,
    }
    env.C_Timer = { After = function(delay, cb) assert(delay == 0) timer = cb end }
    env.GetTimePreciseSec = function() return now end
    env.C_Map = { GetBestMapForUnit = function() return secret end, GetPlayerMapPosition = forbidden }
    env.C_SkillInfo = setmetatable({}, { __index = function() error(private) end })
    env.C_Reputation = { GetNumFactions = function() error(private) end }
    env.UnitOnTaxi = false
    env.UnitInRaid = function() return nil end
    env.IsLoggedIn = function() return false end
    frame:OnEvent("ADDON_LOADED", "Other")
    frame:OnEvent("ADDON_LOADED", secret)
    assert(not run())
    frame:OnEvent("ADDON_LOADED", addon, false)
    assert(not env[db] and not run("help"))
    local early = run()
    assert(not early.playerReady and not early.samples.UnitLevel and not timer)
    frame:OnEvent("PLAYER_LOGIN")
    frame:OnEvent("PLAYER_ENTERING_WORLD", true, false)
    frame:OnEvent("PLAYER_ENTERING_WORLD", false, false)
    frame:OnEvent("QUEST_ACCEPTED", quest)
    frame:OnEvent("GROUP_JOINED", nil, private)
    env.C_AddOns.IsAddOnLoaded = function() return true, true end
    env.IsLoggedIn = function() return true end
    local r = run()
    assert(env.message:find("Bericht"))
    assert(r.schema == 1 and r.variant == marker and r.reference == "match")
    assert(r.lua == "Lua 5.1" and r.projectID == 1 and r.locale == "deDE")
    assert(r.polestarAtLoad == "loading" and r.polestarNow == "loaded")
    assert(r.legacyAtLoad.exists == false and r.legacyAtLoad.loadedOrLoading == false and r.legacyAtLoad.loaded == false)
    assert(r.legacyNow.exists == false and r.legacyNow.loadedOrLoading == true and r.legacyNow.loaded == true)
    assert(r.order == "ADDON_LOADED > PLAYER_LOGIN > PLAYER_ENTERING_WORLD")
    assert(r.events.ADDON_LOADED.count == 1 and early.events.PLAYER_LOGIN.count == 0)
    assert(r.events.PLAYER_ENTERING_WORLD.count == 2 and r.events.GROUP_JOINED.arity == 2)
    assert(r.events.QUEST_ACCEPTED.registration == "registered")
    assert(r.events.BANKFRAME_OPENED.registration == "error" and r.events.BANKFRAME_OPENED.count == 0)
    assert(r.events.TAXIMAP_OPENED.registration == "refused" and r.events.GROUP_LEFT.registration == "unknown")
    assert(count(r.symbols) == 95 and count(r.events) == 50)
    assert(r.symbols.UnitOnTaxi == "wrong-type" and r.symbols.GetTime == "missing")
    assert(r.symbols["C_SkillInfo.GetNumSkillLines"] == "unknown")
    assert(r.symbols.QueryAuctionItems == "callable" and invoked == 0)
    assert(r.samples["C_Reputation.GetNumFactions"] == "error")
    assert(r.samples["C_QuestLog.IsQuestFlaggedCompleted"] == "boolean")
    assert(r.samples["C_QuestLog.GetQuestObjectives"] == "table" and r.questCountType == "number")
    assert(r.samples["C_Map.GetBestMapForUnit"] == "restricted" and r.samples.UnitInRaid == "nil")
    assert(r.timer == "pending")
    now = 1.25
    timer()
    assert(r.timer == "fired" and r.delaySeconds == 0.25)
    checkPrivacy(r)
    env.C_AddOns.DoesAddOnExist = function() return secret end
    env.C_AddOns.IsAddOnLoaded = function() error(private) end
    local unavailable = run().legacyNow
    assert(unavailable.exists == "unknown" and unavailable.loadedOrLoading == "unknown" and unavailable.loaded == "unknown")
    for _ = 1, 65536 do frame:OnEvent("QUEST_LOG_UPDATE") end
    assert(r.events.QUEST_LOG_UPDATE.count == 0 and run().events.QUEST_LOG_UPDATE.count == 65535)
    assert(not run("clear"))
    timer()
    assert(not env[db] and invoked == 0)
end

exercise("", "Base")
exercise("_Camelot", "Camelot")

-- Late loading, build drift, absent and restricted metadata, invalid log rows.
local env, frame, run = setup("")
local calls, rows = 0, 0
env.issecretvalue = nil
env.GetLocale = function() return "enUS" end
env.IsLoggedIn = function() return true end
env.UnitLevel = function() calls = calls + 1 end
env.C_AddOns.IsAddOnLoaded = function() return true end
frame:OnEvent("ADDON_LOADED", addon)
local reference = env.GetBuildInfo
env.GetBuildInfo = function() return "1.60.1", "70791", "", 16001 end
local changed = run()
assert(changed.reference == "mismatch" and changed.order == "ADDON_LOADED")
assert(changed.playerReady and changed.polestarNow == "unknown")
assert(changed.legacyNow.loadedOrLoading == true and changed.legacyNow.loaded == "unknown")
assert(env.message:find("Snapshot") and not changed.samples.UnitLevel)
env.GetBuildInfo = function() return "1.60.1", "70790", "", 16000 end
assert(run().reference == "mismatch")
env.GetBuildInfo = function() return private, nil, nil, 16001 end
assert(run().reference == "unknown")
checkPrivacy(env[db])
env.GetBuildInfo = nil
assert(run().reference == "unknown" and calls == 0)
env.GetBuildInfo = reference
env.issecretvalue = function(value) return value == "70790" end
assert(run().reference == "unknown" and not env[db].build and calls == 0)
env.issecretvalue = function(value) return value == secret end
env.C_QuestLog = {
    GetNumQuestLogEntries = function() return 1000, 0 end,
    GetInfo = function() rows = rows + 1 return { isHeader = false, questID = secret } end,
    IsOnQuest = function() error(private) end,
}
env.C_Timer = { After = function() error(private) end }
local final = run()
assert(rows == 32 and calls == 1 and not final.samples["C_QuestLog.IsOnQuest"])
assert(final.timer == "error" and final.reference == "match")
checkPrivacy(final)
print("PASS: both TOCs, lifecycle, event bounds, read guards, drift, privacy and timer isolation (mock)")

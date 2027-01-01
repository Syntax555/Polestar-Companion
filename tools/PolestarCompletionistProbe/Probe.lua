-- Optional development addon. Keep only build metadata, types and bounded counts.
local addon, ns = ...
local events, order = {}, {}
local frame = _G.CreateFrame("Frame")

local function kind(value)
    local guard = _G.issecretvalue
    if guard ~= nil then
        local ok, secret = pcall(guard, value)
        if not ok or secret ~= false then return "restricted" end
    end
    return type(value)
end

local function resolve(path)
    local value = _G
    for key in path:gmatch("[^.]+") do
        value = value[key]
        local t = kind(value)
        if t == "restricted" then return t end
        if t == "nil" then return "missing" end
    end
    if type(value) == "function" then return "callable", value end
    return "wrong-type"
end

local function lookup(path)
    local ok, status, fn = pcall(resolve, path)
    if ok then return status, fn end
    return "unknown"
end

local function call(path, ...)
    local status, fn = lookup(path)
    if not fn then return status end
    local ok, first, second, third, fourth = pcall(fn, ...)
    if not ok then return "error" end
    return kind(first), first, second, third, fourth
end

-- Both results are required to distinguish loading from loaded.
local function polestarState()
    local status, active, loaded = call("C_AddOns.IsAddOnLoaded", "Polestar")
    if status ~= "boolean" or kind(loaded) ~= "boolean" then return "unknown" end
    if loaded then return "loaded" end
    return active and "loading" or "not-loaded"
end

-- Observe the exact old-ID query without attempting to enable or load it.
local function legacyState()
    local name = "PolestarCompletionist"
    local status, exists = call("C_AddOns.DoesAddOnExist", name)
    local result, loading, loaded = call("C_AddOns.IsAddOnLoaded", name)
    local function flag(t, v)
        if t == "boolean" then return v end
        return "unknown"
    end
    return { exists = flag(status, exists), loadedOrLoading = flag(result, loading),
        loaded = flag(kind(loaded), loaded) }
end

local legacyAtLoad = legacyState()

local function register(name)
    local ok, result = pcall(frame.RegisterEvent, frame, name)
    if not ok then return "error" end
    if kind(result) == "boolean" and not result then return "refused" end
    local checked, active = pcall(frame.IsEventRegistered, frame, name)
    if checked and kind(active) == "boolean" then
        return active and "registered" or "refused"
    end
    if kind(result) == "boolean" then return "registered" end
    return "unknown"
end

local polestarAtLoad
frame:SetScript("OnEvent", function(_, name, ...)
    local row = events[name]
    if not row then return end
    if name == "ADDON_LOADED" then
        local owner = ...
        if kind(owner) ~= "string" or owner ~= addon then return end
        if row.count == 0 then polestarAtLoad = polestarState() end
    end
    if row.count == 0 and (name == "ADDON_LOADED" or name == "PLAYER_LOGIN"
            or name == "PLAYER_ENTERING_WORLD") then
        order[#order + 1] = name
    end
    row.count = math.min(row.count + 1, 65535)
    row.arity = select("#", ...)
end)

for _, group in ipairs(ns.targets) do
    for name in group[3]:gmatch("%S+") do
        events[name] = { registration = register(name), count = 0 }
    end
end

local function token(value, pattern)
    if kind(value) == "string" and #value <= 32 and value:match(pattern) then return value end
end

local function integer(value)
    if kind(value) == "number" and value > 0 and value < 2147483648 and value % 1 == 0 then
        return value
    end
end

local function identity(report)
    local status, version, build, _, interface = call("GetBuildInfo")
    report.samples.GetBuildInfo = status
    report.version = token(version, "^%d+%.%d+%.%d+$")
    report.build = token(build, "^%d+$")
    report.interface = integer(interface)
    report.lua = token(_G._VERSION, "^Lua %d+%.%d+$")
    report.projectID = integer(_G.WOW_PROJECT_ID)
    local localeStatus, locale = call("GetLocale")
    report.samples.GetLocale = localeStatus
    report.locale = token(locale, "^%l%l%u%u$")
    if (report.version and report.version ~= "1.60.1") or (report.build and report.build ~= "70790")
            or (report.interface and report.interface ~= 16001) then
        return "mismatch"
    end
    if report.version and report.build and report.interface then return "match" end
    return "unknown"
end

local function questID(info)
    if kind(info.isHeader) == "boolean" and not info.isHeader then
        return integer(info.questID)
    end
end

local function samplePlayer(report)
    local samples = report.samples
    local function read(path, ...)
        local status, value, second = call(path, ...)
        samples[path] = status
        return value, second
    end
    read("UnitLevel", "player")
    read("C_QuestLog.GetAllCompletedQuestIDs")
    local shown, total = read("C_QuestLog.GetNumQuestLogEntries")
    if samples["C_QuestLog.GetNumQuestLogEntries"] == "number" then
        report.questCountType = kind(total)
    end
    for i = 1, math.min(integer(shown) or 0, 32) do
        local info = read("C_QuestLog.GetInfo", i)
        if kind(info) == "table" then
            local ok, id = pcall(questID, info)
            if ok and id then
                read("C_QuestLog.IsOnQuest", id)
                read("C_QuestLog.IsQuestFlaggedCompleted", id)
                read("C_QuestLog.GetQuestObjectives", id)
                break
            end
        end
    end
    read("C_SkillInfo.GetNumSkillLines")
    read("C_Reputation.GetNumFactions")
    local map = integer(read("C_Map.GetBestMapForUnit", "player"))
    if map then read("C_Map.GetPlayerMapPosition", map, "player") end
    read("UnitOnTaxi", "player")
    read("UnitInParty", "player")
    read("UnitInRaid", "player")
    read("IsInInstance")
    read("debugprofilestop")
    read("C_AddOnProfiler.IsEnabled")

    -- A late callback only owns this snapshot. Never restore a cleared report.
    local status, after = lookup("C_Timer.After")
    report.timer = status
    local start = read("GetTimePreciseSec")
    if after then
        local function fired()
            report.timer = "fired"
            local clock, finish = call("GetTimePreciseSec")
            if clock == "number" and kind(start) == "number" and finish >= start
                    and finish - start < math.huge then
                report.delaySeconds = finish - start
            end
        end
        report.timer = "pending"
        if not pcall(after, 0, fired) then report.timer = "error" end
    end
end

local function capture()
    local report = { schema = 1, variant = ns.variant, symbols = {}, samples = {}, events = {},
                     order = table.concat(order, " > ") }
    for _, group in ipairs(ns.targets) do
        for path in group[2]:gmatch("%S+") do
            report.symbols[path] = lookup(path)
        end
    end
    for name, row in pairs(events) do
        report.events[name] = { registration = row.registration, count = row.count, arity = row.arity }
    end
    report.polestarAtLoad = polestarAtLoad
    report.polestarNow = polestarState()
    report.legacyAtLoad = legacyAtLoad
    report.legacyNow = legacyState()
    report.reference = identity(report)
    local status, loggedIn = call("IsLoggedIn")
    report.samples.IsLoggedIn = status
    report.playerReady = events.PLAYER_LOGIN.count > 0 or (status == "boolean" and loggedIn)
    if report.playerReady and report.reference == "match" then samplePlayer(report) end
    return report
end

_G.SLASH_POLESTARCOMPLETIONISTPROBE1 = "/pcprobe"
_G.SlashCmdList.POLESTARCOMPLETIONISTPROBE = function(message)
    local _, locale = call("GetLocale")
    local de = kind(locale) == "string" and locale == "deDE"
    local function say(en, german) print("Polestar Companion Probe | " .. (de and german or en)) end
    if events.ADDON_LOADED.count == 0 then
        say("Waiting for ADDON_LOADED.", "Warte auf ADDON_LOADED.")
    elseif message == "clear" then
        _G.PolestarCompletionistProbeDB = nil
        say("Report cleared.", "Bericht gelöscht.")
    elseif message == "" then
        local report = capture()
        _G.PolestarCompletionistProbeDB = report
        say("Snapshot taken. Use /reload to save.", "Bericht erstellt. Mit /reload speichern.")
    else
        say("Use /pcprobe or /pcprobe clear.", "Nutze /pcprobe oder /pcprobe clear.")
    end
end

-- Session-only integration test. Only a slash command can open or change a guide.
local _, ns = ...
local kind, chapter = "polestarcompletionist", "spike"
local id, owner = "lookup/" .. kind .. "/" .. chapter, "PolestarCompletionist.Spike"
local session

local messages = {
    enUS = {
        title = "Completionist test", first = "Check this task by hand to test progress.",
        second = "Keep this task open and run /pcspike update.",
        updated = "Verify that the first task stayed checked.", revision = "Progress check • %d",
        note = "Return with /pcspike back.",
        help = "/pcspike open, update, nav <mapID> <x> <y> (0–1), cancel, back",
        unavailable = "Check /pcstatus. This test needs login, the reference build and Polestar v1.",
        select = "Select a normal guide in Polestar first. Lookup and Free Mode are left untouched.",
        inactive = "Select the test guide first.", opened = "Test guide open.",
        replaced = "Revision 2 applied.", current = "Revision 2 already applied.",
        pending = "Polestar is busy. One retry queued.", busy = "Polestar is busy. Retry later.",
        nav = "Navigation API unavailable.", occupied = "Finish or clear the current navigation target first.",
        unknown = "No reliable travel estimate.", target = "Test target set (about %.0f s).",
        unowned = "No test target to cancel.", cancelled = "Test target cancelled.",
        returned = "Returned to the previous guide.", refused = "Polestar refused the request.",
        failed = "Could not confirm the action. Check the guide in Polestar.",
    },
    deDE = {
        title = "Completionist-Test", first = "Hake diese Aufgabe von Hand ab, um den Fortschritt zu testen.",
        second = "Lass diese Aufgabe offen und gib /pcspike update ein.",
        updated = "Prüfe, ob die erste Aufgabe abgehakt blieb.", revision = "Fortschrittsprüfung • %d",
        note = "Mit /pcspike back kehrst du zurück.",
        help = "/pcspike open, update, nav <Karten-ID> <x> <y> (0–1), cancel, back",
        unavailable = "Prüfe /pcstatus. Der Test erfordert Anmeldung, den Referenzbuild und Polestar v1.",
        select = "Wähle zuerst einen normalen Guide in Polestar. Lookup und Freimodus bleiben unverändert.",
        inactive = "Wähle zuerst den Testguide.", opened = "Testguide geöffnet.",
        replaced = "Version 2 übernommen.", current = "Version 2 ist bereits aktiv.",
        pending = "Polestar ist beschäftigt. Ein weiterer Versuch folgt.", busy = "Polestar ist beschäftigt. Versuche es später.",
        nav = "Navigations-API nicht verfügbar.", occupied = "Beende oder lösche zuerst das aktuelle Navigationsziel.",
        unknown = "Keine verlässliche Reisezeitschätzung.", target = "Testziel gesetzt (etwa %.0f s).",
        unowned = "Kein eigenes Testziel vorhanden.", cancelled = "Testziel gelöscht.",
        returned = "Zurück zum vorherigen Guide.", refused = "Polestar hat die Anfrage abgelehnt.",
        failed = "Aktion nicht bestätigt. Prüfe den Guide in Polestar.",
    },
}

-- Polestar retains these tables. Keep goal identities stable and allocate fresh rows every time.
local function steps(text, revision)
    return {
        { title = text.title, goals = { { t = "task", text = text.first } } },
        { title = text.revision:format(revision), goals = {
            { t = "task", text = revision == 1 and text.second or text.updated },
            { t = "note", text = text.note },
        } },
    }
end

-- Observe the active ID even on releases without GetProgressSnapshot. Never infer it from saved data.
local function observe(host)
    if session and session.host == host then return session end
    if type(host.On) ~= "function" or type(host.Off) ~= "function" then return end
    local s = { host = host }
    s.handle = host.On("GUIDE_CHANGED", function(active)
        s.active = type(active) == "string" and active or nil
        if s.active ~= id then s.pending = nil end
    end)
    if not s.handle then return end
    if session then pcall(session.host.Off, session.handle) end
    session = s
    return s
end

local function open(s, text)
    local host, previous = s.host, s.active
    if previous == id and s.revision then return "opened" end
    if not previous or not previous:find("%S") or previous:match("^lookup/") then return "select" end
    if not s.revision then
        if not s.planner then
            host.Lookup.RegisterPlanner(kind, function(key)
                if key ~= chapter then return nil, "unknown" end
                return { title = text.title, steps = steps(text, s.revision or 1) }
            end)
            s.planner = true
        end
        local guide = host.Lookup.BuildGuide(kind, chapter)
        if type(guide) ~= "table" or guide.id ~= id or guide.pack ~= "lookup"
                or type(guide.steps) ~= "table" or #guide.steps ~= 2 then return "refused" end
        if host.RegisterGuide(guide) ~= true then return "refused" end
        s.revision = 1
    end
    if host.Engine.SetGuide(id) ~= true then return "refused" end
    if s.active ~= id then return "failed" end
    s.previous = previous
    return "opened"
end

local command
local function update(s, text, retry)
    if s.revision == 2 then return "current" end
    if s.pending then return "pending" end
    local accepted, why = s.host.API.ReplaceSteps(id, steps(text, 2))
    if accepted == true then
        s.revision = 2
        return "replaced"
    end
    if why ~= "busy" then return "refused" end
    local timer = _G.C_Timer
    if retry or not timer or type(timer.After) ~= "function" then return "busy" end
    local token = {}
    s.pending = token
    local ok = pcall(timer.After, 0, function()
        if session ~= s or s.pending ~= token then return end
        s.pending = nil
        if _G.Polestar == s.host and s.active == id then command("update", true) end
    end)
    if not ok then s.pending = nil return "busy" end
    return "pending"
end

local function navigate(s, api, args, text)
    if type(api.Estimate) ~= "function" or type(api.Navigate) ~= "function"
            or type(api.Cancel) ~= "function" then return "nav" end
    local map, x, y = args:match("^(%d+)%s+([%d.]+)%s+([%d.]+)$")
    map, x, y = tonumber(map), tonumber(x), tonumber(y)
    if not map or map < 1 or map >= 2147483648 or not x or x > 1 or not y or y > 1 then return "help" end
    local seconds, why = api.Estimate(nil, nil, nil, map, x, y)
    if why == "busy" then return "busy" end
    if type(seconds) ~= "number" or not (seconds >= 0 and seconds < math.huge) then return "unknown" end
    if api.Active() ~= false then return "occupied" end
    if api.Navigate(owner, map, x, y, text.title) ~= true then return "refused" end
    s.navigating = true
    return "target", seconds
end

local function run(input, check, text, retry)
    local op, args = input:match("^%s*(%S+)%s*(.-)%s*$")
    if op ~= "nav" and (args ~= "" or
            (op ~= "open" and op ~= "update" and op ~= "cancel" and op ~= "back")) then return "help" end
    if check.client ~= "match" or check.guides ~= "present"
            or type(_G.IsLoggedIn) ~= "function" or _G.IsLoggedIn() ~= true then return "unavailable" end
    local host = _G.Polestar
    local s = observe(host)
    if not s then return "unavailable" end
    local api = host.Nav and host.Nav.API
    if not api or api.version ~= 1 or type(api.Active) ~= "function" then return "nav" end
    local active, who = api.Active()
    if op == "cancel" then
        if not s.navigating or active ~= true or who ~= owner then return "unowned" end
        if type(api.Cancel) ~= "function" then return "nav" end
        if api.Cancel(owner) ~= true then return "refused" end
        s.navigating = nil
        return "cancelled"
    end
    -- GUIDE_CHANGED itself can clear a manual pin. Never guess what an ownerless target is.
    if active ~= false then return "occupied" end
    if op == "open" then return open(s, text) end
    if not s.revision or s.active ~= id then return "inactive" end
    if op == "update" then return update(s, text, retry) end
    if op == "nav" then return navigate(s, api, args, text) end
    if not s.previous then return "select" end
    if host.Engine.SetGuide(s.previous) ~= true then return "refused" end
    if s.active ~= s.previous then return "failed" end
    s.previous = nil
    return "returned"
end

command = function(input, retry)
    local check = ns.Inspect()
    local text = messages[check.locale]
    local ok, key, seconds = pcall(run, input, check, text, retry)
    local message = ok and text[key] or text.failed
    if ok and key == "target" then message = message:format(seconds) end
    print("Polestar Completionist — " .. message)
end

-- OptionalDeps normally lets us observe the login selection. A late host binds on the next command.
if _G.Polestar then
    local check = ns.Inspect()
    if check.client == "match" and check.guides == "present" then pcall(observe, _G.Polestar) end
end
_G.SLASH_POLESTARCOMPLETIONISTSPIKE1 = "/pcspike"
_G.SlashCmdList.POLESTARCOMPLETIONISTSPIKE = function(input) command(input, false) end

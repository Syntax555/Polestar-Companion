-- Local support report. No free text, error strings, character values,
-- raw metadata, saved records, plan contents or outbound messages.
local _, ns = ...
local diag = {}
ns.Diagnostics = diag
local VERSION = "0.22.0-dev"

local messages = {
    enUS = {
        help = "/pcdiag   •   export   •   disable   •   enable   •   repair",
        field = "Read-only diagnostics. Use /pcdiag or /pcdiag export. Player alpha blocked.",
        copy = "Copy with Ctrl+C. Share only this report and steps to reproduce.",
        close = "Close",
        fallback = "Copy window unavailable. Local report follows.",
        failed = "Diagnostics unavailable. Reload the UI and check the addon versions.",
        disabled = "Private readers and material tips off for this session. Native checks remain available.",
        enabled = "Readers enabled. Reopen reviews and opt into tooltips again if needed.",
        repaired = "Storage repaired. Verify history and settings, then reopen reviews.",
        refused = "Repair skipped. Check owner, version and backup. Leave combat before retrying.",
        build = "Check Forever 1.60.1 build 70790 and interface 16001 before using character features.",
        events = "Check failed event registration after login. Reload before trusting cached observations.",
        repair = "Back up SavedVariables first. /pcdiag repair discards damaged sections of a recognized store.",
        preserve = "Storage protected. Check character and file version. Restore a compatible private backup.",
        reset = "Saved preferences are invalid. Use /pcsettings reset to keep history and bank records.",
        restore = "Use /pcdiag enable to restore private readers.",
        packs = "Check Polestar 0.5.1 and its QuestDB, Codex and language packs. Retry after loading.",
        api = "Check guide and navigation API v1. Keep using native controls if unavailable.",
        plan = "Refresh stale reviews. Check restrictions before retrying a refused action.",
        retry = "Retry after login outside combat. If it persists, attach the report and reproduction steps.",
        slow = "For repeated overruns try /pcsettings performance low.",
        reproduce = "Add the command, expected result and actual result. Omit names and saved files.",
    },
    deDE = {
        help = "/pcdiag   •   export   •   disable   •   enable   •   repair",
        field = "Nur Diagnose mit /pcdiag oder /pcdiag export. Spieltest gesperrt.",
        copy = "Mit Strg+C kopieren. Nur Bericht und Schritte zur Reproduktion teilen.",
        close = "Schließen",
        fallback = "Kopierfenster nicht verfügbar. Lokaler Bericht folgt.",
        failed = "Diagnose nicht verfügbar. Oberfläche neu laden und Addon-Versionen prüfen.",
        disabled = "Private Datenzugriffe und Material-Tooltips für diese Sitzung aus. Clientprüfungen bleiben verfügbar.",
        enabled = "Datenzugriffe aktiviert. Prüfungen erneut öffnen und Tooltips bei Bedarf wieder einschalten.",
        repaired = "Speicher repariert. Verlauf und Einstellungen prüfen und Auswertungen erneut öffnen.",
        refused = "Reparatur übersprungen. Charakter, Version und Sicherung prüfen. Außerhalb des Kampfes erneut versuchen.",
        build = "Vor der Nutzung der Charakterfunktionen Forever 1.60.1 Build 70790 und Interface 16001 prüfen.",
        events = "Ereignisregistrierung nach der Anmeldung prüfen. Vor Nutzung gespeicherter Beobachtungen neu laden.",
        repair = "Zuerst SavedVariables sichern. /pcdiag repair verwirft beschädigte Bereiche eines bekannten Formats.",
        preserve = "Speicher geschützt. Charakter und Dateiversion prüfen. Passende private Sicherung wiederherstellen.",
        reset = "Ungültige Einstellungen. /pcsettings reset erhält Verlauf und Bankdaten.",
        restore = "Private Datenzugriffe mit /pcdiag enable wiederherstellen.",
        packs = "Polestar 0.5.1 mit QuestDB, Codex und Sprachpaketen prüfen. Nach dem Laden erneut versuchen.",
        api = "Guide- und Navigations-API v1 prüfen. Bei Ausfall die normalen Spielfunktionen nutzen.",
        plan = "Veraltete Prüfungen aktualisieren. Vor erneutem Versuch Einschränkungen prüfen.",
        retry = "Nach der Anmeldung außerhalb des Kampfes erneut versuchen. Bei Problemen Bericht und Schritte beifügen.",
        slow = "Bei wiederholter Zeitüberschreitung /pcsettings performance low versuchen.",
        reproduce = "Befehl, erwartetes und tatsächliches Ergebnis ergänzen. Namen und gespeicherte Dateien weglassen.",
    },
}

-- A closed vocabulary prevents a new provider from exporting arbitrary text.
local function code(value, allowed)
    if type(value) == "string" and #value <= 24 and value:match("^%a+$")
        and (" " .. allowed .. " "):find(" " .. value .. " ", 1, true) then return value end
    return "unknown"
end

local decision, reason = "notRun", "none"
function diag.Decision(state, why)
    decision = code(state, "feasible held refused")
    reason = code(why, "age protect repeat unlock coverage order noCandidate settings invalidated scope stale changed provider reindex")
end

local explained = "none"
function diag.Explained(why)
    -- Parameterized ledger gates can contain IDs. Keep only the category.
    local key = type(why) == "string" and why:match("^(%a+)/%d+$") or why
    explained = code(key, "candidate loss keepActive stale choice coverage conflict evidence safety feasibility place guard deferred "
        .. "settings scope pvpDeferred groupDeferred auctionDisabled budget prerequisite eligibility pickup cost "
        .. "unresolved offer log logState flag history recurrence prior level maximum class race faction profession "
        .. "rank reputation all any proxy held closedBy server session specialization spell holiday dispute reset")
end

local timings = {
    dashboard = { slices = 0, overruns = 0, errors = 0 },
    materials = { slices = 0, overruns = 0, errors = 0 },
}
local function stamp()
    local t = _G.debugprofilestop()
    if _G.issecretvalue and _G.issecretvalue(t) ~= false then return end
    if type(t) == "number" and t >= 0 and t < math.huge then return t end
end

-- Preserve the existing failure boundary. A broken profiler cannot cause a
-- retry or leak the exception from the work being measured.
function diag.Measure(key, fn, ...)
    local row = timings[key]
    local first, start = pcall(stamp)
    local ok = pcall(fn, ...)
    local last, finish = pcall(stamp)
    row.slices = row.slices + 1
    if not ok then row.errors = row.errors + 1 end
    if first and last and start and finish and finish >= start then
        local elapsed = finish - start
        if not row.peakMs or elapsed > row.peakMs then row.peakMs = elapsed end
        if elapsed > ns.Settings.Limits() then row.overruns = row.overruns + 1 end
    end
    return ok
end

local function count(n)
    if type(n) == "number" and n >= 0 and n <= 2147483647 and n % 1 == 0 then return ("%d"):format(n) end
    return "?"
end
local function timing(row)
    local peak = row.peakMs
    local ms = type(peak) == "number" and peak >= 0 and peak < 1000000 and ("%.3f"):format(peak) or "?"
    return ("slices=%s peakMs=%s over=%s"):format(count(row.slices), ms, count(row.overruns))
end

local function hostVersion()
    local h = _G.Polestar
    if h == nil then return "missing" end
    if type(h) ~= "table" or type(h.version) ~= "string" then return "unknown" end
    return h.version == "0.5.1" and "0.5.1" or "different"
end

local api = "missing incomplete unsupported present"
local data = "ready disabled unloaded loading missing incompatible"
local states = "stopped idle scheduled combat combatUnknown clockUnknown workerError incomplete invalidAction "
    .. "blockedAction unknownAction frameUnknown eventsUnknown cancelled superseded stale held delivering"
local refusals = "shape offline evidence stale inputs invalid time unreadable unavailable loss logFull logCap logScope "
    .. "active removed disabled eligibility notActive failed notReady conflict target objective objectiveType finished "
    .. "inTransit groupReady groupSize rank recipe profession stock items stack slots bagsFull budget money price deadline "
    .. "manual dead invite transport scope groupDeferred timer seasonal starter escort summon sighting pvpDeferred pvp reputation"

local function probe(fn)
    local ok, a, b = pcall(fn)
    if ok then return a, b end
end
local function report(t)
    local info = probe(ns.Inspect) or {}
    local client = code(info.client, "match different")
    local build = type(info.build) == "string" and info.build:match("^%d%d%d%d%d%d?$") or "?"
    local interface = type(info.interface) == "number" and info.interface < 1000000 and count(info.interface) or "?"
    local guides, nav = code(info.guides, api), code(info.estimates, api)
    local field = ns.FieldReadOnly
    local lines = {
        ("Polestar Companion %s  report=1  phase=37B  locale=%s"):format(VERSION, code(info.locale, "enUS deDE")),
        "alpha=blocked field=" .. (field and "yes variant=" .. code(field, "standard Camelot") or "no"),
        ("client=%s build=%s interface=%s target=1.60.1/70790/16001"):format(client, build, interface),
        ("Polestar=%s targetPack=0.5.1"):format(probe(hostVersion) or "unknown"),
        ("guideV1=%s estimateV1=%s readers=%s"):format(guides, nav, ns.PrivateDisabled and "off" or "on"),
    }
    -- The diagnostic-only archive contains no character, UI, scheduler or
    -- guide modules. Never call private pack methods on a client mismatch.
    if field then
        local db, codex = "skipped", "skipped"
        if client == "match" then
            db, codex = code(probe(ns.QuestData.Status), data), code(probe(ns.CodexStatus), data)
        end
        lines[#lines + 1] = ("QuestDB=%s Codex=%s"):format(db, codex)
        lines[#lines + 1] = "storage=omitted scheduler=omitted"
        if client ~= "match" then lines[#lines + 1] = t.build end
        lines[#lines + 1] = t.field
        return lines
    end
    local db = code(probe(ns.QuestData.Status), data)
    local status, sources = probe(ns.CodexStatus)
    local codex = code(status, data)
    local features = probe(ns.QuestData.Features) or {}
    local function feature(v) return v == true and "yes" or v == false and "no" or "?" end
    local absent, errors = probe(ns.QuestData.Gaps)
    local storage, events = probe(ns.Character.Status)
    storage = code(storage, "ready unavailable invalid unsupported owner version")
    events = code(events, "ready partial unavailable")
    local settings = code(probe(ns.Settings.Status), "ready offline corrupt future")
    local s = probe(ns.Scheduler.Status) or {}
    local state = code(s.state, states)
    local refusal = s.refusal == nil and "none" or code(s.refusal, refusals)
    local details = {
        ("QuestDB=%s Codex=%s"):format(db, codex),
        ("catalog=%s itemIndex=%s tips=%s sources=%s"):format(feature(features.catalog), feature(features.items),
            feature(features.tips), feature(sources)),
        ("lookupMiss=%s lookupError=%s pinnedGap=396/6593"):format(count(absent), count(errors)),
        ("events=%s storage=%s settings=%s"):format(events, storage, settings),
        ("lastReview=%s reason=%s scheduler=%s refusal=%s"):format(decision, reason, state, refusal),
        ("lastExplain=%s queue=%s steps=%s %s"):format(explained, count(s.count), count(s.totalSteps), timing(s)),
    }
    for _, line in ipairs(details) do lines[#lines + 1] = line end
    for _, key in ipairs({ "dashboard", "materials" }) do
        local r = timings[key]
        lines[#lines + 1] = ("%s %s errors=%s"):format(key, timing(r), count(r.errors))
    end
    local hint
    if client ~= "match" then hint = t.build
    elseif storage == "invalid" then hint = t.repair
    elseif storage == "owner" or storage == "version" or storage == "unsupported" or settings == "future" then hint = t.preserve
    elseif settings == "corrupt" then hint = t.reset
    elseif ns.PrivateDisabled then hint = t.restore
    elseif events ~= "ready" then hint = t.events
    elseif refusal ~= "none" or decision == "refused" or decision == "held" then hint = t.plan
    elseif state ~= "stopped" and state ~= "idle" and state ~= "scheduled" then hint = t.retry
    elseif db ~= "ready" or codex ~= "ready" or not features.catalog or not features.items
        or not features.tips or not sources then hint = t.packs
    elseif guides ~= "present" or nav ~= "present" then hint = t.api
    elseif timings.dashboard.overruns + timings.materials.overruns > 0 then hint = t.slow
    else hint = t.retry end
    lines[#lines + 1] = hint
    lines[#lines + 1] = t.reproduce
    return lines
end

-- A single lazy, local copy surface. If unavailable, the exact same
-- sanitized lines can still be read in chat. Never accept report edits.
local panel
local function create(t)
    local frame = _G.CreateFrame("Frame", nil, _G.UIParent)
    frame:Hide()
    frame:SetSize(650, 348)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(frame)
    bg:SetColorTexture(0.035, 0.05, 0.075, 0.99)
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
    title:SetText(t.copy)
    local close = _G.CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    close:SetSize(100, 24)
    close:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 12)
    close:SetText(t.close)
    close:SetScript("OnClick", function() frame:Hide() end)
    local box = _G.CreateFrame("EditBox", nil, frame)
    box:SetSize(614, 256)
    box:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -44)
    box:SetFontObject(_G.GameFontHighlight)
    box:SetAutoFocus(false)
    box:SetMultiLine(true)
    local view = { frame = frame, box = box }
    box:SetScript("OnEscapePressed", function() frame:Hide() end)
    box:SetScript("OnTextChanged", function(self, edited)
        if edited then self:SetText(view.text) self:HighlightText() end
    end)
    frame:SetScript("OnHide", function() box:ClearFocus() end)
    return view
end

local function show(t, lines)
    if ns.ClientBuild() ~= "match" then return false end
    local combat = _G.UnitAffectingCombat("player")
    if _G.issecretvalue and _G.issecretvalue(combat) ~= false then return false end
    if combat ~= false then return false end
    panel = panel or create(t)
    panel.text = table.concat(lines, "\n")
    panel.box:SetText(panel.text)
    panel.frame:Show()
    panel.box:SetFocus()
    panel.box:HighlightText()
    return true
end

local function run(input, t)
    if type(input) == "string" then input = input:match("^%s*(.-)%s*$") end
    if ns.FieldReadOnly and input ~= "" and input ~= "export" then return print(t.field) end
    if input == "disable" or input == "enable" then
        local off = input == "disable"
        if off ~= (ns.PrivateDisabled == true) then
            ns.PrivateDisabled = off
            if off and ns.Alpha then ns.Alpha.Reset("disabled") end
            ns.Scheduler.Stop()
            ns.Character.InvalidateReviews()
            ns.Future.Stop()
            pcall(ns.CloseDashboard)
        end
        return print(off and t.disabled or t.enabled)
    elseif input == "repair" then
        local ok, repaired = pcall(ns.Character.Repair)
        return print(ok and repaired and t.repaired or t.refused)
    elseif input ~= "" and input ~= "export" then return print(t.help) end
    local lines = report(t)
    if input == "export" then
        local ok, opened = pcall(show, t, lines)
        if ok and opened then return end
        if panel then pcall(panel.frame.Hide, panel.frame) end
        print(t.fallback)
    end
    for _, line in ipairs(lines) do print(line) end
    if input == "" and not ns.FieldReadOnly then print(t.help) end
end

ns.Bind("DIAG", "/pcdiag", function(input)
    local t = messages[ns.Locale()]
    if not pcall(run, input, t) then print(t.failed) end
end)

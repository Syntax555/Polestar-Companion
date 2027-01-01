-- One click surface. No new listeners, host hooks, automatic selection or polling.
local _, ns = ...
local controls = {}
ns.Controls = controls

-- Keep text lazy on clients where the category is never opened.
local function labels(de)
    if de then return {
        title = "Polestar Companion  •  Completionist", close = "Schließen",
        Start = "Starten", Follow = "Folgen", Pause = "Pausieren", Resume = "Fortsetzen",
        Stop = "Stoppen", Return = "Zurück", options = "Einstellungen", dashboard = "Übersicht",
        hint = "Starten öffnet den Guide. Folgen gilt nur hier und bis zum Sitzungsende. Fortsetzen prüft erneut. Zurück öffnet den vorherigen Guide.",
        next = "Nächster Schritt", stale = "Veraltet. Bitte erneut prüfen.",
        rows = "%d verfügbar   •   %d zurückgestellt",
        state = { off = "Aus", starting = "Prüfung läuft", ready = "Bereit", following = "Folgen aktiv",
            paused = "Pausiert", stopped = "Gestoppt", held = "Wartet" },
        action = { accept = "Angebot prüfen", kill = "Questziel erledigen", turnIn = "Selbst abgeben", travel = "Zum Ziel reisen" },
        reason = {
            pending = "Live-Start gesperrt. Die Prüfung im Spiel steht noch aus.",
            client = "Spielversion nicht bestätigt.", disabled = "Datenzugriff deaktiviert.",
            owner = "Charakter oder Installation unklar.", reader = "Questdaten nicht bereit.",
            host = "Polestar fehlt oder wird nicht unterstützt.", map = "Standort unbekannt.",
            access = "Zugang nicht bestätigt.", evidence = "Angaben fehlen oder widersprechen sich.",
            combat = "Bitte das Kampfende abwarten.", foreign = "Ein anderer Guide ist aktiv.",
            occupied = "Navigation belegt. Zuerst die aktuelle Route beenden.",
            settings = "Einstellungen geändert oder nicht verfügbar. Erneut öffnen.",
            stale = "Neue Prüfung erforderlich.", provider = "Routenprüfung fehlgeschlagen.",
            noCandidate = "Kein sicherer nächster Schritt.", cost = "Aufwand unbekannt.",
            prerequisite = "Voraussetzung offen.", done = "Prüfung in diesem Bereich abgeschlossen.",
            paused = "Fortsetzen prüft erneut und behält die Wahl für Folgen bei.", select = "Zuerst einen normalen Guide auswählen.",
            chapter = "Kapitel gewechselt. Im Questlog weitermachen.",
            refused = "Polestar hat die Änderung abgelehnt.", failed = "Guide-Wechsel nicht bestätigt.",
            full = "Keine freien Kapitel in dieser Sitzung.", inactive = "Kein eigener Guide aktiv.",
            nav = "Navigation nicht verfügbar.",
            busy = "Polestar ist beschäftigt.", manual = "Diesen Schritt selbst prüfen.",
            coverage = "Offene Quest", protect = "Verlust vermeiden", age = "Lange zurückgestellt", unlock = "Folgequest freischalten",
            unknown = "Keine verlässlichen Angaben.", invalid = "Eingaben prüfen. Nichts gespeichert.",
            saved = "Für diesen Charakter gespeichert.", corrupt = "Ungültige Einstellungen. Standard wählen und speichern.",
            future = "Neuere Einstellungen bleiben unverändert.", offline = "Charakter nicht verfügbar.",
        },
        ah = "Auktionshaus", pvp = "PvP", group = "Gruppe", stability = "Stabilität", performance = "Leistung",
        budget = "Budget in Kupfer", scope = "Karten-ID", destination = "Ziel (Karte x y)",
        info = "Leer lassen für verfügbares Geld, alle Karten oder kein Ziel. Koordinaten von 0 bis 1.",
        save = "Speichern", cancel = "Abbrechen", defaults = "Standard",
    } end
    return {
        title = "Polestar Companion  •  Completionist", close = "Close",
        Start = "Start", Follow = "Follow", Pause = "Pause", Resume = "Resume",
        Stop = "Stop", Return = "Return", options = "Settings", dashboard = "Dashboard",
        hint = "Start opens the guide. Follow updates only this guide for this session. Resume checks again. Return opens your previous guide.",
        next = "Next action", stale = "Out of date. Check again.",
        rows = "%d available   •   %d held",
        state = { off = "Off", starting = "Checking", ready = "Ready", following = "Following",
            paused = "Paused", stopped = "Stopped", held = "On hold" },
        action = { accept = "Review the offer", kill = "Work on the objective", turnIn = "Hand in manually", travel = "Travel to the destination" },
        reason = {
            pending = "Live start is locked pending in-game verification.",
            client = "Client version unverified.", disabled = "Data access disabled.",
            owner = "Character or installation uncertain.", reader = "Quest data unavailable.",
            host = "Polestar missing or unsupported.", map = "Location unknown.",
            access = "Access unconfirmed.", evidence = "Evidence missing or contradictory.",
            combat = "Wait until combat ends.", foreign = "Another guide is active.",
            occupied = "Navigation in use. Finish the current route first.",
            settings = "Settings changed or unavailable. Reopen settings.",
            stale = "A fresh review is needed.", provider = "Route check failed.",
            noCandidate = "No safe next action.", cost = "Cost unknown.",
            prerequisite = "Prerequisite outstanding.", done = "Review complete for this scope.",
            paused = "Resume checks again and keeps your Follow choice.", select = "Select an ordinary guide first.",
            chapter = "Chapter changed. Continue in your quest log.",
            refused = "Polestar refused the change.", failed = "Guide change unconfirmed.",
            full = "No more chapters available this session.", inactive = "No active Companion guide.",
            nav = "Navigation unavailable.",
            busy = "Polestar is busy.", manual = "Check this step manually.",
            coverage = "Outstanding quest", protect = "Prevent loss", age = "Long deferred", unlock = "Unlock a follow-up",
            unknown = "No reliable information.", invalid = "Check the values. Nothing saved.",
            saved = "Saved for this character.", corrupt = "Invalid settings. Select Defaults and save.",
            future = "Newer settings left intact.", offline = "Character unavailable.",
        },
        ah = "Auction House", pvp = "PvP", group = "Group", stability = "Stability", performance = "Performance",
        budget = "Copper budget", scope = "Map ID", destination = "Destination (map x y)",
        info = "Blank uses available funds, all maps or no destination. Coordinates range from 0 to 1.",
        save = "Save", cancel = "Cancel", defaults = "Defaults",
    }
end

local panel, initialized
local function blocked()
    if not ns.Owned() then return "owner" end
    if ns.ClientBuild() ~= "match" then return "client" end
    if _G.IsLoggedIn() ~= true then return "offline" end
    local combat = _G.UnitAffectingCombat("player")
    if (_G.issecretvalue and _G.issecretvalue(combat) ~= false) or combat ~= false then return "combat" end
end

local function line(parent, x, y, width, height, font)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    label:SetSize(width, height)
    label:SetJustifyH("LEFT")
    return label
end

local function button(parent, caption, x, y, width, click)
    local b = _G.CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 26)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    b:SetText(caption)
    b:SetScript("OnClick", function()
        if not b:IsVisible() or not b:IsEnabled() then return end
        local ok = pcall(click)
        if not ok and panel then panel.reason:SetText(panel.t.reason.unknown) end
    end)
    return b
end

local function refresh(why)
    local w = panel
    if not w or not w.frame:IsVisible() then return end
    local t = w.t
    local ok, status = pcall(ns.Alpha.Status)
    if not ok or type(status) ~= "table" then status = { state = "held", reason = "unknown" } end
    local state, action = status.state, t.action[status.kind]
    w.status:SetText(t.state[state] or t.state.held)
    local reason = why or status.reason
    if reason == "selection" then reason = "select" end
    if reason == "changed" then reason = "stale" end
    if reason == "unavailable" then reason = "host" end
    w.reason:SetText(reason and (t.reason[reason] or t.reason.unknown) or "")
    local current = not status.stale and (state == "ready" or state == "following")
    local nextAction = ""
    if current and action then
        local quest = status.quest and ("  •  Quest %d"):format(status.quest) or ""
        nextAction = t.next .. "  •  " .. action .. quest
    elseif status.stale then nextAction = t.stale end
    w.action:SetText(nextAction)
    w.count:SetText(current and status.available and status.held and t.rows:format(status.available, status.held) or "")
    w.Return:SetEnabled(status.canReturn == true)
    w.Follow:SetEnabled(current and not status.follow and state == "ready")
    w.Resume:SetEnabled(state == "paused")
    w.Start:SetEnabled(state == "off" or state == "held" or state == "stopped")
end

function controls.Refresh()
    pcall(refresh)
end

local function press(key)
    -- Revocation stays available even if publishing or saving is unsafe.
    if key ~= "Pause" and key ~= "Stop" then
        local why = blocked()
        if why then return refresh(why) end
    end
    local ok, why = ns.Alpha[key]()
    if ok then refresh() else refresh(why or "unknown") end
end

local function page(parent)
    local child = _G.CreateFrame("Frame", nil, parent)
    child:SetSize(464, 284)
    child:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -76)
    return child
end

local function editor(w)
    local t, pane = w.t, page(w.frame)
    local edit = { pane = pane }
    pane:Hide()
    local function option(key, choices, x, y)
        local b
        local function caption()
            local value = edit.draft[key]
            if key == "ah" then value = value and "on" or "off" end
            b:SetText(t[key] .. "  •  " .. ns.Settings.Caption(value))
        end
        b = button(pane, "", x, y, 208, function()
            for i, value in ipairs(choices) do
                if edit.draft[key] == value then
                    edit.draft[key] = choices[i % #choices + 1]
                    break
                end
            end
            caption()
        end)
        return caption
    end
    local toggles = {
        option("ah", { false, true }, 18, 8),
        option("pvp", { "allow", "defer" }, 238, 8),
        option("group", { "allow", "defer" }, 18, 40),
        option("stability", { "balanced", "steady", "flexible" }, 238, 40),
        option("performance", { "normal", "low" }, 18, 72),
    }
    local function entry(key, y, limit)
        line(pane, 18, y, 176, 22):SetText(t[key])
        local box = _G.CreateFrame("EditBox", nil, pane, "InputBoxTemplate")
        box:SetSize(234, 22)
        box:SetPoint("TOPLEFT", pane, "TOPLEFT", 202, -y)
        box:SetAutoFocus(false)
        box:SetMaxLetters(limit)
        box:SetScript("OnEscapePressed", function() box:ClearFocus() end)
        return box
    end
    local budget, scope, point = entry("budget", 106, 10), entry("scope", 135, 10), entry("destination", 164, 64)
    line(pane, 18, 191, 428, 44):SetText(t.info)
    local save
    function edit.open(reset)
        local value, rev = ns.Settings.Draft(reset)
        local corrupt = not value and rev == "corrupt"
        if corrupt then value, rev = ns.Settings.Draft(true) end
        if not value then return refresh(rev) end
        save:SetEnabled(not corrupt)
        refresh(corrupt and "corrupt" or nil)
        edit.draft, edit.rev = value, rev
        for _, fn in ipairs(toggles) do fn() end
        budget:SetText(value.budget == "wallet" and "" or ("%d"):format(value.budget))
        scope:SetText(value.scope == "world" and "" or ("%d"):format(value.scope))
        local p = value.destination
        edit.point = p and ("%d %.8g %.8g"):format(p.map, p.x, p.y) or ""
        point:SetText(edit.point)
        w.main:Hide()
        pane:Show()
    end
    function edit.close()
        edit.draft, edit.rev = nil, nil
        pane:Hide()
        w.main:Show()
    end
    save = button(pane, t.save, 18, 244, 136, function()
        local gate = blocked()
        if gate then return refresh(gate) end
        local input = point:GetText()
        local ok, why = ns.Settings.Apply(edit.draft, edit.rev, budget:GetText(), scope:GetText(), input ~= edit.point and input)
        if ok then edit.close() refresh("saved") else refresh(why) end
    end)
    button(pane, t.cancel, 164, 244, 136, function() edit.close() refresh() end)
    button(pane, t.defaults, 310, 244, 136, function() edit.open(true) end)
    return edit
end

local function build(frame, standalone)
    local t = labels(ns.Locale() == "deDE")
    local w = { frame = frame, t = t, main = page(frame) }
    line(frame, 18, 6, 428, 25, "GameFontNormalLarge"):SetText(t.title)
    w.status = line(frame, 18, 33, 110, 40, "GameFontNormal")
    w.reason = line(frame, 132, 33, 314, 40)
    w.action = line(w.main, 18, 10, 428, 34, "GameFontNormal")
    w.count = line(w.main, 18, 47, 428, 24)
    line(w.main, 18, 76, 428, 64):SetText(t.hint)
    for i, key in ipairs({ "Start", "Follow", "Resume", "Pause", "Stop", "Return" }) do
        local top = i <= 3
        w[key] = button(top and w.main or frame, t[key], 18 + (i - 1) % 3 * 146,
            top and 154 or 364, 136, function() press(key) end)
    end
    button(w.main, t.options, 18, 204, 136, function()
        local why = blocked()
        if why then return refresh(why) end
        w.editor = w.editor or editor(w)
        w.editor.open(false)
    end)
    button(w.main, t.dashboard, 164, 204, 136, function()
        local why = blocked()
        if why then return refresh(why) end
        if standalone then frame:Hide() end
        ns.ToggleDashboard()
    end)
    if standalone then button(w.main, t.close, 310, 204, 136, function() frame:Hide() end) end
    frame:SetScript("OnHide", function() if w.editor then w.editor.close() end end)
    panel = w
end

local function shown(frame, standalone)
    if not panel then build(frame, standalone) end
    controls.Refresh()
end

local function register()
    local api = _G.Settings
    if type(api) ~= "table" or type(api.RegisterCanvasLayoutCategory) ~= "function"
        or type(api.RegisterAddOnCategory) ~= "function" then return false end
    local canvas = _G.CreateFrame("Frame", nil, _G.UIParent)
    canvas:Hide()
    local accepted
    canvas:SetScript("OnShow", function()
        if accepted then pcall(shown, canvas, false) end
    end)
    local category = api.RegisterCanvasLayoutCategory(canvas, "Polestar Companion")
    if not category or api.RegisterAddOnCategory(category) == false then return false end
    accepted = true
    if canvas:IsVisible() then shown(canvas, false) end
    return true
end

local function install()
    if initialized or not _G.UIParent or not _G.CreateFrame or blocked() then return end
    initialized = true
    local ok, registered = pcall(register)
    if ok and registered then return end
    -- Optional game settings unavailable. Open the same controls on demand
    -- from a single clamped button, independent of Polestar's frames.
    local frame
    local launch = button(_G.UIParent, "Polestar Companion", 8, 166, 174, function()
        if not frame then
            frame = _G.CreateFrame("Frame", nil, _G.UIParent)
            frame:Hide()
            frame:SetSize(464, 406)
            frame:SetPoint("CENTER")
            frame:SetFrameStrata("DIALOG")
            frame:SetClampedToScreen(true)
            frame:EnableMouse(true)
            local bg = frame:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(frame)
            bg:SetColorTexture(0.035, 0.05, 0.075, 0.98)
            frame:SetScript("OnShow", function() shown(frame, true) end)
        end
        if frame:IsShown() then frame:Hide() else frame:Show() end
    end)
    launch:SetClampedToScreen(true)
end

function controls.Login()
    pcall(install)
end

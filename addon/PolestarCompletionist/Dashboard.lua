-- Read-only dashboard. Nothing is constructed, scanned or subscribed at login.
local _, ns = ...
local window
local PAGE = 8

local function labels(de)
    local function l(en, german) return de and german or en end
    return {
        tabs = { l("Zones", "Gebiete"), "Quests", l("Blocked", "Gesperrt"), l("Visits", "Besuche"),
            l("Returns", "Rückkehr"), l("Shopping", "Einkauf"), l("Why?", "Warum?") },
        world = l("World", "Welt"), zone = l("Map", "Karte"), other = l("Unassigned", "Ohne Karte"),
        refresh = l("Refresh", "Aktualisieren"), close = l("Close", "Schließen"),
        scope = l("QuestDB snapshot   •   %d unresolved IDs outside this pack", "QuestDB-Stand   •   %d ungeklärte IDs außerhalb dieses Pakets"),
        scan = l("Checking quests   %d / %d", "Prüfe Quests   %d / %d"),
        missing = l("QuestDB 0.5.1 unavailable. Check /pcstatus.", "QuestDB 0.5.1 fehlt oder ist inkompatibel. Prüfe /pcstatus."),
        retry = l("Check login, build and combat, then refresh.", "Anmeldung, Version und Kampf prüfen, dann aktualisieren."),
        changed = l("Evidence changed. Refresh to check again.", "Daten geändert. Bitte aktualisieren."),
        find = l("Quest ID", "Quest-ID"), absent = l("Quest ID outside this snapshot", "Quest-ID fehlt in diesem Stand"),
        noZone = l("No rows for map %d. Showing all maps.", "Keine Einträge für Karte %d. Alle Karten werden angezeigt."),
        empty = l("No entries in this view", "Keine Einträge in dieser Ansicht"),
        now = l("Now", "Jetzt"), life = l("Lifetime", "Insgesamt"), goals = l("One-time goals", "Einmalige Ziele"),
        counts = l("%d IDs   %d done   %d active   %d open   %d unclear", "%d IDs   %d fertig   %d aktiv   %d offen   %d unklar"),
        history = l("%d credited    %d possible    %d conditional    %d unclear", "%d erfüllt    %d möglich    %d bedingt    %d unklar"),
        zones = l("Choose a map to inspect its quests", "Karte für Questdetails wählen"),
        detail = l("Select a quest for its reasons", "Quest für Begründung auswählen"),
        back = l("All maps", "Alle Karten"), recheck = l("Recheck", "Erneut prüfen"),
        area = l("Area", "Gebiet"), dungeon = l("Dungeon", "Instanz"), item = l("Item", "Gegenstand"),
        missingReport = l("No current review", "Keine aktuelle Prüfung"),
        missingPlan = l("No current recommendation. Select a quest to inspect its gates.",
            "Keine aktuelle Empfehlung. Quest wählen, um Bedingungen zu prüfen."),
        global = l("All maps   •   advisory snapshot", "Alle Karten   •   unverbindlicher Stand"),
        need = l("Log needs   •   verify source", "Logbedarf   •   Quelle prüfen"),
        slot = l("Objective", "Ziel"), shortage = l("%d still needed", "Noch %d benötigt"),
        carried = l("Material plan", "Materialplan"), limited = l("Limited comparison", "Begrenzter Vergleich"),
        cost = l("%d copper", "%d Kupfer"), checked = l("Checked step", "Geprüfter Schritt"),
        waiting = l("No feasible choice", "Keine umsetzbare Wahl"),
        decision = l("Recommendation", "Empfehlung"), unknown = l("Unknown", "Unbekannt"),
        -- Only known codes and numeric keys enter the UI. Never render provider markup.
        ready = l("Ready", "Bereit"), prepare = l("Prepare", "Vorbereiten"), prepared = l("Prepared", "Vorbereitet"),
        nearby = l("Nearby", "In der Nähe"), external = l("Elsewhere", "Andernorts"), later = l("Later", "Später"),
        uncertain = l("Uncertain", "Unklar"), review = l("Review", "Prüfen"), blocked = l("Blocked", "Gesperrt"),
        defer = l("Defer", "Verschieben"), partial = l("Partial", "Teilweise"), opportunity = l("Group opportunity", "Gruppengelegenheit"),
        groupDeferred = l("Group work deferred", "Gruppenaufgaben zurückgestellt"),
        access = l("Access", "Zugang"), safety = l("Safety", "Sicherheit"), groupUnavailable = l("No group", "Keine Gruppe"),
        groupUnknown = l("Group uncertain", "Gruppe unklar"), lockout = l("Lockout", "Sperrzeit"),
        combine = l("Prepare together", "Zusammen vorbereiten"), committed = l("Already committed", "Bereits festgelegt"),
        left = l("Area left", "Gebiet verlassen"), cheaperReturn = l("Return costs less", "Rückkehr günstiger"),
        horizon = l("Time limit", "Zeitgrenze"), capacity = l("Log space", "Logplätze"),
        accepted = l("Accepted", "Angenommen"), revisit = l("Next visit", "Nächster Besuch"),
        evidence = l("Evidence", "Nachweis"), encounter = l("Encounter", "Bosskampf"),
        pickup = l("Pick up", "Annehmen"), chain = l("Quest chain", "Questreihe"), objective = l("Objective", "Ziel"),
        handIn = l("Turn in", "Abgeben"), handoff = l("Follow-up", "Folgequest"), prerequisite = l("Prerequisite", "Voraussetzung"),
        findStarter = l("Find starter", "Startgegenstand suchen"), acceptInside = l("Accept inside", "Drinnen annehmen"),
        reentry = l("Re-entry", "Erneuter Eintritt"), skippedPreparation = l("Preparation skipped", "Vorbereitung übersprungen"),
        availability = l("Availability", "Verfügbarkeit"), quote = l("Cost estimate", "Kostenschätzung"),
        alternative = l("Other plan selected", "Anderer Plan gewählt"), costCheck = l("Check cost", "Kosten prüfen"),
        loss = l("Risk of loss", "Verlustrisiko"), encounterDone = l("Encounter complete", "Boss besiegt"),
        encounterUnknown = l("Encounter unclear", "Bossstatus unklar"), inventory = l("Check bags", "Taschen prüfen"),
        deferredPrerequisite = l("Prerequisite deferred", "Voraussetzung verschoben"),
        checkAfter = l("Check after exit", "Nach Verlassen prüfen"), exterior = l("Outside", "Draußen"),
        itemHeld = l("Starter in bags", "Startgegenstand vorhanden"), resolved = l("Resolved", "Erledigt"),
        excluded = l("Excluded", "Ausgeschlossen"), finished = l("Objective complete", "Ziel erfüllt"),
        vendor = l("Vendor", "Händler"), auction = l("Auction", "Auktion"), trade = l("Trade", "Handel"),
        bank = "Bank", gather = l("Gather", "Sammeln"), drop = l("Loot", "Beute"), craft = l("Craft", "Herstellen"),
        reward = l("Reward", "Belohnung"), feasible = l("Feasible", "Umsetzbar"),
        protect = l("Prevent loss", "Verlust vermeiden"), age = l("Waiting longest", "Lange Wartezeit"),
        order = l("Lower route cost", "Geringere Wegkosten"), unlock = l("Enables follow-up", "Ermöglicht Folgequest"),
        progress = l("Quest coverage", "Questabdeckung"), recurring = l("Repeat visit", "Wiederholung"),
    }
end

local function scope()
    return { quests = {}, blocked = {}, returns = {}, active = 0, completed = 0, open = 0, unclear = 0,
        credited = 0, potential = 0, conditional = 0, unknown = 0, earned = 0, goals = 0 }
end

local function add(list, value) list[#list + 1] = value end

-- Index once per scan. Both scopes point to the same compact evidence.
local ID, ZONE, NOW, GATE, LIFE, WHY, CHOICE, REPEAT = 1, 2, 3, 4, 5, 6, 7, 8
local function index(s, r, entry)
    add(s.quests, entry)
    if r.current == "active" then s.active = s.active + 1
    elseif r.current == "completed" then s.completed = s.completed + 1
    elseif r.current == "unknown" then s.unclear = s.unclear + 1
    elseif r.current == "available" or r.current == "repeatable" or r.canAccept then s.open = s.open + 1
    else add(s.blocked, entry) end
    if r.current == "locked" or r.current == "deferred" or r.reason == "session" then add(s.returns, entry) end
    if r.ever then s.credited = s.credited + 1 end
    if r.lifetime == "potential" or r.lifetime == "conditional" or r.lifetime == "unknown" then
        s[r.lifetime] = s[r.lifetime] + 1
    end
    if r.bucket == "goal" then
        s.goals = s.goals + 1
        if r.ever then s.earned = s.earned + 1 end
    end
end

local function collect(data, id)
    local r = assert(ns.Ledger.Lookup(id))
    assert(r.id == id and r.reason ~= "changed")
    if not data.maps[r.zone] then
        assert(#data.zones < 256)
        data.maps[r.zone] = scope()
        add(data.zones, r.zone)
    end
    local entry = { id, r.zone, r.current, r.reason, r.lifetime, r.lifetimeReason, r.choice, r.repeatable }
    index(data.world, r, entry)
    index(data.maps[r.zone], r, entry)
    if r.current == "active" then
        local q = ns.Character.Read("quest", id)
        if not ns.Character.Current(q) or not q.objectives or q.failed ~= false then
            add(data.needs, { id = id })
        else
            for slot, o in ipairs(q.objectives) do
                if o.type == "item" and not o.finished and o.need > o.have then
                    add(data.needs, { id = id, slot = slot, count = o.need - o.have,
                        item = ns.CodexItem(id, slot, o.need) })
                end
            end
        end
    end
end

local function number(n)
    assert(type(n) == "number" and n >= 0 and n <= 9007199254740991 and n % 1 == 0)
    return ("%d"):format(n)
end

-- Project the scheduler's current, bounded report bundle on demand. No
-- re-ranking, downstream execution, or inferred prices from log deficits.
local function reports(w, page)
    local t, label, rows = w.t, w.label, {}
    local function line(a, b, c)
        assert(#rows < 512)
        add(rows, { a, b, c })
    end
    local function quest(r) return "Quest " .. number(r.quest) end
    local plan, _, current = ns.Scheduler.Plan()
    local serial, at = ns.Character.Stamp()
    local bundle = current and plan.dashboard
    if not bundle or not serial or bundle.serial ~= serial or bundle.at ~= at then bundle = {} end
    local area, dungeon, materials = bundle.area, bundle.dungeon, bundle.materials
    if page == 4 or page == 5 then
        local function visit(name, report, key, status)
            if not report then
                if page == 4 then line(name, t.missingReport) end
                return
            end
            if page == 4 then
                line(name, key, status)
                for _, b in ipairs(report.blockers or {}) do line(t.blocked, label(b.reason)) end
                if report.preparation then line(t.review, t.capacity) end
                if report.warnings then
                    for _, warning in ipairs(report.warnings) do
                        if not warning.quest then line(t.review, label(warning.reason)) end
                    end
                end
                for _, r in ipairs(report.rows) do
                    line(quest(r), label(r.step or r.state), label(r.hold or r.decision or r.reason))
                end
            else
                for _, r in ipairs(report.returns) do
                    local trigger = r.trigger
                    local reason = trigger and label(trigger.kind) or t.unknown
                    if trigger and trigger.key then reason = reason .. " " .. number(trigger.key) end
                    local why = label(r.hold or r.decision or r.reason)
                    if r.recheck then why = why .. "  ·  " .. label(r.recheck) end
                    line(name .. "  " .. quest(r), why, t.recheck .. "  " .. reason)
                end
            end
        end
        local key = area and area.area
        if type(key) ~= "string" or #key > 30 or not key:match("^[%w_./-]+$") then key = "?" end
        visit(t.area, area, key, area and (#area.visit .. "  " .. t.prepared .. "    " .. #area.prepare .. "  " .. t.prepare))
        visit(t.dungeon, dungeon, dungeon and t.zone .. " " .. number(dungeon.map), dungeon and label(dungeon.reason or dungeon.decision))
    elseif page == 6 then
        if materials then
            line(t.carried, label(materials.state), materials.limited and t.limited or nil)
            for _, r in ipairs(materials.state == "feasible" and materials.steps or {}) do
                local method = label(r.kind) .. (r.vendor and " " .. number(r.vendor) or "")
                line(t.item .. " " .. number(r.item), number(r.quantity) .. " × " .. method, t.cost:format(r.copper))
            end
        else
            line(t.carried, t.missingReport)
        end
    elseif page == 7 then
        local global = bundle.planner
        local pick = global and global.selected
        if pick then
            local why = pick.reason == "coverage" and t.progress or pick.reason == "repeat" and t.recurring or label(pick.reason)
            line(t.decision, quest(pick), why)
            if pick.preview then line(t.handoff, quest(pick.preview), w.label("conditional")) end
        elseif global and global.state == "held" then line(t.decision, t.waiting) end
    end
    local action = current and plan.action
    if action and action.state == "feasible" then
        local a = action.request
        if page == 6 and (a.kind == "buy" or a.kind == "craft" or a.kind == "gather") then
            line(t.item .. " " .. number(a.item), number(a.quantity) .. " × " .. label(a.kind == "buy" and "vendor" or a.kind),
                t.cost:format(action.cost.copper))
        elseif page == 7 then
            line(t.checked, a.quest and quest(a) or t.feasible, t.cost:format(action.cost.copper))
        end
    end
    return rows
end

local function summary(t, s)
    local now = t.counts:format(#s.quests, s.completed, s.active, s.open, s.unclear)
    local life = t.history:format(s.credited, s.potential, s.conditional, s.unknown)
    local goals = s.goals > 0 and (s.earned .. "/" .. s.goals) or "?"
    return now, life, t.goals .. "  " .. goals
end

local function mapName(t, zone)
    if not zone then return t.world end
    if zone == 0 then return t.other end
    local ok, name = pcall(function() return _G.C_Map.GetMapInfo(zone).name end)
    if ok and type(name) == "string" and #name <= 60 and not name:find("[|%c]") then return name .. "  " .. zone end
    return t.zone .. " " .. zone
end

local function clear(w, message)
    w.frame:SetScript("OnUpdate", nil)
    w.data, w.job, w.selected = nil, nil, nil
    w.title:SetText("Polestar Completionist")
    w.note:SetText(message)
    w.now:SetText("")
    w.life:SetText("")
    w.page:SetText("")
    w.find:ClearFocus()
    w.find:SetText("")
    w.find:Hide()
    w.findLabel:Hide()
    for _, row in ipairs(w.rows) do row.frame:Hide() row.value = nil end
end

local function current(data)
    return ns.Character.LedgerStamp() == data.serial and data.catalog.current() and ns.CodexSource() == data.codex
end

local function paint(w)
    local d, t, tab = w.data, w.t, w.tab
    if not d then return end
    if not current(d) then return clear(w, t.changed) end
    local global = tab >= 4
    local zone = not global and w.zone or nil
    local s = d.maps[zone] or d.world
    local now, life, goals = summary(t, s)
    w.title:SetText("Polestar Completionist   /   " .. mapName(t, zone))
    w.now:SetText(t.now .. "     " .. now .. "      " .. goals)
    w.life:SetText(t.life .. "     " .. life)
    w.find:Show()
    w.findLabel:Show()
    for i, button in ipairs(w.tabs) do button:SetText(i == tab and ("|cffffdc80" .. t.tabs[i] .. "|r") or t.tabs[i]) end

    local note = global and t.global or tab == 1 and t.zones or t.detail
    if d.catalog.outside > 0 then note = note .. "     •     " .. t.scope:format(d.catalog.outside) end
    w.note:SetText(note)
    local list = tab == 1 and d.zones or tab == 2 and s.quests or tab == 3 and s.blocked
        or tab == 5 and s.returns or tab == 6 and d.needs or {}
    local extra = {}
    if global then
        local ok, lines = pcall(reports, w, tab)
        extra = ok and lines or { { t.missingReport, t.unknown } }
        if tab == 7 then
            local r = w.selected
            if r then
                add(extra, { "Quest " .. r[ID], t.now .. "   " .. w.label(r[NOW]), w.label(r[GATE]) })
                add(extra, { mapName(t, r[ZONE]), t.life .. "   " .. w.label(r[LIFE]), w.label(r[WHY]) })
                if r[CHOICE] then add(extra, { w.label("choice"), "Quest " .. r[CHOICE] }) end
                if r[REPEAT] then add(extra, { w.label("repeatable") }) end
            end
            if #extra == 0 then w.note:SetText(t.missingPlan) end
        end
    end
    local count = #list + #extra
    local pages = math.max(1, math.ceil(count / PAGE))
    w.pos = math.min(pages, math.max(1, w.pos))
    w.page:SetText(count == 0 and t.empty or ("%d / %d    ·    %d"):format(w.pos, pages, count))
    for i, row in ipairs(w.rows) do
        local n = (w.pos - 1) * PAGE + i
        local r = list[n - #extra]
        local a, b, c
        row.value = nil
        if extra[n] then
            a, b, c = extra[n][1], extra[n][2], extra[n][3]
        elseif r and tab == 1 then
            local m = d.maps[r]
            a, b, c = mapName(t, r), t.now .. "   " .. t.counts:format(#m.quests, m.completed, m.active, m.open, m.unclear),
                t.life .. "   " .. t.history:format(m.credited, m.potential, m.conditional, m.unknown)
            row.value = r
        elseif r then
            if tab == 6 then
                a = "Quest " .. r.id
                b = r.slot and (t.slot .. " " .. r.slot .. "    " .. t.shortage:format(r.count)) or t.unknown
                c = t.need .. (r.item and "   ·   Codex " .. t.item .. " " .. r.item or "")
            else
                a = "Quest " .. r[ID]
                b = w.label(r[NOW]) .. "    ·    " .. w.label(r[GATE])
                c = tab == 5 and t.recheck .. "    " .. w.label(r[GATE]) or
                    t.life .. "   " .. w.label(r[LIFE]) .. "    ·    " .. w.label(r[WHY])
                row.value = r
            end
        end
        if a then
            row.key:SetText(a)
            row.top:SetText(b or "")
            row.bottom:SetText(c or "")
            row.frame:Show()
        else row.frame:Hide() end
    end
end

local function selectTab(w, tab)
    if not w.data then return end
    if tab == 1 then w.zone = nil end
    w.pos, w.tab = 1, tab
    paint(w)
end

-- Binary search the same ordered scope. No additional client or catalog reads.
local function findQuest(w)
    w.find:ClearFocus()
    if not w.data then return end
    local id = tonumber(w.find:GetText())
    local entries = w.data.world.quests
    local low, high = 1, #entries
    while id and low <= high do
        local mid = math.floor((low + high) / 2)
        local entry = entries[mid]
        if id == entry[ID] then
            w.selected, w.zone = entry, entry[ZONE]
            return selectTab(w, 7)
        end
        if id < entry[ID] then high = mid - 1 else low = mid + 1 end
    end
    w.note:SetText(w.t.absent)
end

local function scan(w, job)
    if w.job ~= job then return end
    if not w.frame:IsVisible() then return clear(w, "") end
    if _G.UnitAffectingCombat("player") ~= false then return clear(w, w.t.retry) end
    local target, limit = ns.Settings.Limits()
    local start = _G.debugprofilestop()
    if not job.catalog then
        job.catalog = ns.QuestData.Catalog()
        if not job.catalog then return clear(w, w.t.missing) end
        if _G.debugprofilestop() - start >= target then return end
    end
    local catalog = job.catalog
    if not current(job) then return clear(w, w.t.changed) end
    for _ = 1, math.min(32, limit) do
        local n = #job.world.quests + 1
        collect(job, catalog.at(n))
        if w.job ~= job then return end
        if n == catalog.count then
            table.sort(job.zones)
            w.frame:SetScript("OnUpdate", nil)
            w.job, w.data = nil, job
            local zone = ns.Settings.Get("scope")
            if job.maps[zone] then
                w.zone = zone
                return selectTab(w, 2)
            end
            selectTab(w, 1)
            if w.data and zone ~= "world" then w.note:SetText(w.t.noZone:format(zone)) end
            return
        end
        if _G.debugprofilestop() - start >= target then break end
    end
    w.note:SetText(w.t.scan:format(#job.world.quests, catalog.count))
end

local function refresh(w)
    clear(w, w.t.retry)
    local serial = ns.Character.LedgerStamp()
    if not serial then return end
    local job = { serial = serial, codex = ns.CodexSource(), world = scope(), maps = {}, zones = {}, needs = {} }
    w.job = job
    w.note:SetText(w.t.scan:format(0, 0))
    w.frame:SetScript("OnUpdate", function()
        if not ns.Diagnostics.Measure("dashboard", scan, w, job) and (w.job == job or w.data == job) then clear(w, w.t.missing) end
    end)
end

local function create()
    local locale = ns.Locale()
    local t = labels(locale == "deDE")
    local f = _G.CreateFrame("Frame", nil, _G.UIParent)
    f:Hide()
    local w = { t = t, frame = f, tabs = {}, rows = {} }
    function w.label(code)
        if type(code) ~= "string" then return t.unknown end
        if code == "cost" then return t.costCheck end
        return type(t[code]) == "string" and t[code] or ns.Ledger.Label(locale, code)
    end
    f:SetSize(660, 504)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() f:StartMoving() end)
    f:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    f:SetScript("OnHide", function() clear(w, "") end)
    local function turn(delta)
        if not w.data then return end
        w.pos = w.pos + delta
        paint(w)
    end
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta) turn(delta > 0 and -1 or 1) end)
    local function fill(parent, layer, r, g, b, alpha)
        local bg = parent:CreateTexture(nil, layer)
        bg:SetAllPoints(parent)
        bg:SetColorTexture(r, g, b, alpha)
    end
    local function text(parent, font, x, y, width, height)
        local line = parent:CreateFontString(nil, "OVERLAY", font)
        line:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
        line:SetSize(width, height)
        line:SetJustifyH("LEFT")
        return line
    end
    local function button(caption, x, y, width, click)
        local b = _G.CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(width, 24)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
        b:SetText(caption)
        b:SetScript("OnClick", click)
        return b
    end
    fill(f, "BACKGROUND", 0.035, 0.05, 0.075, 0.98)
    w.title = text(f, "GameFontNormalLarge", 18, 12, 424, 24)
    button(t.refresh, 447, 12, 112, function() refresh(w) end)
    button(t.close, 565, 12, 80, function() f:Hide() end)
    w.now = text(f, "GameFontHighlight", 19, 42, 623, 18)
    w.life = text(f, "GameFontHighlight", 19, 62, 623, 18)
    for i, name in ipairs(t.tabs) do
        w.tabs[i] = button(name, 15 + (i - 1) * 90, 90, 89, function() selectTab(w, i) end)
    end
    w.note = text(f, "GameFontNormalSmall", 19, 117, 623, 24)
    for i = 1, PAGE do
        local b = _G.CreateFrame("Button", nil, f)
        b:SetSize(630, 38)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 15, -144 - (i - 1) * 40)
        fill(b, "BACKGROUND", 0.17, 0.22, 0.29, i % 2 == 0 and 0.32 or 0.52)
        fill(b, "HIGHLIGHT", 0.8, 0.68, 0.32, 0.15)
        local row = { frame = b, key = text(b, "GameFontNormal", 8, 1, 178, 36),
            top = text(b, "GameFontHighlight", 192, 2, 430, 17),
            bottom = text(b, "GameFontHighlightSmall", 192, 19, 430, 17) }
        b:SetScript("OnClick", function()
            if type(row.value) == "number" then w.zone = row.value selectTab(w, 2)
            elseif row.value then w.selected = row.value selectTab(w, 7) end
        end)
        w.rows[i] = row
    end
    button(t.back, 15, 469, 120, function() selectTab(w, 1) end)
    w.page = text(f, "GameFontHighlight", 146, 469, 184, 24)
    w.findLabel = text(f, "GameFontNormalSmall", 338, 469, 64, 24)
    w.findLabel:SetText(t.find)
    local find = _G.CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    w.find = find
    find:SetSize(100, 24)
    find:SetPoint("TOPLEFT", f, "TOPLEFT", 410, -469)
    find:SetAutoFocus(false)
    find:SetNumeric(true)
    find:SetMaxLetters(10)
    find:SetScript("OnEnterPressed", function() findQuest(w) end)
    find:SetScript("OnEscapePressed", function() find:ClearFocus() end)
    button("<", 530, 469, 55, function() turn(-1) end)
    button(">", 590, 469, 55, function() turn(1) end)
    return w
end

function ns.CloseDashboard()
    if window then window.frame:Hide() end
end

_G.SLASH_POLESTARCOMPLETIONISTDASH1 = "/pcdash"
_G.SlashCmdList.POLESTARCOMPLETIONISTDASH = function()
    if window and window.frame:IsShown() then return window.frame:Hide() end
    local ok = pcall(function()
        window = window or create()
        window.frame:Show()
        refresh(window)
    end)
    if not ok then
        if window then window.frame:Hide() end
        print("Polestar Completionist  /pcstatus")
    end
end

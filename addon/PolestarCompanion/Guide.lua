-- Native advisory playback. Only an explicit player request may select a guide.
local _, ns = ...
local guide = {}
ns.Guide = guide
local kind = "polestarcompletionistroute"
local prefix = "lookup/" .. kind .. "/"
local messages = {
    enUS = {
        help = "/pcguide track <quest IDs>, point <mapID> <x> <y> (0–1), destination, open [quest IDs], update, back",
        destination = "Set a destination first with /pcsettings destination <mapID> <x> <y>.",
        unavailable = "Check /pcstatus. Sign in on the reference build with Polestar guide API v1.",
        nav = "Navigation API v1 is unavailable. Check your map manually.",
        occupied = "Finish or clear the current navigation target first.",
        select = "Select a normal guide first. Other Lookup guides and Free Mode stay untouched.",
        inactive = "Open a Completionist guide first.", changed = "The plan changed. Review it and open it again.",
        refused = "Polestar refused the guide. Check the current steps manually.",
        failed = "Could not confirm the change. Check the active guide in Polestar.",
        busy = "Polestar is busy. Try again later.", pending = "Polestar is busy. One retry queued.",
        opened = "Guide open.", updated = "Guide updated.", same = "Guide already current.",
        back = "Returned to the previous guide.", full = "Session limit reached. Use the quest log or reload.",
        log = "Check the quest IDs in your active log. No partial list was sent.",
        stale = "No current checked action. Use /pcguide track with active quest IDs or check the log manually.",
        paused = "Wait until out of combat and able to resume. Check the quest log manually.",
        title = "Polestar Companion • Completionist", objective = "Quest %d • Objective %d", quest = "Quest %d",
        travel = "Map %d (%.2f, %.2f)",
        wait = "Wait %.8g seconds and recheck.", npc = "NPC %d", object = "Object %d", item = "Item %d",
        manual = "Manual step", check = "Recheck the quest log before acting. A tick records only your checklist.",
        accept = "Check the offer and prerequisites for quest %d before accepting it yourself.",
        timer = "Confirm the route, supplies and time for hand-in before starting (%d s).",
        turnIn = "Review quest %d and choose any reward before handing it in yourself.",
        interact = "Check quest %d, objective %d, then interact with NPC %d yourself.",
        useItem = "Check quest %d, objective %d, before using item %d yourself.",
        buy = "Check stock and price at vendor %d before buying %d × item %d yourself.",
        gather = "Gather %d × item %d at node %d with skill %d. Check your profession first.",
        craft = "Check reagents, then craft %d × item %d with recipe %d yourself.",
        group = "Arrange a group of %d players yourself. Confirm everyone is ready.",
        defer = "Leave quest %d pending. Check /pcledger %d before continuing.",
    },
    deDE = {
        help = "/pcguide track <Quest-IDs>, point <Karten-ID> <x> <y> (0–1), destination, open [Quest-IDs], update, back",
        destination = "Setze zuerst ein Ziel mit /pcsettings destination <Karten-ID> <x> <y>.",
        unavailable = "Prüfe /pcstatus. Melde dich mit dem Referenzbuild und Polestar-Guide-API v1 an.",
        nav = "Navigations-API v1 fehlt. Prüfe die Karte selbst.",
        occupied = "Beende oder lösche zuerst das aktuelle Navigationsziel.",
        select = "Wähle zuerst einen normalen Guide. Andere Suchguides und der Freimodus bleiben unverändert.",
        inactive = "Öffne zuerst einen Completionist-Guide.", changed = "Der Plan hat sich geändert. Prüfe und öffne ihn erneut.",
        refused = "Polestar hat den Guide abgelehnt. Prüfe die aktuellen Schritte selbst.",
        failed = "Änderung nicht bestätigt. Prüfe den aktiven Guide in Polestar.",
        busy = "Polestar ist beschäftigt. Versuche es später erneut.", pending = "Ein weiterer Versuch folgt.",
        opened = "Guide geöffnet.", updated = "Guide aktualisiert.", same = "Guide bereits aktuell.",
        back = "Zum vorherigen Guide zurückgekehrt.", full = "Sitzungslimit erreicht. Nutze das Questlog oder lade die UI neu.",
        log = "Prüfe die Quest-IDs im aktiven Questlog. Es wurde keine Teilliste gesendet.",
        stale = "Keine aktuelle geprüfte Aktion. Nutze /pcguide track mit aktiven Quest-IDs oder prüfe das Questlog selbst.",
        paused = "Warte bis zum Kampfende und prüfe das Questlog, bevor du fortfährst.",
        title = "Polestar Companion • Completionist", objective = "Quest %d • Ziel %d", quest = "Quest %d",
        travel = "Karte %d (%.2f, %.2f)",
        wait = "Warte %.8g Sekunden und prüfe erneut.", npc = "NSC %d", object = "Objekt %d", item = "Gegenstand %d",
        manual = "Manueller Schritt", check = "Prüfe zuerst das Questlog. Ein Häkchen gilt nur für die Checkliste.",
        accept = "Prüfe Angebot und Voraussetzungen für Quest %d vor der manuellen Annahme.",
        timer = "Prüfe vor dem Start Weg, Vorräte und Zeit bis zur Abgabe (%d s).",
        turnIn = "Prüfe Quest %d und wähle gegebenenfalls eine Belohnung vor der manuellen Abgabe.",
        interact = "Prüfe Quest %d, Ziel %d und interagiere selbst mit NSC %d.",
        useItem = "Prüfe Quest %d, Ziel %d vor der manuellen Verwendung von Gegenstand %d.",
        buy = "Prüfe Bestand und Preis bei Händler %d. Kaufe selbst %d × Gegenstand %d.",
        gather = "Sammle %d × Gegenstand %d an Vorkommen %d mit Fertigkeit %d. Prüfe zuerst deinen Beruf.",
        craft = "Prüfe die Reagenzien. Stelle selbst %d × Gegenstand %d mit Rezept %d her.",
        group = "Bilde selbst eine Gruppe aus %d Spielern. Prüfe, ob alle bereit sind.",
        defer = "Stelle Quest %d zurück. Prüfe /pcledger %d, bevor du fortfährst.",
    },
}

-- No accept/turnin goals. Polestar can automate those. For unsupported
-- operations give the player a checkable instruction, never a macro or button.
local function instruction(t, a, needs)
    local k, q = a.kind, a.quest
    if k == "accept" then
        local warning = needs.limit and (" " .. t.timer:format(needs.limit)) or ""
        return t.accept:format(q) .. warning
    elseif k == "turnIn" then return t.turnIn:format(q)
    elseif k == "interact" and a.targetKind == "npc" then return t.interact:format(q, a.objective, a.target)
    elseif k == "useItem" then return t.useItem:format(q, a.objective, a.item)
    elseif k == "buy" then return t.buy:format(a.vendor, a.quantity, a.item)
    elseif k == "gather" then return t.gather:format(a.quantity, a.item, a.node, a.skill)
    elseif k == "craft" then return t.craft:format(a.quantity, a.item, a.spell)
    elseif k == "group" then return t.group:format(a.members)
    elseif k == "defer" then return t.defer:format(q, q) end
end

-- v1 ignores task text, wait duration, objective slot and coordinates when
-- matching progress. Scope ambiguous steps by their semantic inputs. Only
-- schema-checked numbers and fixed enum values can enter a chapter ID.
local function identity(a)
    local fields = {}
    for key in next, a do
        if key ~= "kind" then fields[#fields + 1] = key end
    end
    table.sort(fields)
    local parts = { a.kind }
    for _, key in ipairs(fields) do
        local v = a[key]
        parts[#parts + 1] = type(v) == "number" and ("%.17g"):format(v) or v
    end
    return table.concat(parts, "-")
end

local function translate(t, a, needs)
    local k, q, slot = a.kind, a.quest, a.objective
    local text = instruction(t, a, needs)
    if text then
        return { title = t.manual, note = t.check, goals = { { t = "task", text = text } } }, identity(a)
    end
    if k == "travel" then
        local x, y = a.x * 100, a.y * 100
        return { title = t.title, goals = {
            { t = "goto", map = a.map, x = x, y = y, text = t.travel:format(a.map, x, y) },
        } }, identity(a)
    elseif k == "wait" then
        return { title = t.title, goals = {
            { t = "wait", seconds = a.seconds, text = t.wait:format(a.seconds) },
        } }, identity(a)
    end
    local title = t.objective:format(q, slot)
    local goal = { quest = q, oi = slot, title = title }
    if k == "kill" then
        goal.t, goal.npc, goal.target, goal.count = "kill", a.npc, t.npc:format(a.npc), needs.objectiveTotal
    elseif k == "loot" then
        goal.t, goal.item, goal.itemName, goal.count = "collect", a.item, t.item:format(a.item), needs.objectiveTotal
    elseif k == "interact" and a.targetKind == "object" then
        goal.t, goal.object, goal.objName = "interact", a.target, t.object:format(a.target)
    else return nil end
    return { title = title, goals = { goal } }, "objective-" .. slot
end

local function project(input, t)
    local op, args = input:match("^%s*(%S+)%s*(.-)%s*$")
    local steps, key, revision, token = {}, "log", { t.title, t.manual }
    local a, needs
    if op == "open" then
        local plan, generation, current = ns.Scheduler.Plan()
        local action = plan and plan.action
        -- Bound worker plans belong exclusively to the consent controller.
        if not current or not action or plan.policy or action.state ~= "feasible" or action.mode ~= "advisory"
            or not ns.Recovery.Current(action) then return nil, "stale" end
        a, needs, token = ns.Actions.Request(action.request), action.requires, generation
        if not a or not needs then return nil, "stale" end
    elseif op == "destination" and args == "" then
        a, needs = ns.Settings.Get("destination"), {}
        if not a then return nil, "destination" end
    elseif op == "point" then
        local map, xs, ys = args:match("^(%d+)%s+([%d.,]+)%s+([%d.,]+)$")
        local x = xs and tonumber((xs:gsub(",", ".")))
        local y = ys and tonumber((ys:gsub(",", ".")))
        a = ns.Actions.Request({ kind = "travel", map = tonumber(map), x = x, y = y })
        if not a then return nil, "help" end
        args, needs = "", {}
    elseif op ~= "track" then return nil, "help" end
    if a then
        steps[1], key = translate(t, a, needs)
        if not steps[1] then return nil, "stale" end
        revision[#revision + 1] = identity(a)
        revision[#revision + 1] = needs.objectiveTotal or needs.limit or 0
    end
    local seen = {}
    for field in args:gmatch("%S+") do
        local id = tonumber(field)
        if not field:match("^%d+$") or not id or id < 1 or id > 2147483647 or seen[id] or #steps >= 8 then
            return nil, "help"
        end
        seen[id] = true
        local q, flags = ns.Character.Read("quest", id), ns.Character.Read("flags", id)
        if not ns.Character.Current(q) or not ns.Character.Current(flags) or flags.sessionDisabled ~= false
            or q.active ~= true or flags.active ~= true or q.failed ~= false then return nil, "log" end
        local title = t.quest:format(id)
        steps[#steps + 1] = { title = title, goals = { { t = "complete", quest = id, title = title } } }
        revision[#revision + 1] = id
    end
    if not steps[1] then return nil, "help" end
    return { key = key, id = prefix .. key, steps = steps, revision = table.concat(revision, "/"), token = token,
        point = a and a.kind == "travel" and a or nil }
end

-- The planner only serves the current BuildGuide call. The registry owns
-- submitted rows. Keep revision strings, waypoint checks and the active command.
local function register(s, state, p, t, current)
    if state.count >= 32 then return "full" end
    local host = s.host
    if not state.planner then
        host.Lookup.RegisterPlanner(kind, function(key)
            local build = state.build
            if not build or build.key ~= key then return nil, "unknown" end
            return { title = t.title, steps = build.steps }
        end)
        state.planner = true
    end
    state.build = p
    local ok, def = pcall(host.Lookup.BuildGuide, kind, p.key)
    state.build = nil
    if not ok or type(def) ~= "table" or def.pack ~= "lookup" or def.id ~= p.id
        or def.steps ~= p.steps then return "refused" end
    if not current() then return "changed" end
    if host.RegisterGuide(def) ~= true then return "refused" end
    state.count = state.count + 1
end

local command
local function queue(s, input, serial, at, token)
    local timer = _G.C_Timer
    if not timer or type(timer.After) ~= "function" then return "busy" end
    s.refresh = { input = input, serial = serial, at = at, token = token }
    if s.queued then return "pending" end
    s.queued = true
    local ok = pcall(timer.After, 0, function()
        local pending = s.refresh
        s.queued, s.refresh = nil, nil
        if pending and _G.Polestar == s.host then command(pending.input, pending) end
    end)
    if not ok then s.queued, s.refresh = nil, nil return "busy" end
    return "pending"
end

-- Active includes the guide's own arrow. Minor 1 can distinguish the
-- exact native goal from a manual override or another addon's target.
local function clear(api, point)
    local active, owner = api.Active()
    if active == false then return true end
    if active ~= true or owner ~= nil or not point or type(api.minor) ~= "number" or api.minor < 1
        or api.minor % 1 ~= 0 or type(api.Target) ~= "function" then return false end
    local target = api.Target()
    return type(target) == "table" and target.kind == "goto" and target.map == point.map
        and type(target.x) == "number" and type(target.y) == "number"
        and math.abs(target.x - point.x) < 1e-8 and math.abs(target.y - point.y) < 1e-8
end

local function publish(s, api, selection, input, t, retry)
    s.refresh = nil
    s.route = s.route or { applied = {}, points = {}, count = 0 }
    local host, active = s.host, s.active
    local state = s.route
    local owned = state.applied[active] ~= nil
    if not clear(api, state.points[active]) then return "occupied" end
    if not ns.GuideCurrent(s, api, selection) then return "changed" end
    if input == "back" then
        if not owned or not state.previous then return "inactive" end
        local previous = state.previous
        if host.Engine.SetGuide(previous) ~= true then return "refused" end
        if s.active ~= previous then return "failed" end
        state.previous, state.input, state.current = nil, nil, nil
        return "back"
    end
    if not owned and (not active or not active:find("%S") or active:match("^lookup/")) then return "select" end
    local update = input == "update"
    local source = input
    if update then
        if not owned or active ~= state.current or not state.input then return "inactive" end
        source = state.input
    end
    local serial, at = ns.Character.Stamp()
    -- A next-frame retry can cross a server second. Re-read explicit log
    -- selections then, but never extend the life of a scheduler action.
    if retry and (not serial or serial ~= retry.serial or at < retry.at or at > retry.at + 1
        or (retry.token and at ~= retry.at)) then return "changed" end
    local stamp = { serial = serial, at = at }
    if not ns.Recovery.Current(stamp) then return "paused" end
    local p, reason = project(source, t)
    if not p then return reason end
    if (update and p.id ~= active) or (retry and retry.token ~= p.token) then return "changed" end
    local function current()
        if p.token then
            local _, token, valid = ns.Scheduler.Plan()
            if token ~= p.token or not valid then return false end
        end
        return clear(api, state.points[active]) and ns.Recovery.Current(stamp)
            and ns.GuideCurrent(s, api, selection)
    end
    if not current() then return "changed" end
    local before = state.applied[p.id]
    if not before then
        local err = register(s, state, p, t, current)
        if err then return err end
    elseif before ~= p.revision then
        local accepted, why = host.API.ReplaceSteps(p.id, p.steps)
        if accepted ~= true then
            if why ~= "busy" then return "refused" end
            if retry then return "busy" end
            if not current() then return "changed" end
            return queue(s, input, serial, at, p.token)
        end
    end
    state.applied[p.id], state.points[p.id] = p.revision, p.point
    if active ~= p.id then
        if not current() then return "changed" end
        if host.Engine.SetGuide(p.id) ~= true then return "refused" end
        if s.active ~= p.id then return "failed" end
        if not owned then state.previous = active end
    elseif not current() then return "changed" end
    state.input, state.current = source, p.id
    if active ~= p.id then return "opened" end
    return before == p.revision and "same" or "updated"
end

local function run(input, check, t, retry)
    if type(input) ~= "string" or #input > 192 or not input:find("%S") then return "help" end
    return ns.GuideCommand(check, publish, input, t, retry)
end

command = function(input, retry, silent)
    local check = ns.Inspect()
    local t = messages[check.locale]
    local ok, reason = pcall(run, input, check, t, retry)
    if not ok then reason = "failed" end
    if not silent then print("Polestar Companion — " .. (t[reason] or t.failed)) end
    return reason
end

-- Keep the existing manual chapter refresh independent of Start and Follow.
function guide.Update() return command("update", nil, true) end
ns.Bind("GUIDE", "/pcguide", function(input) command(input) end)

-- Start captures a particular host, observed selection and return point.
-- The controller owns consent and checks the character and data gates via
-- valid(). Only this module holds the authority to change the guide.
local function currentSession(ticket)
    local s, api = ticket.session, ticket.nav
    local h = s.host
    if ns.PrivateDisabled or s.alpha ~= ticket or _G.Polestar ~= h or api.Active ~= ticket.checkNav
        or api.Target ~= ticket.target then return "changed" end
    if not clear(api, ticket.point) then return "occupied" end
    if not ns.GuideCurrent(s, api, ticket.selection) or s.alpha ~= ticket or s.active ~= ticket.active
        or h.API ~= ticket.api or h.API.ReplaceSteps ~= ticket.replace or h.Engine.SetGuide ~= ticket.select
        or h.Lookup.RegisterPlanner ~= ticket.planner or h.Lookup.BuildGuide ~= ticket.build
        or h.RegisterGuide ~= ticket.register or h.On ~= ticket.on or h.Off ~= ticket.off
        or ns.PrivateDisabled or api.Active ~= ticket.checkNav or api.Target ~= ticket.target then return "changed" end
end

-- Revocation only changes our private session, never the active host tab.
function guide.Forget(ticket)
    local s = ticket and ticket.session
    if s and s.alpha == ticket then s.alpha, s.expected = nil, nil end
end

function guide.Current(ticket)
    local ok, reason = pcall(currentSession, ticket)
    if not ok then return false, "unavailable" end
    return reason == nil, reason
end

local function begin(s, api, selection)
    local prior, active, h = s.alpha, s.active, s.host
    if ns.PrivateDisabled or not active or not active:find("%S") then return "select" end
    local owned = prior and prior.id == active and prior.selection == selection
    if not owned and active:match("^lookup/") then return "select" end
    if owned and currentSession(prior) then return "changed" end
    if not owned and not clear(api) then return "occupied" end
    if not ns.GuideCurrent(s, api, selection) then return "changed" end
    local ticket = {
        session = s, nav = api, active = active, selection = selection,
        previous = owned and prior.previous or active, id = owned and active or nil,
        point = owned and prior.point or nil, api = h.API, replace = h.API.ReplaceSteps,
        select = h.Engine.SetGuide, planner = h.Lookup.RegisterPlanner, build = h.Lookup.BuildGuide,
        register = h.RegisterGuide, on = h.On, off = h.Off, checkNav = api.Active, target = api.Target,
    }
    s.alpha = ticket
    return ticket
end

local function invoke(fn, ...)
    local ok, result = pcall(ns.GuideCommand, ns.Inspect(), fn, ...)
    if ok then return result end
    return "failed"
end

function guide.Begin()
    local ticket = invoke(begin)
    if type(ticket) == "table" then return ticket end
    return nil, ticket
end

-- v1 ignores task text, objective slot and coordinates when matching marks.
-- One quest per chapter. The pickup task has no other goal. Pair the manual
-- hand-in with the observed complete goal so they have distinct signatures.
-- Never emit accept/turnin verbs, which can run host automation.
local function projectAlpha(action, t)
    local a = ns.Actions.Request(action.request)
    if not a or not action.requires then return end
    local k, q = a.kind, a.quest
    if k ~= "accept" and k ~= "turnIn" and k ~= "kill" and k ~= "loot"
        and k ~= "travel" and not (k == "interact" and a.targetKind == "object") then return end
    local step = translate(t, a, action.requires)
    if not step then return end
    local key = "alpha-" .. (q or identity(a))
    local stage = k == "turnIn" and 3 or a.objective and 2 or 1
    if k == "turnIn" then
        step.goals[2] = { t = "complete", quest = q, title = t.quest:format(q) }
    elseif a.objective and a.objective ~= 1 then
        key = key .. "-objective-" .. a.objective
    end
    -- A changed quantity for the same item does not change the native goal.
    -- The current session must never transfer a tick to a different target.
    a.quantity = nil
    local semantic = identity(a)
    return { key = key, id = prefix .. key, steps = { step }, point = k == "travel" and a or nil,
        stage = stage, objective = a.objective and semantic or nil,
        revision = table.concat({ t.title, semantic, action.requires.objectiveTotal or action.requires.limit or 0 }, "/") }
end

-- Only a synchronous, observed notification confirms the exact mutation.
-- The listener only invalidates intent. It never schedules or publishes.
local function write(ticket, id, fn, ...)
    local s = ticket.session
    s.expected = id
    local ok, accepted, why = pcall(fn, id, ...)
    local observed = s.expected == nil
    s.expected = nil
    if s.alpha ~= ticket then return "changed" end
    if not ok or observed ~= (accepted == true) or (observed and s.active ~= id) then
        -- The host may have mutated without confirmation. Require a new
        -- ordinary selection before another Start. Never attempt to undo it.
        s.active, s.alpha, s.selection = nil, nil, s.selection + 1
        return "failed"
    end
    if accepted ~= true then return why == "busy" and "busy" or "refused" end
end

local function apply(s, _, _, ticket, initial, valid)
    if not ticket or s.alpha ~= ticket or type(initial) ~= "boolean" or initial == (ticket.opened == true) then
        return "inactive"
    end
    local plan, token, fresh = ns.Scheduler.Plan()
    local action = plan and plan.action
    if not fresh or not action or action.state ~= "feasible" or action.mode ~= "advisory"
        or plan.policy ~= "completionist" or plan.settingsRevision ~= ns.Settings.Revision() then return "stale" end
    local t = messages[ns.Locale()]
    local p = projectAlpha(action, t)
    if not p or (ticket.id and p.id ~= ticket.id) then return "chapter" end
    local function current()
        if currentSession(ticket) or valid() ~= true then return false end
        local latest, generation, ready = ns.Scheduler.Plan()
        return ready and latest == plan and generation == token and s.alpha == ticket
    end
    if not current() then return "changed" end
    s.route = s.route or { applied = {}, points = {}, count = 0 }
    local state = s.route
    state.alpha = state.alpha or {}
    local before = state.alpha[p.id]
    -- A paused or restarted worker cannot reinterpret a regression as
    -- permission to repeat a previously completed stage of this chapter.
    if before and before.changed then return "changed" end
    if before and before.stage > p.stage then return "stale" end
    if before and before.objective and p.objective and before.objective ~= p.objective then return "chapter" end
    if not before then
        if not initial or ticket.id then return "inactive" end
        local err = register(s, state, p, t, current)
        if err then return err end
        state.alpha[p.id] = { revision = p.revision, stage = p.stage, objective = p.objective }
    elseif before.revision ~= p.revision then
        -- Never replace under a different tab, even on an explicit restart.
        if ticket.id ~= p.id or s.active ~= p.id then return "chapter" end
        local err = write(ticket, p.id, ticket.replace, p.steps)
        if err then return err end
        state.alpha[p.id] = { revision = p.revision, stage = p.stage, objective = p.objective or before.objective }
    end
    if not ticket.id then
        if not initial or not current() then return "changed" end
        local err = write(ticket, p.id, ticket.select)
        if err then return err end
        ticket.id, ticket.point = p.id, p.point
    end
    if not current() then return "changed" end
    ticket.opened = true
    if initial then return "opened" end
    return before.revision == p.revision and "same" or "updated"
end

function guide.Publish(ticket, initial, valid)
    local result = invoke(apply, ticket, initial, valid)
    return result == "opened" or result == "updated" or result == "same", result
end

local function restore(s, _, _, ticket, valid)
    if s.alpha ~= ticket or not ticket.id or s.active ~= ticket.id then return "inactive" end
    if currentSession(ticket) or valid() ~= true or s.alpha ~= ticket
        or s.active ~= ticket.id or s.selection ~= ticket.selection then return "changed" end
    local err = write(ticket, ticket.previous, ticket.select)
    if err then return err end
    s.alpha = nil
    return "back"
end

function guide.Return(ticket, valid)
    local result = invoke(restore, ticket, valid)
    return result == "back", result
end

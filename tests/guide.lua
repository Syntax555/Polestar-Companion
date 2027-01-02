-- Packaged playback through a public v1 host double. Quest targets match
-- verify_runtime.py and verify_recovery.py. All player observations are synthetic.
local fixture = dofile("tests/fixtures/character.lua")
local normal, foreign = "example/guide", "lookup/free/log"
local prefix = "lookup/polestarcompletionistroute/"
local function setup(suffix)
    local c, f, e, ledger, ns = fixture(suffix)
    f:login()
    local h = { API = { version = 1 }, Engine = {}, Lookup = {}, Nav = { API = { version = 1 } } }
    local d = { f = f, c = c, e = e, ns = ns, h = h, nav = h.Nav.API, timers = {}, defs = {}, writes = 0,
        switches = 0, registrations = 0, on = { [151] = true, [287] = true, [257] = true } }
    local function forbidden() d.automation = true error("unexpected gameplay or private host call") end
    e.AcceptQuest, e.CompleteQuest, e.GetQuestReward, e.RunMacroText = forbidden, forbidden, forbidden, forbidden
    d.nav.Cancel, d.nav.Navigate, h.Engine.GetTabs = forbidden, forbidden, forbidden
    e.C_Timer = { After = function(delay, cb)
        assert(delay == 0)
        table.insert(d.timers, cb)
    end }
    function h.On(name, handler)
        assert(name == "GUIDE_CHANGED" and not d.listener)
        d.listener = handler
        return handler
    end
    function h.Off(handle)
        assert(handle == d.listener)
        d.listener = nil
    end
    function d.select(id)
        d.active = id
        d.listener(id)
    end
    function h.Lookup.RegisterPlanner(kind, builder)
        assert(kind == "polestarcompletionistroute" and not d.builder)
        d.builder = builder
    end
    function h.Lookup.BuildGuide(kind, key)
        local def = assert(d.builder(key))
        def.id, def.pack = d.badID or ("lookup/" .. kind .. "/" .. key), "lookup"
        return def
    end
    function h.RegisterGuide(def)
        assert(def.title == "Polestar Companion • Completionist")
        assert(def.id:sub(1, #prefix) == prefix and def.pack == "lookup" and not d.defs[def.id])
        if d.reject then return false, "refused" end
        d.registrations = d.registrations + 1
        d.defs[def.id] = def
        return true
    end
    function h.Engine.SetGuide(id)
        assert(id == normal or d.defs[id])
        d.switches = d.switches + 1
        if d.denied then return false end
        if not d.silent then d.select(id) end
        return true
    end
    function h.API.ReplaceSteps(id, steps)
        local def = assert(d.defs[id])
        assert(def.steps ~= steps and def.steps[1].goals[1] ~= steps[1].goals[1])
        d.writes = d.writes + 1
        if d.during then d.during() end
        if d.reason then return false, d.reason end
        def.steps = steps
        if d.active == id then d.listener(id) end
        return true
    end
    function d.nav.Active() return d.occupied == true, d.owner end
    function d.nav.Target() return d.target end
    local log = e.C_QuestLog
    log.IsQuestDisabledForSession = function(q) return q == d.disabled end
    log.IsFailed = function(q) return q == d.failed end
    log.IsOnQuest = function(q) return d.on[q] == true end
    log.IsComplete = function(q) return d.done == q end
    log.ReadyForTurnIn = log.IsComplete
    log.GetQuestObjectives = function(q)
        local need = q == 287 and 5 or q == 151 and 8 or q == 257 and 6 or 1
        return { { type = q == 151 and "item" or "monster", finished = d.done == q,
            numRequired = need, numFulfilled = d.done == q and need or 0 } }
    end
    log.GetTimeAllowed = function(q) if q == 28 then return 1800, 40 end end
    ledger.Rules = function() return { complete = true } end
    f.bags = 1
    e.UnitOnTaxi = function() return false end
    e.GetNumGroupMembers = function() return 0 end
    e.C_SkillInfo = { GetSkillLineInfoByID = function(id)
        return { skillID = id, isHeader = false, rank = 300, maxRank = 300 }
    end }
    e.C_SpellBook = { IsSpellKnown = function() return true end }
    e.C_TradeSkillUI = { IsRecipeProfessionLearned = function() return true end }
    function d.inspect(a)
        local serial, at = c.Stamp()
        local limit = a.quest == 28 and 1800 or a.quest == 257 and 900 or 0
        local journey = { ready = not d.unready, group = true, supplies = true, travel = 60,
            work = 300, delivery = 10, reserve = 30 }
        return { current = true, available = true, lossClear = true, matches = true, logComparable = true,
            slots = 0, freeSlots = 1, stackSize = 10, stackRoom = 0, copper = 0, seconds = 12, inputs = {},
            stock = 2, minRank = 1, serial = serial, at = at, mechanics = { known = true, limit = limit, journey = journey } }
    end
    function d.run(message, expected)
        local count = #f.captures
        e.SlashCmdList.POLESTARCOMPANIONGUIDE(message)
        local output = f.captures[count + 1]
        assert(output and output:find(expected, 1, true), message .. " -> " .. tostring(output))
        assert(not d.automation)
    end
    function d.steps() return d.defs[d.active].steps end
    assert(e.SLASH_POLESTARCOMPANIONGUIDE1 == "/pcguide" and not d.listener)
    d.run("track 287", "/pcstatus")
    e.Polestar = h
    d.run("track 287", "Select a normal guide")
    assert(not d.builder)
    d.select(normal)
    return d
end

local function tracking(suffix)
    local d = setup(suffix)
    for _, input in ipairs({ "", "track", "track 287 287", "track 0", "track 151 -287", "track 1.5",
        "track 2147483648", "point 1429 2 0", "point 0 0 0", "point 1429 0.3 0.8 extra", "accept 287" }) do
        d.run(input, "/pcguide")
    end
    d.run("open", "No current")
    d.badID = foreign
    d.run("track 287", "refused")
    d.badID, d.reject = nil, true
    d.run("track 287", "refused")
    assert(not next(d.defs) and d.switches == 0)
    d.reject, d.denied = false, true
    d.run("track 287 151", "refused")
    assert(d.active == normal and d.registrations == 1)
    d.denied = false
    d.run("track 287 151", "Guide open")
    local first = d.steps()
    assert(d.active == prefix .. "log" and d.registrations == 1 and not d.builder("log"))
    assert(first[1].goals[1].t == "complete" and first[1].goals[1].quest == 287 and #first == 2)
    d.run("track 287 151", "already current")
    d.run("track 151 555", "No partial")
    d.disabled = 151
    d.run("track 287 151", "No partial")
    d.disabled, d.failed = nil, 151
    d.run("track 151", "No partial")
    d.failed = nil
    assert(d.steps() == first and d.writes == 0)
    d.reason = "unknown guide"
    d.run("track 151 287", "refused")
    assert(d.steps() == first)
    d.reason = nil
    d.during = function() assert(d.ns.Guide.Update() == "busy") end
    d.run("track 151 287", "updated")
    assert(d.steps() ~= first and d.steps()[1].goals[1].quest == 151 and first[1].goals[1].quest == 287)
    d.during = nil
    d.run("back", "Returned")
    assert(d.active == normal)
    d.select(foreign)
    for _, input in ipairs({ "track 151", "update", "back", "point 1429 0.3 0.8" }) do
        d.run(input, input == "back" and "first" or "Free Mode")
        assert(d.active == foreign)
    end
    assert(d.writes == 2)
end

local function deferred(suffix)
    local d = setup(suffix)
    d.run("track 287", "Guide open")
    local first = d.steps()
    d.reason = "busy"
    d.run("track 151", "retry queued")
    d.run("track 257", "retry queued")
    assert(#d.timers == 1 and d.steps() == first)
    d.reason = nil
    d.timers[1]()
    assert(d.writes == 3 and d.steps()[1].goals[1].quest == 257)
    d.reason = "busy"
    d.run("track 287", "retry queued")
    d.timers[2]()
    assert(#d.timers == 2 and d.writes == 5)
    d.run("track 287", "retry queued")
    d.select(foreign)
    d.select(prefix .. "log")
    d.timers[3]()
    assert(d.writes == 6)
    d.run("track 287", "retry queued")
    d.f:fire("QUEST_LOG_UPDATE")
    d.timers[4]()
    assert(d.writes == 7)
    d.run("track 287", "retry queued")
    d.h.API.version = 2
    d.timers[5]()
    assert(d.writes == 8 and d.steps()[1].goals[1].quest == 257)
    d.h.API.version = 1
    d.run("track 287", "retry queued")
    d.reason, d.f.now = nil, d.f.now + 1
    d.timers[6]()
    assert(d.writes == 10 and d.steps()[1].goals[1].quest == 287)
    d.reason = "busy"
    d.run("track 151", "retry queued")
    d.reason, d.f.now = nil, d.f.now + 2
    d.timers[7]()
    assert(d.writes == 11 and d.steps()[1].goals[1].quest == 287)
end

local function boundaries(suffix)
    local d = setup(suffix)
    d.h.API.version = 2
    d.run("track 287", "/pcstatus")
    d.h.API.version, d.nav.version = 1, 2
    d.run("track 287", "Navigation API")
    d.nav.version, d.f.build = 1, "70791"
    d.run("track 287", "/pcstatus")
    d.f.build, d.f.combat = "70790", true
    d.run("track 287", "combat")
    d.f.combat, d.f.dead = false, true
    d.run("track 287", "combat")
    d.f.dead, d.occupied = false, true
    d.run("point 1429 0.3 0.8", "current navigation")
    assert(not d.builder)
    d.occupied = false
    d.run("point 1429 0.3 0.8", "Guide open")
    local point = d.steps()[1].goals[1]
    assert(point.t == "goto" and point.map == 1429 and point.x == 30 and point.y == 80)
    d.run("point 1429 0,3 0,8", "already current")
    assert(d.steps()[1].goals[1].x == 30 and d.steps()[1].goals[1].y == 80)
    local old = d.active
    d.occupied = true
    d.run("back", "current navigation")
    d.nav.minor, d.target = 1, { kind = "manual", map = 1429, x = 0.3, y = 0.8 }
    d.run("back", "current navigation")
    d.target.kind, d.owner = "goto", "another"
    d.run("back", "current navigation")
    d.owner, d.target.x = nil, 0.31
    d.run("back", "current navigation")
    d.target.x = 0.3
    d.run("point 1429 0.4 0.8", "Guide open")
    assert(d.active ~= old and d.registrations == 2)
    d.target.x = 0.4
    d.run("back", "Returned")
    d.occupied, d.silent = false, true
    d.run("track 151", "Could not confirm")
    d.silent = false
    d.h.API.ReplaceSteps = function() error("private") end
    d.run("track 151 287", "Could not confirm")
    assert(d.active == normal)
end

local function interrupted(suffix)
    local d = setup(suffix)
    local membership = d.e.C_QuestLog.IsOnQuest
    local reads = 0
    d.e.C_QuestLog.IsOnQuest = function()
        reads = reads + 1
        return reads == 1
    end
    d.run("track 287", "No partial")
    assert(reads == 2 and not d.builder and d.switches == 0)
    d.e.C_QuestLog.IsOnQuest = membership

    local register = d.h.RegisterGuide
    d.h.RegisterGuide = function(def)
        local before = #d.f.captures
        d.e.SlashCmdList.POLESTARCOMPANIONSPIKE("open")
        assert(d.f.captures[before + 1]:find("busy"))
        table.remove(d.f.captures)
        d.select(foreign)
        d.select(normal)
        return register(def)
    end
    d.run("track 287", "plan changed")
    assert(d.active == normal and d.switches == 0)
    d.run("track 287", "Guide open")
    assert(d.registrations == 1)
    local first = d.steps()
    d.reason = "busy"
    d.run("track 151", "retry queued")
    d.reason, d.f.combat = nil, true
    d.timers[1]()
    assert(d.steps() == first and d.writes == 1)
    d.f.combat = false
    d.on[287] = nil
    d.f:fire("QUEST_REMOVED", 287)
    d.run("update", "No partial")
    assert(d.steps() == first and d.c.Read("quest", 287).removed and not d.c.Read("flags", 287).turnedInAt)
    d.run("back", "Returned")
    d.h.Nav.API.Active = nil
    d.run("track 151", "Navigation API")
    d.e.Polestar = nil
    d.run("track 151", "/pcstatus")
    assert(d.active == normal and d.writes == 1 and d.switches == 2)
end

local function plans(suffix)
    local d = setup(suffix)
    local s, frame, proposed = d.ns.Scheduler, {}
    d.e.CreateFrame = function() return frame end
    d.e.debugprofilestop = function() return 0 end
    function frame.RegisterEvent() return true end
    function frame:SetScript(name, fn) self[name] = fn end
    function frame.UnregisterAllEvents() end
    assert(s.Start(function(_, draft) draft.action = proposed return true end, d.inspect))
    local function plan(request, why)
        proposed = request
        s.Invalidate("log")
        frame:OnUpdate()
        assert(s.Status().refusal == why, tostring(s.Status().refusal) .. " expected " .. tostring(why))
    end
    local function show(a, verb, text)
        plan(a)
        d.run("open", "Guide open")
        local g = d.steps()[1].goals[1]
        assert(g.t == verb and not g.request and not g.macro)
        if text then assert(g.text:find(text, 1, true) and not g.quest) end
        return g
    end
    local kill = { kind = "kill", quest = 287, objective = 1, npc = 1123 }
    local loot = { kind = "loot", quest = 151, objective = 1, item = 1528, quantity = 2 }
    local g = show(kill, "kill")
    assert(g.quest == 287 and g.npc == 1123 and g.oi == 1 and g.count == 5)
    local active = d.active
    plan(loot)
    assert(d.ns.Guide.Update() == "updated" and d.active == active and d.switches == 1)
    g = d.steps()[1].goals[1]
    assert(g.t == "collect" and g.item == 1528 and g.oi == 1 and g.count == 8)
    plan(kill)
    d.reason = "busy"
    d.run("update", "retry queued")
    d.f.now, d.reason = d.f.now + 1, nil
    d.timers[1]()
    assert(d.steps()[1].goals[1] == g)
    d.on[28] = true
    plan({ kind = "interact", quest = 28, objective = 1, targetKind = "object", target = 15885 })
    d.run("open 151 287", "updated")
    g = d.steps()[1].goals[1]
    assert(g.t == "interact" and g.object == 15885 and g.oi == 1 and #d.steps() == 3)
    d.f.now = d.f.now + 1
    d.run("update", "No current")
    plan({ kind = "wait", seconds = 2.5 })
    d.run("update", "plan changed")
    assert(d.active == active and d.steps()[1].goals[1] == g)
    d.run("open", "Guide open")
    assert(d.steps()[1].goals[1].seconds == 2.5 and d.steps()[1].goals[1].t == "wait")
    show({ kind = "travel", map = 1436, x = 0.46, y = 0.383 }, "goto")
    d.on[257], d.unready = false, true
    local accept = { kind = "accept", quest = 257 }
    plan(accept, "timer")
    d.run("open", "No current")
    d.unready = false
    show(accept, "task", "900 s")
    local manual = d.active
    d.done = 287
    show({ kind = "turnIn", quest = 287 }, "task", "287")
    assert(d.active ~= manual)
    d.on[1090] = true
    show({ kind = "interact", quest = 1090, objective = 1, targetKind = "npc", target = 4276 }, "task", "4276")
    d.on[55] = true
    show({ kind = "useItem", quest = 55, objective = 1, item = 7297 }, "task", "7297")
    show({ kind = "buy", vendor = 1678, item = 787, quantity = 2 }, "task", "1678")
    show({ kind = "gather", node = 176589, skill = 182, item = 13468, quantity = 1 }, "task", "176589")
    show({ kind = "craft", spell = 7752, skill = 185, item = 787, quantity = 1 }, "task", "7752")
    show({ kind = "group", members = 5 }, "task", "5 players")
    show({ kind = "defer", quest = 287, reason = "choice" }, "task", "/pcledger 287")
    plan({ kind = "accept", quest = 287, macro = "/run" }, "shape")
    d.run("open", "No current")
    d.f.locale = "deDE"
    plan(accept)
    d.run("open", "Guide geöffnet")
    assert(d.active == manual and d.steps()[1].goals[1].text:find("Abgabe"))
    d.run("back", "zurückgekehrt")
    assert(d.active == normal and not d.automation)
    s.Stop()
end

-- Measure a player-requested full replacement against either extracted ZIP.
-- No benchmark clock, collection or sample storage ships with the addon.
if arg[2] == "--bench" then
    for _, suffix in ipairs({ "", "_Camelot" }) do
        local d, samples = setup(suffix), {}
        for _, q in ipairs({ 28, 55, 123, 155, 484 }) do d.on[q] = true end
        local forward, reverse = "track 28 55 123 151 155 257 287 484", "track 484 287 257 155 151 123 55 28"
        d.run(forward, "Guide open")
        for i = 1, 400 do
            local before = os.clock()
            d.run(i % 2 == 1 and reverse or forward, "updated")
            samples[i] = (os.clock() - before) * 1000
            d.f.captures[#d.f.captures] = nil
        end
        assert(d.writes == 400 and d.registrations == 1 and d.switches == 1 and #d.timers == 0)
        assert(d.ns.Scheduler.Status().state == "stopped")
        table.sort(samples)
        print(("PolestarCompanion%s.toc | 400 replacements of 8 steps | CPU ms p50 %.3f p95 %.3f max %.3f")
            :format(suffix, samples[200], samples[380], samples[400]))
    end
    return
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    do
        local d = setup(suffix)
        d.run("destination", "/pcsettings")
        local settings = d.e.SlashCmdList.POLESTARCOMPANIONSETTINGS
        settings("destination 1429 0.3 0.8")
        assert(not d.builder and d.active == normal and d.writes == 0)
        d.occupied = true
        d.run("destination", "current navigation")
        d.occupied = false
        d.run("destination", "Guide open")
        local point = d.steps()[1].goals[1]
        assert(point.t == "goto" and point.map == 1429 and point.x == 30 and point.y == 80)
        settings("destination clear")
        d.run("update", "/pcsettings")
        assert(d.registrations == 1 and d.writes == 0 and d.switches == 1)
        d.run("back", "Returned")
    end
    tracking(suffix)
    deferred(suffix)
    do
        local d = setup(suffix)
        d.run("track 287", "Guide open")
        d.reason = "busy"
        d.run("track 151", "retry queued")
        d.reason = nil
        d.f:fire("ADDON_LOADED", "PolestarCompletionist")
        d.timers[1]()
        d.e.SlashCmdList.POLESTARCOMPANIONGUIDE("back")
        d.ns.Guide.Update()
        assert(d.ns.blocked and d.writes == 1 and d.switches == 1 and d.registrations == 1)
    end
    boundaries(suffix)
    interrupted(suffix)
    plans(suffix)
    local d = setup(suffix)
    for _, q in ipairs({ 28, 55, 123, 155, 484, 1090 }) do d.on[q] = true end
    d.run("track 28 55 123 151 155 257 287 484 1090", "/pcguide")
    d.run("track 28 55 123 151 155 257 287 484", "Guide open")
    assert(#d.steps() == 8)
    for i = 1, 31 do d.run(("point 1429 0.%02d 0.8"):format(i), "Guide open") end
    d.run("point 1429 0.32 0.8", "Session limit")
    assert(d.registrations == 32)
    d.run("back", "Returned")
end
print("PASS: both manifests, 13 checked action kinds, native tracking, atomic revisions, retries and navigation isolation (mock)")

-- Reduced identities checked by verify_recovery.py. World state, eligibility,
-- durations of the remaining work and all observations are scripted.
local fixtures = {
    { 257, "timed", 900, 1194 },
    { 155, "escort", 467, 0 },
    { 1689, "summon", 5676, 6928 },
    { 123, "starter", 1307, 0 },
    { 5344, "pvp", 11023, 0 },
    { 484, "reputation", 72, 4 },
    { 1468, "seasonal", 10, 0 },
    { 654, "starter", 8524, 7200 },
    { 1068, "patrol", 4074, 2 },
    { 81838, "rare", 221333, 4 },
}
if arg[2] == "--facts" then
    for _, row in ipairs(fixtures) do print(unpack(row)) end
    return
end

local fixture = dofile("tests/fixtures/character.lua")
local function accept(q) return { kind = "accept", quest = q } end
local function turn(q) return { kind = "turnIn", quest = q } end
local function kill(q, npc, slot) return { kind = "kill", quest = q, objective = slot or 1, npc = npc } end
local function journey()
    return { ready = true, supplies = true, group = true, travel = 200, work = 400, delivery = 100, reserve = 60 }
end
local function setup(suffix)
    local c, f, e, ledger, ns = fixture(suffix)
    f:login()
    local d = { c = c, f = f, e = e, ns = ns, visit = ns.Recovery.New(), map = 1429, on = {}, ready = {},
        failed = {}, elapsed = {}, items = {}, gates = {}, db = {}, standing = 4, prices = {}, consent = {} }
    for _, x in ipairs(fixtures) do
        local q, kind, a, b = unpack(x)
        local limit = kind == "timed" and a or kind == "starter" and b or 0
        local m = { known = true, limit = limit }
        local db = { timeLimit = limit, starterItems = {} }
        if limit > 0 then m.journey = journey() end
        if kind == "starter" then
            db.itemOnly, db.starterItems, m.starter = true, { a }, a
        elseif kind == "seasonal" then
            db.holiday = a
            m.seasonal, m.journey = { id = a, opens = f.now, closes = f.now + 900 }, journey()
        elseif kind == "reputation" then m.reputation = { faction = a, standing = b, points = 0 }
        elseif kind == "pvp" then m.pvp = false
        elseif kind == "escort" then m.escort = { npc = a, stage = "ready", confirmed = true, group = true }
        elseif kind == "summon" then m.summon = { npc = a, item = b, site = true, present = false }
        elseif kind == "rare" or kind == "patrol" then m[kind] = { npc = a } end
        d.db[q], d.gates[q] = db, m
    end
    -- Only the reduced mechanic fields come from the pins. Other gates,
    -- site evidence and the character are deliberately synthetic.
    ns.QuestData.Lookup = function(q) return d.db[q], "ok" end
    ledger.Rules = function() return { complete = true } end
    e.UnitOnTaxi = function() return d.taxi == true end
    e.C_Map = { GetBestMapForUnit = function() return d.map end }
    e.C_Item.GetItemCount = function(item, bank) assert(not bank) return d.items[item] or 0 end
    e.C_Reputation = { GetFactionDataByID = function(id)
        assert(id == 72)
        return { factionID = id, isHeader = false, currentStanding = 10, currentReactionThreshold = 0,
            nextReactionThreshold = 1000, reaction = d.standing, isAccountWide = d.account == true }
    end }
    local log = e.C_QuestLog
    log.IsQuestDisabledForSession = function() return false end
    log.IsOnQuest = function(q) return d.on[q] == true end
    log.IsFailed = function(q) return d.failed[q] == true end
    log.IsComplete = function(q) return d.ready[q] == true end
    log.ReadyForTurnIn = log.IsComplete
    log.GetTimeAllowed = function(q) return d.db[q].timeLimit, d.elapsed[q] end
    log.GetQuestObjectives = function(q)
        local function objective(done)
            return { type = "monster", finished = done, numFulfilled = done and 1 or 0, numRequired = 1 }
        end
        if q == 1068 then return { objective(true), objective(false) } end
        return { objective(d.ready[q] == true) }
    end
    d.inspect = function(a)
        local serial, now = c.Stamp()
        return { serial = serial, at = now, origin = d.map, current = true, available = true, matches = true,
            lossClear = a.quest ~= d.risk, logComparable = true, copper = 0, slots = 0, inputs = {},
            mechanics = d.gates[a.quest], seconds = d.prices[a.quest] or 30, retake = d.consent[a.quest] }
    end
    function d:review(...) return self.visit:Review({ ... }, self.inspect) end
    function d:check(a, why)
        local result = self.ns.Actions.Check(a, self.inspect)
        if why then
            assert(result.reason == why and not result.request, tostring(result.reason) .. " expected " .. why)
        else assert(result.state == "feasible", result.reason) end
        return result
    end
    return d
end

local function timed(suffix)
    local d = setup(suffix)
    local m, pickup = d.gates[257], accept(257)
    local first = d:check(pickup)
    assert(first.requires.slack == 140 and not d.on[257])
    for _, field in ipairs({ "ready", "supplies", "group", "travel", "work", "delivery", "reserve" }) do
        local previous = m.journey[field]
        m.journey[field] = nil
        d:check(pickup, "timer")
        m.journey[field] = previous
    end
    m.journey.travel = 341
    d:check(pickup, "timer")
    m.journey.travel = 340
    assert(d:check(pickup).requires.slack == 0)
    m.journey.travel, m.limit = 200, 0
    d:check(pickup, "timer")
    m.limit, d.gates[257] = 900, nil
    d:check(pickup, "manual")
    d.gates[257], d.risk = m, 257
    d:check(pickup, "loss")
    d.risk, d.on[257], d.elapsed[257] = nil, true, 100
    d.f:fire("QUEST_ACCEPTED", 257)
    local objective = kill(257, 1194)
    local live = d:review(accept(484), objective)
    assert(live.selected.quest == 257 and live.reason == "priority" and d.visit:Current(live))
    assert(live.selected.action.requires.slack == 40)
    d.elapsed[257] = 141
    assert(not d.visit:Current(live))
    local expired = d:review(accept(484), objective)
    assert(expired.state == "manual" and expired.reason == "timer" and not expired.selected)
    d.elapsed[257] = 10 -- older sample cannot extend this attempt
    d:check(objective, "timer")
    d.elapsed[257] = nil
    d:check(objective, "timer")
    d.f:fire("QUEST_ACCEPTED", 257)
    d.elapsed[257] = 10
    d:check(objective)
    d.ready[257] = true
    d.elapsed[257] = 901
    d:check(turn(257), "timer")
    d.failed[257] = true
    assert(d:review(turn(257)).rows[1].reason == "failed")
    d:check(accept(654), "starter")
    d.items[8524] = 1
    d.gates[654].journey.group = false
    d:check(accept(654), "timer")
    d.gates[654].journey.group = true
    assert(d:check(accept(654)).requires.starter == 8524)
    d.gates[654].starter = 1307
    d:check(accept(654), "starter")
    if suffix == "" then print("Timed | 257 ready 760/900s | 40s slack then blocked | 654 requires item 8524 and readiness") end
end

local function mechanics(suffix)
    local d = setup(suffix)
    local m = d.gates
    d:check(accept(123), "starter")
    d.items[1307] = 1
    d:check(accept(123))
    d.on[123], d.ready[123], d.items[1307] = true, true, 0
    d:check(turn(123)) -- consumed starter is no longer needed
    d:check(accept(155))
    m[155].escort.group = false
    d:check(accept(155), "escort")
    m[155].escort.group, d.on[155] = true, true
    m[155].escort.stage = "underway"
    local escort = d:review(accept(484), accept(155))
    assert(not escort.selected and escort.reason == "escort" and escort.manual:find("escort"))
    d.ready[155] = true
    d:check(turn(155), "escort")
    m[155].escort.stage = "arrived"
    assert(d:review(accept(484), turn(155)).selected.quest == 155)
    d.failed[155] = true
    assert(d:review(turn(155)).rows[1].reason == "failed")
    local use = { kind = "useItem", quest = 1689, objective = 1, item = 6928 }
    d.on[1689] = true
    d:check(use, "items")
    d.items[6928] = 1
    d:check(use)
    d:check(kill(1689, 5676), "summon")
    m[1689].summon.present, m[1689].summon.reachable = true, true
    d:check(use, "summon")
    d:check(kill(1689, 5676))
    d.on[1068], d.on[81838] = true, true
    local patrol = kill(1068, 4074, 2)
    d:check(patrol, "sighting")
    m[1068].patrol.seenAt, m[1068].patrol.alive, m[1068].patrol.reachable = d.f.now, true, true
    d:check(patrol)
    d.f.now = d.f.now + 1
    d:check(patrol, "sighting")
    local rare = d:review(kill(81838, 221333))
    assert(rare.rows[1].reason == "sighting" and not rare.selected and rare.rows[1].manual:find("reachable"))
    d:check(accept(5344), "pvp")
    d.f.pvp = true
    d:check(accept(5344), "pvp")
    m[5344].pvp = true
    d.e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("pvp defer")
    d:check(accept(5344), "pvpDeferred")
    d.e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("pvp allow")
    d.e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("scope 1429")
    d:check(accept(5344), "scope")
    local function placed(a)
        local fact = d.inspect(a)
        fact.zone = 1429
        return fact
    end
    assert(d.ns.Actions.Check(accept(5344), placed).state == "feasible")
    d.e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("scope world")
    local flagged = d:check(accept(5344))
    d.f.pvp = false
    assert(not d.ns.Recovery.Current(flagged))
    d.standing = 3
    d:check(accept(484), "reputation")
    d.standing, d.account = 4, true
    d:check(accept(484), "reputation")
    d.account = false
    d:check(accept(484))
    local season = m[1468].seasonal
    m[1468].seasonal = nil
    d:check(accept(1468), "seasonal")
    m[1468].seasonal = season
    season.opens = d.f.now + 1
    d:check(accept(1468), "seasonal")
    d.f.now = d.f.now + 1
    d:check(accept(1468))
    season.closes = d.f.now + 760
    d:check(accept(1468), "seasonal")
    m[484].unsupported = true
    local manual = d:review(accept(484))
    assert(manual.state == "manual" and manual.rows[1].manual:find("manually"))
    local offset = #d.f.captures
    d.e.SlashCmdList.POLESTARCOMPLETIONIST("recovery 654")
    assert(d.f.captures[offset + 1]:find("timer") and d.f.captures[offset + 1]:find("bags"))
    d.f.locale = "deDE"
    d.e.SlashCmdList.POLESTARCOMPLETIONIST("recovery 654")
    assert(d.f.captures[offset + 2]:find("Zeitlimit") and d.f.captures[offset + 2]:find("Taschen"))
    assert(d:review(accept(484)).rows[1].manual:find("manuell"))
end

local function interruptions(suffix)
    local d = setup(suffix)
    local a, b, f = accept(123), accept(484), d.f
    d.items[1307], d.prices[123], d.prices[484] = 1, 100, 100
    local first = d:review(b, a)
    assert(first.rows[1].quest == 123 and first.selected.quest == 123 and d.visit:Current(first))
    d.prices[484] = 50
    for _ = 1, 12 do
        f.now = f.now + 2
        local held = d:review(a, b)
        assert(held.selected.quest == 123 and held.reason == "stable" and not d.visit:Current(first))
    end
    f.now = f.now + 6
    d.prices[484] = 81
    assert(d:review(b, a).selected.quest == 123)
    d.prices[484] = 80
    d.e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("stability steady")
    assert(d:review(a, b).selected.quest == 123)
    d.e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("stability flexible")
    assert(d:review(a, b).selected.quest == 484)
    d.prices[123] = 1
    local old = d:review(a, b)
    assert(old.selected.quest == 484)
    local frozen = d.inspect(a)
    d.map = 1436
    f:fire("PLAYER_MAP_CHANGED", 1429, d.map)
    assert(not d.visit:Current(old))
    assert(d.ns.Actions.Check(a, function() return frozen end).reason == "stale")
    local moved = d:review(b, a)
    assert(moved.selected.quest == 123 and moved.reason == "relocated")
    d.risk = 123
    assert(d:review(b, a).selected.quest == 484)
    d.risk, d.taxi = nil, true
    f:fire("PLAYER_CONTROL_LOST")
    assert(d:review(b).reason == "position")
    d.taxi, f.dead = false, true
    f:fire("PLAYER_DEAD")
    d:check(a, "dead")
    f:fire("PLAYER_ALIVE") -- released as ghost
    assert(d:review(a).reason == "dead")
    f.dead = false
    f:fire("PLAYER_UNGHOST")
    local live = d:review(a)
    assert(d.visit:Current(live))
    f.connected = false
    assert(not d.visit:Current(live) and d:review(a).reason == "offline")
    f.connected = true
    f:fire("PLAYER_LEAVING_WORLD")
    assert(d:review(a).reason == "offline")
    f:fire("PLAYER_ENTERING_WORLD", false, false)
    local online = d:review(b)
    assert(d.visit:Current(online))
    f:fire("PARTY_INVITE_REQUEST", "private")
    assert(not d.visit:Current(online) and d:review(b).reason == "invite")
    f:fire("PARTY_INVITE_CANCEL")
    d:check(b)
    f:fire("PARTY_INVITE_REQUEST")
    f:fire("GROUP_JOINED")
    d:check(b)
    f:fire("CONFIRM_SUMMON")
    assert(d:review(b).reason == "transport")
    f:fire("CANCEL_SUMMON")
    d:check(b)
    local report, why = d.visit:Review({ a }, function(copy)
        local facts = d.inspect(copy)
        f:fire("QUEST_LOG_UPDATE")
        return facts
    end)
    assert(not report and why == "changed")
    assert(not d:review(a, a) and not d.visit:Review({ [9] = a }, d.inspect))
    assert(not d:review({ kind = "defer", quest = 123, reason = "unknown" }))
    assert(d:review().state == "resolved")
    local step = d.visit:Begin({ b, a }, d.inspect)
    assert(step() == false)
    f.now = f.now + 1
    assert(select(2, step()) == "changed" and select(2, step()) == "closed")
    step = d.visit:Begin({ b, a }, d.inspect)
    assert(step() == false and step() == false)
    assert(d:review(a).selected and select(2, step()) == "changed")
    step = d.visit:Begin({ b, a }, d.inspect)
    assert(step() == false and step() == false)
    assert(d.visit:Current(step()) and select(2, step()) == "closed")
    d = setup(suffix)
    d.items[1307], d.prices[123], d.prices[484] = 1, 50, 50
    assert(d:review(b, a).selected.quest == 123)
    d.f.now, d.prices[484] = d.f.now + 40, 36
    assert(d:review(b, a).selected.quest == 123) -- 28% but only 14 seconds
    d.prices[484] = 35
    assert(d:review(b, a).selected.quest == 484)
end

local function reconcile(suffix)
    local d = setup(suffix)
    local a, b, f = turn(123), accept(484), d.f
    d.on[123], d.ready[123] = true, true
    local active = d:review(b, a)
    assert(active.selected.quest == 123)
    f.flags[484] = true
    f:fire("QUEST_TURNED_IN", 484)
    local ahead = d:review(b, a)
    assert(not d.visit:Current(active) and ahead.rows[2].state == "resolved" and ahead.selected.quest == 123)
    d.on[123], d.items[1307] = false, 1
    f:fire("QUEST_REMOVED", 123)
    assert(d:review(a).reason == "removed")
    assert(d:review(b).state == "resolved")
    d:check(accept(123), "removed")
    assert(d:review(accept(123)).reason == "removed")
    f:fire("QUEST_LOG_UPDATE")
    d.consent[123] = true
    assert(d:review(accept(123)).selected.quest == 123)
    d.on[123] = true
    f:fire("QUEST_ACCEPTED", 123)
    assert(not d.c.Read("flags", 123).removed)
    d.e.C_QuestLog.IsQuestDisabledForSession = function() return true end
    d:check(a, "disabled")
    d.e.C_QuestLog.IsQuestDisabledForSession = function() return false end
    local untimed = d:check(a)
    d.e.C_QuestLog.GetTimeAllowed = function() return 900 end
    assert(not d.ns.Recovery.Current(untimed))
    d:check(a, "timer")
    d.on[123], f.flags[123] = false, true
    f:fire("QUEST_TURNED_IN", 123)
    f:fire("QUEST_REMOVED", 123) -- credit wins in either event order
    assert(d:review(a, b).state == "resolved")
    f.flags[123] = false
    assert(d:review(a, b).state == "resolved")
end

local function conflicts(suffix)
    local d = setup(suffix)
    local a, b = kill(257, 1194), accept(484)
    d.on[257], d.elapsed[257] = true, 100
    local report, why = d.visit:Review({ a, b }, function(copy)
        if copy.quest == 484 then d.elapsed[257] = 899 end
        return d.inspect(copy)
    end)
    assert(not report and why == "changed")
    d.f:fire("QUEST_ACCEPTED", 257)
    d.ns.QuestData.Lookup = function() return nil, "unresolved" end
    d.gates[257].limit = 0
    d:check(a, "timer")
    d.elapsed[257] = nil
    d:check(a, "timer")
    d.e.C_QuestLog.GetTimeAllowed = nil
    d:check(a, "timer")
    assert(d:review(b, a).reason == "timer")
    d.e.C_QuestLog.IsQuestFlaggedCompleted = function(q) if q ~= 257 then return false end end
    assert(not d:review(b, a).selected)

    d = setup(suffix)
    d.on[257], d.elapsed[257], d.on[155], d.ready[155] = true, 100, true, true
    d.gates[155].escort.stage = "arrived"
    local conflict = d:review(a, b, turn(155))
    assert(conflict.state == "manual" and not conflict.selected)
    d = setup(suffix)
    report, why = d.visit:Review({ accept(257), b }, function(copy)
        if copy.quest == 484 then d.f.dead = true end
        return d.inspect(copy)
    end)
    assert(not report and why == "changed")
end

local function publication(suffix)
    local d = setup(suffix)
    local frame, s, e = {}, d.ns.Scheduler, d.e
    local calls = 0
    local function forbidden() calls = calls + 1 end
    e.AcceptQuest, e.AcceptGroup, e.DeclineGroup, e.ConfirmSummon = forbidden, forbidden, forbidden, forbidden
    e.CreateFrame = function() return frame end
    e.debugprofilestop = function() return 0 end
    function frame.RegisterEvent() return true end
    function frame:SetScript(name, fn) self[name] = fn end
    function frame.UnregisterAllEvents() end
    assert(s.Start(function(changes, draft)
        assert(changes.log or changes.recovery)
        draft.action = accept(257)
        return true
    end, d.inspect))
    s.Invalidate("log")
    frame:OnUpdate()
    local first, _, current = s.Plan()
    assert(current and first.action.requires.slack == 140)
    d.f.now = d.f.now + 1
    assert(not select(3, s.Plan()))
    d.gates[257].journey.ready = false
    frame:OnEvent("GROUP_ROSTER_UPDATE")
    frame:OnUpdate()
    assert(s.Status().refusal == "timer" and s.Plan() == first and not select(3, s.Plan()))
    d.gates[257].journey.ready = true
    d.f.dead = true
    d.f:fire("PLAYER_DEAD")
    frame:OnEvent("PLAYER_DEAD")
    frame:OnUpdate()
    assert(s.Status().refusal == "dead" and not select(3, s.Plan()))
    d.f.dead = false
    d.f:fire("PLAYER_UNGHOST")
    frame:OnEvent("PLAYER_UNGHOST")
    frame:OnUpdate()
    assert(select(3, s.Plan()) and s.Plan() ~= first and not frame.OnUpdate and calls == 0)
    s.Stop()
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    timed(suffix)
    mechanics(suffix)
    interruptions(suffix)
    reconcile(suffix)
    conflicts(suffix)
    publication(suffix)
end
print("PASS: both manifests, recovery, interruptions, stale plans, commitment conflicts and manual mechanics (mock)")

if arg[2] == "--bench" then
    local d = setup("")
    d.items[1307], d.items[8524] = 1, 1
    d.f.pvp, d.gates[5344].pvp = true, true
    local requests = { accept(257), accept(654), accept(123), accept(155), accept(5344),
        accept(484), accept(1468), accept(1689) }
    local times, steps, over = {}, {}, 0
    for i = 1, 500 do
        local start = os.clock()
        local step = d.visit:Begin(requests, d.inspect)
        local result
        repeat
            local before = os.clock()
            result = step()
            local ms = (os.clock() - before) * 1000
            steps[#steps + 1] = ms
            if ms > 0.75 then over = over + 1 end
        until result ~= false
        times[i] = (os.clock() - start) * 1000
        assert(result.selected.quest == 123 and #result.rows == 8)
    end
    table.sort(times)
    table.sort(steps)
    assert(#steps == 4500)
    print(("8 actions x 500 | median %.3f ms | p95 %.3f | max %.3f"):format(times[250], times[475], times[500]))
    print(("4500 steps | median %.3f ms | p95 %.3f | max %.3f | >0.75 ms %d"):format(
        steps[2250], steps[4275], steps[4500], over))
end

-- Source IDs and counts are checked by verify_objectives.py. Live objective
-- types, player progress, chances, camp access and all times are simulated.
local fixtures = {
    -- quest, slot, kind, target, required, source type, source ID
    { 91723, 1, "kill", 476, 8, "npc", 476 },
    { 47, 1, "drop", 773, 10, "npc", 476 },
    { 60, 1, "drop", 772, 8, "npc", 476 },
    { 47, 1, "drop", 773, 10, "npc", 327 },
    { 60, 1, "drop", 772, 8, "npc", 327 },
    { 87, 1, "drop", 981, 1, "npc", 327 },
    { 76, 1, "explore", 0, 1, "none", 0 },
    { 91732, 1, "object", 247816, 4, "object", 562114 },
    { 91772, 1, "object", 563442, 6, "object", 563442 },
    { 97045, 1, "interact", 267678, 1, "npc", 267678 },
}
if arg[2] == "--facts" then
    for _, row in ipairs(fixtures) do print(unpack(row)) end
    return
end

local fixture = dofile("tests/fixtures/character.lua")
local area = "zone/1429"
local types = { kill = "monster", drop = "item", object = "object", explore = "event", interact = "event" }
local function setup(suffix, ids)
    local character, f, env, ledger, ns = fixture(suffix)
    f:login()
    local work, rows, active = {}, {}, {}
    for _, i in ipairs(ids) do
        local q, slot, kind, target, need = unpack(fixtures[i])
        work[#work + 1] = { quest = q, slot = slot, kind = kind, target = target, item = q == 91732 }
        active[q] = true
        rows[q] = { type = q == 91732 and "item" or types[kind], numRequired = need,
            numFulfilled = 0, finished = false }
    end
    env.C_QuestLog.IsOnQuest = function(q) return active[q] == true end
    env.C_QuestLog.IsQuestDisabledForSession = function(q) return f.disabled == q end
    env.C_QuestLog.ReadyForTurnIn = function() return false end
    env.C_QuestLog.IsComplete = function() return false end
    env.C_QuestLog.GetQuestObjectives = function(q) return { rows[q] } end
    ledger.Rules = function() return { complete = true } end
    local v = assert(ns.Objectives.New(area, work))
    local d = { v = v, active = active, rows = rows, f = f, work = work, ns = ns, env = env,
        scene = { area = area, inside = 0 } }
    function d.inspect(a, q, slot)
        assert(a == area and slot == 1)
        return ns.Readiness.Observe(q, { current = true, matches = true, lossClear = q ~= d.unsafe, access = true })
    end
    function d:review(camps)
        self.scene.serial, self.scene.at = character.Stamp()
        self.scene.camps = camps
        return v:Review(self.scene, self.inspect)
    end
    function d.update(_, q, n, done)
        rows[q].numFulfilled, rows[q].finished = n, done == true
        f:fire("QUEST_WATCH_UPDATE", q)
    end
    return d
end

local function method(index, ...)
    local row = fixtures[index]
    local s = { kind = row[6], id = row[7], shared = true, current = true, feasible = true,
        available = 5, seconds = 2, difficulty = 1.5, respawn = 3, credits = {} }
    for _, i in ipairs({ index, ... }) do
        local q, slot, kind, target = unpack(fixtures[i])
        assert(s.kind == fixtures[i][6] and s.id == fixtures[i][7])
        local c = { quest = q, slot = slot, target = target, matches = true }
        if kind == "drop" then c.low, c.high, c.misses = 0.5, 0.8, 0 end
        if q == 91732 then c.low, c.high, c.misses = 1, 1, 0 end
        s.credits[#s.credits + 1] = c
    end
    return s
end

local function door(cave, seconds)
    return { current = true, verified = true, lossClear = true, door = cave + 100, cave = cave, seconds = seconds }
end

local function camp(id, cave, ...)
    return { id = id, cave = cave, feasible = true, current = true, sources = { ... },
        path = { current = true, verified = true, via = 0, seconds = 10, entrance = cave + 100 },
        exit = cave ~= 0 and door(cave, 20) or nil }
end

local function overlap(suffix)
    local d = setup(suffix, { 1, 2, 3 })
    d:update(47, 8)
    d:update(60, 6)
    local s = method(1, 2, 3)
    s.credits[2].low, s.credits[2].high = 0.25, 0.5
    local mine = camp(1, 54, s)
    local report = assert(d:review({ mine }))
    local pick = report.selected
    assert(#report.rows == 3 and pick.count == 3 and pick.groups[1].attempts == 8)
    assert(pick.work == 24 and pick.wait == 9 and pick.travel == 30 and pick.total == 63)
    assert(pick.groups[1].separate == 20 and pick.groups[1].optimistic == 8)
    assert(report.rows[1].quest == 47 and report.rows[1].remaining == 2 and pick.score == 21)
    s.shared = false
    local separate = d:review({ mine }).selected
    assert(separate.groups[1].attempts == 20 and separate.total == 135)
    s.shared = nil
    assert(d:review({ mine }).state == "held")
    s.shared = true
    -- Same NPC alone does not establish a current source or a chance.
    s.credits[2].low, s.credits[3].matches = nil, false
    local only = d:review({ mine }).selected
    assert(only.count == 1 and only.groups[1].credits[1].reason == "chance")
    assert(only.groups[1].credits[2].reason == "target")
    assert(d.rows[47].numFulfilled == 8 and d.rows[91723].numFulfilled == 0)
    if suffix == "" then print("Jasperlode | 3 objectives | 8 shared vs 20 separate attempts | 63s vs 135s") end
end

local function mixed(suffix)
    local d = setup(suffix, { 1, 2, 3, 7, 8, 9, 10 })
    d.rows[76].numRequired = 0
    local m = camp(1, 54, method(8), method(7), method(1, 2, 3))
    local other = camp(2, 0, method(9), method(10))
    local r = d:review({ other, m })
    assert(#r.rows == 7 and #r.camps == 2 and r.remaining == 7)
    assert(r.camps[1].count == 5 and r.camps[1].groups[1].attempts == 1)
    assert(r.camps[1].groups[3].id == 562114 and r.camps[1].groups[3].attempts == 4)
    assert(r.camps[2].count == 2 and r.camps[2].groups[1].id == 267678)
    assert(r.camps[2].groups[2].id == 563442 and r.camps[2].groups[2].attempts == 6)
    d:update(76, 0, true)
    d:update(91732, 3)
    d.unsafe, d.active[97045] = 91772, false
    local partial = d:review({ m, other })
    assert(partial.remaining == 6 and partial.selected.count == 4)
    assert(partial.camps[2].reason == "noWork" and partial.rows[3].state == "resolved")
    assert(partial.selected.groups[3].attempts == 1 and r.camps[1].groups[3].attempts == 4)
    d.rows[91723].type, d.rows[60].numRequired = "item", 0
    local changed = d:review({ m, other })
    assert(changed.selected.count == 2 and changed.rows[2].reason == "counts")
end

local function locations(suffix, emit)
    local d = setup(suffix, { 2, 3, 6 })
    d:update(47, 9)
    d:update(60, 7)
    local a = camp(2, 54, method(2, 3))
    local b = camp(1, 57, method(4, 5, 6))
    b.path.seconds = 40
    local function review(step, camps)
        local result = assert(d:review(camps))
        if emit then
            local pick = result.selected
            emit("mines", step, ("camp=%d npc=%d objectives=%d score=%g camp1Reason=%s"):format(
                pick.id, pick.groups[1].id, pick.count, pick.score, result.camps[1].reason or "-"))
        end
        return result
    end
    local first = review("longer-approach", { b, a })
    assert(first.selected.id == 2 and first.selected.score == 18)
    assert(first.rows[1].locations == 2 and first.rows[3].locations == 1)
    b.path.seconds = 10
    assert(review("equal-approach", { a, b }).selected.id == 1) -- Goldtooth also offers 87
    b.sources[1].difficulty = 7
    assert(d:review({ b, a }).selected.id == 2)
    b.sources[1].difficulty, b.sources[1].available, b.sources[1].respawn = 1, 0, 40
    assert(d:review({ a, b }).selected.id == 2)
    b.sources[1].respawn = 0
    b.sources[1].credits[1].low = 0.01
    assert(d:review({ b, a }).selected.id == 2)
    b.sources[1].credits[1].low = 0.5
    b.exit.seconds = 200
    assert(d:review({ b, a }).selected.id == 2)
    b.exit = nil
    assert(review("missing-exit", { b, a }).camps[1].reason == "exit")
    b.exit = door(57, 20)
    b.path.entrance = nil
    assert(d:review({ a, b }).camps[1].reason == "entrance")
end

local function commitment(suffix)
    local d = setup(suffix, { 2 })
    d:update(47, 8)
    local a, b = camp(1, 54, method(2)), camp(2, 57, method(4))
    local quote = a.sources[1].credits[1]
    local r = d:review({ b, a })
    assert(r.selected.id == 1 and d.v:Commit(r) and not d.v:Commit(r))
    b.path.seconds = 1
    d:update(47, 9)
    local partial = d:review({ a, b })
    assert(partial.selected.id == 1 and partial.reason == "committed" and partial.rows[1].remaining == 1)
    assert(r.rows[1].remaining == 2 and r.selected.groups[1].attempts == 4)
    -- Three observed empty trials remain plausible at p=0.5. Polling is
    -- never a trial. The fourth miss crosses the explicit 10% review point.
    quote.misses = 3
    for _ = 1, 10 do assert(d:review({ a, b }).selected.id == 1) end
    quote.misses = 4
    local dry = d:review({ b, a })
    assert(dry.selected.id == 2 and dry.reason == "diverged")
    assert(dry.camps[1].groups[1].credits[1].dry == 0.0625 and d.rows[47].numFulfilled == 9)
    assert(d.v:Commit(dry))
    quote.misses, b.feasible = 0, false
    local fallback = d:review({ a, b })
    assert(fallback.selected.id == 1 and fallback.reason == "infeasible")
    assert(d.v:Commit(fallback))
    d:update(47, 8)
    b.feasible = true
    local reduced = d:review({ a, b })
    assert(reduced.reason == "diverged" and reduced.selected.id == 2)
    assert(d.v:Commit(reduced))
    d:update(47, 10, true)
    assert(d:review({ a, b }).state == "complete")
    if suffix == "" then print("Drop replay | 8/10 -> 9/10 | keep after 3 misses | recheck after 4 | 10/10 observed") end
end

local function randomLoot(suffix)
    local d = setup(suffix, { 1, 2 })
    local site = camp(1, 54, method(1, 2))
    local drop = site.sources[1].credits[2]
    drop.high = drop.low
    local report = d:review({ site })
    assert(d.v:Commit(report) and report.selected.groups[1].attempts == 20)
    -- Seeded independent trials. Killing the eighth NPC finishes only the
    -- kill objective. The shared source remains useful until item ten.
    local seed, items = 22, 0
    for trial = 1, 17 do
        seed = (seed * 48271) % 2147483647
        if seed / 2147483647 < drop.low then
            items, drop.misses = items + 1, 0
            d:update(47, items, items == 10)
        else drop.misses = drop.misses + 1 end
        if trial <= 8 then d:update(91723, trial, trial == 8) end
        report = d:review({ site })
        if trial == 8 then
            assert(report.reason == "progress" and report.selected.count == 1 and items == 5)
            assert(d.v:Commit(report))
        end
        if trial < 17 then
            assert(report.rows[1].remaining == 10 - items and report.state == "feasible")
        end
    end
    assert(items == 10 and report.state == "complete")
end

local function exits(suffix)
    local d = setup(suffix, { 2 })
    d.scene.inside = 54
    local a, b = camp(1, 54, method(2)), camp(2, 57, method(4))
    local r = d:review({ a, b })
    assert(r.selected.id == 1 and r.first == "camp" and r.camps[2].reason == "exit")
    assert(d.v:Commit(r))
    a.feasible = false
    assert(d:review({ a, b }).state == "held")
    d.scene.exit = door(54, 35)
    local wrong = d:review({ a, b })
    assert(wrong.state == "exit" and not wrong.selected and wrong.camps[2].reason == "path")
    b.path.via = 154
    local cross = d:review({ a, b })
    assert(cross.first == "exit" and cross.exit.door == 154 and cross.selected.id == 2)
    assert(cross.selected.entrance == 157 and cross.selected.travel == 65)
    d:update(47, 10, true)
    local done = d:review({ a, b })
    assert(done.state == "exit" and done.exit.seconds == 35 and done.remaining == 0)
    d.scene.exit.lossClear = nil
    assert(d:review({ a, b }).state == "held")
    d.scene.exit.lossClear = true
    d.scene.exit.cave = 57
    assert(d:review({ a, b }).state == "held")
    d.scene.inside = nil
    local missing, why = d:review({ a, b })
    assert(not missing and why == "position")
end

local function safeguards(suffix)
    local d = setup(suffix, { 1, 2, 3 })
    local a, b = camp(1, 54, method(1, 2, 3)), camp(2, 54, method(3, 2, 1))
    for _, site in ipairs({ a, b }) do
        site.sources[1].shared = false
        for _, c in ipairs(site.sources[1].credits) do
            if c.quest == 47 then c.low = 0.0909 elseif c.quest == 60 then c.low = 0.66 end
        end
    end
    local tied = d:review({ b, a })
    assert(tied.selected.id == 1 and tied.camps[1].score == tied.camps[2].score)
    assert(d:review({ a, b }).selected.id == 1 and not d.v:Commit(tied))
    a, b = camp(1, 54, method(1, 2)), camp(2, 54, method(1))
    a.sources[1].credits[2].misses = 4
    local kill = d:review({ b, a })
    assert(kill.selected.count == 1 and d.v:Commit(kill))
    b.path.seconds = 0
    assert(d:review({ a, b }).selected.id == 1) -- already held drop cannot break commitment
    d.f.disabled = 91723
    assert(d:review({ a, b }).state == "held")
    d.f.disabled = nil
    d.rows[91723].type, d.rows[91723].finished = "item", true
    local conflict = d:review({ a })
    assert(conflict.state == "held" and conflict.rows[3].reason == "conflict")
    d.rows[91723].type, d.rows[91723].finished = "monster", false
    local fresh = d:review({ b })
    d.f:fire("QUEST_WATCH_UPDATE", 91723)
    assert(not d.v:Commit(fresh))
    local stale, reason = d.v:Review(d.scene, d.inspect)
    assert(not stale and reason == "stale")
    local original = d.inspect
    d.inspect = function(...)
        local facts = original(...)
        d.f:fire("QUEST_WATCH_UPDATE", 91723)
        return facts
    end
    local changed, why = d:review({ a })
    assert(not changed and why == "changed")
    d.inspect = function() error("unavailable") end
    assert(d:review({ a }).state == "held")
    d.inspect = original
    assert(not d.ns.Objectives.New(area, { d.work[1], d.work[1] }))
    assert(not d.ns.Objectives.New(area, { [17] = d.work[1] }))
    assert(not d:review({ a, a }) and not d:review({ [9] = a }))
    assert(not d:review({ camp(1, 54, method(2, 2)) }))
    assert(not d:review({ camp(1, 54, method(2), method(4)) }))
    local s = method(2)
    local c, mine = s.credits[1], camp(1, 54, s)
    for _, bad in ipairs({ 0, -1, 0/0, 0.9, math.huge }) do
        c.low = bad
        assert(d:review({ mine }).state == "held")
    end
    c.low, s.respawn = 0.5, nil
    assert(d:review({ mine }).state == "held")
    s.respawn, s.seconds = 0, math.huge
    assert(d:review({ mine }).state == "held")
    s.seconds, mine.path.verified = 1, false
    assert(d:review({ mine }).state == "held")
    mine.path.verified, c.target = true, 772
    assert(d:review({ mine }).state == "held")
end

local function incremental(suffix)
    local d = setup(suffix, { 1, 2 })
    local a, b = camp(1, 54, method(1, 2)), camp(2, 57, method(4))
    local reference = assert(d:review({ a, b }))
    local old = assert(d.v:Begin(d.scene, d.inspect))
    assert(old() == false and not d.v:Commit(reference))
    local step = assert(d.v:Begin(d.scene, d.inspect))
    local report, why = old()
    assert(not report and why == "changed")
    for _ = 1, 4 do assert(step() == false) end
    d:update(47, 1)
    report, why = step()
    assert(not report and why == "changed")
    d.scene.serial, d.scene.at = d.ns.Character.Stamp()
    step = assert(d.v:Begin(d.scene, d.inspect))
    for _ = 1, 4 do assert(step() == false) end
    report = step()
    assert(report.rows[1].remaining == 9 and reference.rows[1].remaining == 10)
    assert(d.v:Commit(report) and not step())
    step = assert(d.v:Begin(d.scene, d.inspect))
    d.f.now = d.f.now + 1
    report, why = step()
    assert(not report and why == "changed")
end

local function eightCamps(suffix)
    local d = setup(suffix, { 1, 2, 3, 6, 7, 8, 9, 10 })
    d.scene.camps = {}
    for i = 1, 8 do
        d.scene.camps[i] = camp(i, 0, method(1, 2, 3), method(6), method(7), method(8), method(9), method(10))
    end
    return d
end

local function bench()
    local d = eightCamps("")
    local times, slices = {}, {}
    for i = 1, 500 do
        local start = os.clock()
        d.scene.serial, d.scene.at = d.ns.Character.Stamp()
        local step = assert(d.v:Begin(d.scene, d.inspect))
        local result
        repeat
            local now = os.clock()
            result = step()
            slices[#slices + 1] = (os.clock() - now) * 1000
        until result ~= false
        times[i] = (os.clock() - start) * 1000
        assert(result.selected.id == 1 and result.selected.count == 8 and #result.camps == 8)
    end
    table.sort(times)
    table.sort(slices)
    assert(#slices == 8500)
    print(("8 camps x 8 objectives | 500 reviews | median %.3f, p95 %.3f, max %.3f CPU ms"):format(
        times[250], times[475], times[500]))
    print(("8500 steps | median %.3f, p95 %.3f, max %.3f CPU ms"):format(slices[4250], slices[8075], slices[8500]))
end

-- Measure the complete event and scheduler callbacks, including staged setup
-- and publication. Drive the same simulated 8-camp workload through the scheduler.
local function scheduled(suffix, emit)
    local d = eightCamps(suffix)
    local scheduler = d.ns.Scheduler
    local frame = { events = {}, RegisterEvent = d.f.RegisterEvent }
    function frame:SetScript(name, fn) self[name] = fn end
    function frame:UnregisterAllEvents() self.events = {} end
    local function ms() return os.clock() * 1000 end
    d.env.debugprofilestop = ms
    d.env.CreateFrame = function() return frame end
    assert(scheduler.Start(function(changes, draft)
        if not draft.step then
            assert(#changes.quests == 1 and changes.quests[1] == 47)
            d.scene.serial, d.scene.at = d.ns.Character.Stamp()
            draft.step = assert(d.v:Begin(d.scene, d.inspect))
        end
        local result = draft.step()
        if result == false then return false end
        draft.report, draft.step = assert(result), nil
        return true
    end))
    assert(frame.events.QUEST_WATCH_UPDATE and not frame.OnUpdate)
    local interval = 1000 / 60
    for i = 1, 200 do
        local previous, old = scheduler.Plan()
        local progress = i % 10
        d.rows[47].numFulfilled = progress
        local start = ms()
        d.f:fire("QUEST_WATCH_UPDATE", 47)
        frame:OnEvent("QUEST_WATCH_UPDATE", 47)
        local cpu = ms() - start
        -- Event just after a frame. Wait one interval before each callback,
        -- allowing for an overlong callback to delay the next frame.
        local latency, frames = math.max(interval, cpu), 0
        while frame.OnUpdate do
            local plan, token, current = scheduler.Plan()
            assert(plan == previous and token == old and not current and frames < 17)
            local before = ms()
            frame:OnUpdate(1 / 60)
            local elapsed = ms() - before
            frames, cpu = frames + 1, cpu + elapsed
            latency = latency + (frame.OnUpdate and math.max(interval, elapsed) or elapsed)
            emit("localSlice", elapsed)
        end
        local plan, token, current = scheduler.Plan()
        assert(current and token ~= old and plan ~= previous and scheduler.Status().totalSteps == i * 17)
        local result = plan.report
        assert(#result.rows == 8 and result.rows[1].quest == 47 and result.rows[1].remaining == 10 - progress)
        assert(#result.camps == 8 and result.selected.id == 1 and result.selected.count == 8)
        emit("localCPU", cpu)
        emit("localFrames", frames)
        emit("local60", latency)
    end
    scheduler.Stop()
    assert(not frame.OnUpdate and not frame.OnEvent and not next(frame.events))
end

if ... == "performance" then return scheduled end
if ... == "baseline" then return locations end

for _, suffix in ipairs({ "", "_Camelot" }) do
    overlap(suffix)
    mixed(suffix)
    locations(suffix)
    commitment(suffix)
    randomLoot(suffix)
    exits(suffix)
    safeguards(suffix)
    incremental(suffix)
end
if arg[2] == "--bench" then bench() end
print("PASS: both manifests, shared attempts, drop uncertainty, alternate camps, exits, partial credit and commitment")

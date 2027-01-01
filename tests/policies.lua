-- Explicit offline driver only. The three IDs come from tests/planner.lua.
-- All rules, prices, shared location and fixture travel points are synthetic.
local fixture = dofile("tests/fixtures/character.lua")
local bench = arg[2] == "--bench"
local function ms() return os.clock() * 1000 end
local function sample(label, value)
    if bench then print("PC37", label, ("%.6f"):format(value)) end
end

local function setup(suffix)
    local c, f, env, ledger, ns = fixture(suffix)
    f:login()
    local frame, stats = {}, { writes = 0, books = 0, steps = 0, checks = 0, sink = 0, frames = 0 }
    env.CreateFrame = function()
        stats.frames = stats.frames + 1
        return frame
    end
    function frame.RegisterEvent() return true end
    function frame:SetScript(name, fn) self[name] = fn end
    function frame.UnregisterAllEvents() end
    env.UnitOnTaxi = function() return false end
    local clock = 0
    env.debugprofilestop = function()
        if stats.timed then return ms() end
        clock = clock + 0.75 -- deterministic one-step yields, outside timing runs
        return clock
    end
    local function forbidden()
        stats.writes = stats.writes + 1
        error("write during dry run")
    end
    ns.Guide.Update = forbidden
    env.Polestar = { API = { version = 1, ReplaceSteps = forbidden }, RegisterGuide = forbidden,
        Lookup = { RegisterPlanner = forbidden, BuildGuide = forbidden }, Engine = { SetGuide = forbidden },
        Nav = { API = { version = 1, Navigate = forbidden, Cancel = forbidden } } }
    env.C_Map = { SetUserWaypoint = forbidden, ClearUserWaypoint = forbidden }

    local book, make = nil, ledger.New
    function ledger.New(...)
        stats.books = stats.books + 1
        book = make(...)
        return book
    end
    -- Freeze the actual book and store at the end of observation. Even an
    -- assignment of the same value to an existing field trips the write trap.
    local function freeze(t)
        local fields = {}
        for k, v in pairs(t) do
            if type(v) == "table" then freeze(v) end
            fields[k], t[k] = v, nil
        end
        setmetatable(t, { __index = fields, __newindex = forbidden })
    end

    local serial, at = c.Stamp()
    local identity = c.Read("identity")
    local who = { serial = serial, at = at, level = identity.level, side = identity.faction == "Alliance" and "A" }
    local function rules() return { complete = true, minLevel = 1, side = "A" } end
    local function observe(kind)
        assert(kind ~= "identity" and not stats.sealed)
        if kind == "flags" then
            return { active = false, completed = false, repeatable = false, sessionDisabled = false }
        end
    end
    local resolve, calls, active, snapshot = ns.Policies.Resolve, {}, "completionist"
    local function watch(id, fn)
        return function(...)
            assert(active == id, "inactive policy ran")
            calls[id] = (calls[id] or 0) + 1
            return fn(...)
        end
    end
    local function instrument(base)
        local out = {}
        for key, value in pairs(base) do
            out[key] = type(value) == "function" and watch(base.id, value) or value
        end
        return out
    end
    local spec = resolve()
    local toy = {}
    for key, value in pairs(spec) do toy[key] = value end
    toy.id, toy.version, toy.comparePairs, toy.rescueAfter = "toy", 2, false, 8
    local function check(read)
        local seen, when, level, side = read()
        assert(seen == serial and when == at and level == 1 and side == "A")
        assert(not snapshot or snapshot == read)
        snapshot = read
    end
    -- Deliberately prefer the most expensive task, no XP input or forecast
    -- of real leveling speed. Equal prices still require stable ID ties.
    function toy.Evaluate(read, q, _, ever, seconds)
        check(read)
        assert(not ever)
        if q ~= stats.defer then return -seconds end
    end
    function toy.Guard(_, q) return q ~= stats.veto end
    function toy.Terminal(_, total, credit)
        assert(total == 3 and credit == 0)
        return stats.terminal == true
    end
    function toy.Explain() return "toy" end
    local standard = instrument(spec)
    local evaluate = standard.Evaluate
    function standard.Evaluate(read, ...)
        check(read)
        return evaluate(read, ...)
    end
    local mock = instrument(toy)
    function ns.Policies.Resolve(key)
        if key == "toy" then return mock end
        local policy, why = resolve(key)
        assert(policy == spec)
        return standard, why
    end

    local plan, why = ns.Planner.New(3, rules, observe, "speedLeveling", who)
    assert(why == "unavailable" and plan:Stamp() == "completionist")
    who.level, who.side, who.serial = 0, "H", -1
    local function fact(n)
        return { current = true, safe = true, feasible = true, region = 0, zone = 1, area = 1,
            cost = { travel = n, combat = 0, waiting = 0, group = 0, revisit = 0 } }
    end
    -- Reverse insertion order on Camelot. The expensive row loses the
    -- two-way shortlist on both. Ties between the other two favor 298.
    local ids = suffix == "" and { 298, 301, 302 } or { 302, 301, 298 }
    for _, q in ipairs(ids) do assert(plan:Refresh(q, fact(q == 302 and 3 or 1))) end
    local before = plan:Review()
    assert(before.total == 3 and before.available == 3 and before.limited and #before.candidates == 2)
    assert(before.selected.quest == 298 and before.candidates[2].quest == 301 and not calls.toy)
    stats.sealed = true
    book.Refresh = forbidden
    freeze(book)
    freeze(env.PolestarCompanionCharDB)

    local s, destination = ns.Scheduler, { [298] = 0.1, [301] = 0.2, [302] = 0.3 }
    local function step(_, draft)
        stats.steps = stats.steps + 1
        if not draft.ready then
            draft.ready = plan:Reindex()
            assert(draft.ready ~= nil)
            return false
        end
        if not draft.action then
            local choice = assert(plan:Review()).selected
            assert(choice and (active ~= "toy" or choice.reason == "toy"))
            draft.action = { kind = "travel", map = 1432, x = destination[choice.quest], y = 0.5 }
            return false
        end
        return true
    end
    local function inspect(request)
        stats.checks = stats.checks + 1
        assert(request.kind == "travel" and request.map == 1432)
        return { current = true, available = not stats.block, seconds = 3, copper = 0 }
    end
    local function switch(key)
        active = key == "toy" and key or "completionist"
        local id, reason = plan:Switch(key)
        assert(id == active and (reason == "unavailable") == (key == "speedLeveling"))
    end
    local function sink(token, expected)
        local planOut, generation, current = s.Plan()
        if not current or generation ~= token then return false end
        local id, version, revision = plan:Stamp()
        assert(planOut.policy == id and id == active and planOut.policyVersion == version)
        assert(planOut.policyRevision == revision and planOut.settingsRevision == ns.Settings.Revision())
        assert(planOut.serial == serial and planOut.at == at)
        local action = planOut.action
        assert(action.mode == "advisory" and action.outcome == "unconfirmed" and action.state == "feasible")
        assert(action.request.x == destination[expected] and not action.effects.complete)
        stats.sink = stats.sink + 1
        return true
    end
    local function run(expected)
        local token = assert(s.Invalidate("log"))
        local slices = 0
        while frame.OnUpdate do
            assert(slices < 8)
            slices = slices + 1
            local start = ms()
            frame:OnUpdate()
            local elapsed = ms() - start
            if stats.timed then sample(active, elapsed) end
            if stats.probe then
                -- Separate one-step pass to locate work that cannot yield.
                local label = slices <= 3 and "forecast" or slices <= 6 and "rank"
                    or slices == 7 and "review" or "check"
                sample(label, elapsed)
            end
            if frame.OnUpdate then assert(not sink(token, expected)) end
        end
        assert(sink(token, expected) == (expected ~= nil), s.Status().state)
        return slices
    end
    assert(s.Start(step, inspect, plan) and not s.Start(step, inspect, plan))
    assert(run(298) == 3 and stats.sink == 1)
    local stale, detached = s.Invalidate("log"), frame.OnUpdate
    detached()
    detached() -- draft is complete but the inspector has not run
    local count = stats.steps
    switch("toy")
    assert(not s.Plan() and not frame.OnUpdate and not plan:Acknowledge(before))
    assert(select(2, plan:Review()) == "reindex" and select(2, plan:Refresh(298, fact(1))) == "reindex")
    detached()
    assert(stats.steps == count and stats.checks == 1 and not sink(stale, 298))
    assert(run(302) == 8 and stats.sink == 2 and calls.toy)
    switch("speedLeveling")
    assert(run(298) == 8)
    stats.block = true
    assert(run(nil) == 3 and s.Status().state == "blockedAction")
    stats.block = nil
    stats.defer, stats.veto = 302, 301
    switch("toy")
    assert(run(298) == 8)
    assert(plan:Explain(302).reason == "deferred" and plan:Explain(301).reason == "guard")
    stats.terminal = true
    local held = plan:Review()
    assert(held.terminal and held.state == "held" and not held.selected and not plan:Acknowledge(held))
    stats.terminal, stats.defer, stats.veto = nil, nil, nil
    switch("completionist")
    assert(run(298) == 8)
    switch("toy")
    stats.defer = 302
    assert(run(298) == 8) -- same tie in reverse refresh order
    stats.defer = nil
    switch("completionist")
    assert(run(298) == 8)

    local function retained() collectgarbage("collect") return collectgarbage("count") end
    local startHeap = retained()
    local peak = startHeap
    local function memory() peak = math.max(peak, retained()) end
    local previous, cancelled = s.Status(), 0
    for i = 1, 200 do
        local token, old = s.Invalidate("log"), frame.OnUpdate
        old()
        count = stats.steps
        local key = i % 2 == 1 and "toy" or "completionist"
        local start = ms()
        switch(key)
        sample("switch", ms() - start)
        old()
        assert(stats.steps == count and not frame.OnUpdate and not sink(token) and not s.Plan())
        cancelled = cancelled + 1
        if i % 10 == 0 then memory() end
    end
    assert(s.Status().slices == previous.slices + cancelled and run(298) == 8)
    previous = s.Status()
    stats.timed = true
    local runs = bench and 100 or 1
    for _ = 1, runs do
        switch("toy")
        run(302)
        memory()
        switch("completionist")
        run(298)
        memory()
    end
    local after = s.Status()
    assert(after.totalSteps - previous.totalSteps == 16 * runs)
    count = stats.steps
    for _ = 1, 600 do if frame.OnUpdate then frame:OnUpdate() end end
    local idle = s.Status().slices - after.slices
    assert(idle == 0 and stats.steps == count and not frame.OnUpdate)
    stats.timed = false
    if bench then
        stats.probe = true
        for _ = 1, runs do
            switch("toy")
            assert(run(302) == 8)
            switch("completionist")
            assert(run(298) == 8)
        end
        stats.probe = false
    end
    for _ = 1, 4 do
        local r = plan:Review()
        assert(r.selected.quest == 298 and plan:Acknowledge(r))
    end
    stats.defer = 301
    switch("toy")
    assert(run(302) == 8 and plan:Explain(301).reason == "deferred")
    switch("completionist")
    assert(run(301) == 8 and plan:Review().selected.age == 4)
    f:fire("PLAYER_MONEY")
    assert(not select(3, s.Plan()))
    s.Stop()
    assert(not frame.OnEvent and stats.frames == 1 and stats.books == 1 and stats.writes == 0)
    assert(book.totals.total == 3 and book.totals.credited == 0 and not next(f.flags))
    for _, q in ipairs(ids) do assert(not book.rows[q].ever and book.rows[q].current == "available") end
    if bench then
        print("SUMMARY", suffix == "" and "standard" or "camelot", runs * 2, after.slices - previous.slices,
            after.overruns - previous.overruns, peak, peak - startHeap, cancelled, idle)
    end
end

-- Even a policy that would retain everything cannot revive a blocked
-- closer, override a player setting or promote a conditional forecast.
local function constraints(suffix)
    local _, f, _, _, ns = fixture(suffix)
    f:login()
    local rules = {
        [2040] = {}, [2041] = { closedBy = { 2040 } },
        [298] = {}, [301] = { all = { 298 } }, [302] = {},
    }
    local function rule(q)
        rules[q].complete = true
        return rules[q]
    end
    local function observe(kind)
        if kind == "flags" then
            return { active = false, completed = false, repeatable = false, sessionDisabled = false }
        end
    end
    local resolve, alt = ns.Policies.Resolve, {}
    for k, v in pairs(resolve()) do alt[k] = v end
    alt.id = "unrestricted"
    function alt.Evaluate(_, q) assert(q == 298) return 1 end
    function alt.Guard() return true end
    function alt.Forecast() return nil end
    function ns.Policies.Resolve(key)
        if key == alt.id then return alt end
        return resolve(key)
    end
    assert(select(2, ns.Planner.New(5, rule, observe, nil, { serial = 1 })) == "snapshot")
    local p = assert(ns.Planner.New(5, rule, observe))
    local cost = { travel = 1, combat = 0, waiting = 0, group = 0, revisit = 0 }
    for _, q in ipairs({ 2040, 2041, 298, 301, 302 }) do
        assert(p:Refresh(q, { current = true, region = 0, zone = 1, area = 1, safe = q ~= 2041,
            feasible = true, ah = q == 302, cost = cost, afterQuest = 298, after = cost }))
    end
    assert(p:Review().selected.preview.quest == 301)
    for _, key in ipairs({ alt.id, "completionist" }) do
        assert(p:Switch(key) == key)
        for i = 1, 10 do assert(p:Reindex() == (i == 10)) end
        local r = p:Review()
        assert(r.total == 5 and r.held == 4 and r.selected.quest == 298)
        assert((r.selected.preview == nil) == (key == alt.id))
        assert(p:Explain(2040).risk == 2041 and p:Explain(2041).reason == "safety")
        assert(p:Explain(302).reason == "auctionDisabled" and p:Explain(301).prerequisite == 298)
    end
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    setup(suffix)
    constraints(suffix)
end
print("PASS: both manifests, shared snapshot, policy retention, cancellation and checked dry run")

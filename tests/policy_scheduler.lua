-- Isolate cancellation and validation races using a mock planner stamp and
-- the packaged scheduler, character adapter, settings and action validator.
local fixture = dofile("tests/fixtures/character.lua")

local function exercise(suffix)
    local c, f, env, _, ns = fixture(suffix)
    f:login()
    local s, frame = ns.Scheduler, {}
    local planner = { id = "first", version = 1, revision = 0, plan = 3 }
    local function observe()
        planner.serial, planner.at = c.Stamp()
        planner.settings = ns.Settings.Revision()
    end
    function planner:Stamp()
        return self.id, self.version, self.revision, self.serial, self.at, self.settings, self.plan
    end
    local function switch(id)
        planner.id, planner.revision = id, planner.revision + 1
        assert(s.PolicyChanged(planner))
    end

    local ms, calls, checks = 0, 0, 0
    local duringStep, duringCheck, afterCheck, partial, lastBatch
    env.CreateFrame = function() return frame end
    env.UnitOnTaxi = function() return false end
    env.debugprofilestop = function()
        ms = ms + 1 -- yield after each unfinished step
        if afterCheck and checks > 0 then afterCheck() end
        return ms
    end
    function frame.RegisterEvent() return true end
    function frame:SetScript(name, fn) self[name] = fn end
    function frame.UnregisterAllEvents() end
    local function step(batch, draft)
        calls, lastBatch = calls + 1, batch
        draft.policy, draft.serial, draft.private = "forged", -1, true
        draft.action = { kind = "travel", map = 1436, x = 0.46, y = 0.383 }
        if duringStep then duringStep(draft) end
        return not partial
    end
    local function inspect()
        checks = checks + 1
        if duringCheck then duringCheck() end
        return { current = true, available = true, copper = 0, seconds = 12 }
    end
    local function run()
        assert(s.Invalidate("log"))
        frame:OnUpdate()
    end
    local function current() return select(3, s.Plan()) end
    assert(not s.Start(step, nil, planner) and not s.Start(step, inspect, {}))
    assert(s.Start(step, inspect, planner) and not s.Start(step, inspect, planner))
    run() -- no observed revision
    assert(calls == 0 and not s.Plan() and s.Status().state == "stale")
    observe()
    partial = true
    local token = s.Invalidate("quest", 287)
    local detached = frame.OnUpdate
    frame:OnUpdate()
    assert(calls == 1 and not s.PolicyChanged({}) and frame.OnUpdate == detached)
    switch("second")
    switch("first")
    detached()
    assert(calls == 1 and not frame.OnUpdate and not s.Plan() and not s.Cancel(token))
    partial = false
    run()
    local plan, latest, fresh = s.Plan()
    assert(fresh and latest > token and lastBatch.log and lastBatch.quests[1] == 287)
    assert(plan.policy == "first" and plan.policyVersion == 1 and plan.policyRevision == 2 and not plan.private)
    assert(plan.serial == planner.serial and plan.at == f.now and plan.settingsRevision == planner.settings)
    assert(plan.action.mode == "advisory" and plan.action.outcome == "unconfirmed" and checks == 1)

    -- Character-only events and silent settings reloads bypass scheduler events.
    f:fire("PLAYER_MONEY")
    assert(not current())
    run()
    assert(s.Status().state == "stale" and calls == 2)
    observe()
    run()
    assert(current())
    ns.Settings.Load(env.PolestarCompanionCharDB)
    assert(not current())
    observe()
    run()
    assert(current())
    planner.plan = planner.plan + 1
    assert(not current())
    switch("second")
    assert(not s.Plan())

    -- A changed input cannot authorize a continuation, even with a freshly
    -- observed replacement snapshot. No further worker step may run.
    partial = true
    for _, change in ipairs({
        function() f:fire("PLAYER_MONEY") observe() end,
        function() f.now = f.now + 1 observe() end,
        function() ns.Settings.Load(env.PolestarCompanionCharDB) observe() end,
        function() planner.plan = planner.plan + 1 end,
        function() planner.version = planner.version + 1 end,
        function() planner.revision = planner.revision + 1 end,
    }) do
        run()
        local before = calls
        change()
        frame:OnUpdate()
        assert(calls == before and not frame.OnUpdate and not s.Plan() and s.Status().state == "stale")
    end

    -- Reentrancy in the last step, inspector and final clock read.
    partial = false
    local previous = checks
    duringStep = function() switch("first") end
    run()
    assert(checks == previous and not s.Plan() and not frame.OnUpdate)
    duringStep = function(draft) draft.action = nil end
    run()
    assert(not s.Plan() and s.Status().state == "invalidAction")
    duringStep = nil
    duringCheck = function() switch("second") end
    run()
    assert(checks == previous + 1 and not s.Plan() and not frame.OnUpdate)
    duringCheck = function() ns.Settings.Load(env.PolestarCompanionCharDB) end
    run()
    assert(not s.Plan() and s.Status().state == "stale")
    observe()
    duringCheck = function() afterCheck = function() f.now = f.now + 1 end end
    run()
    assert(not s.Plan() and s.Status().state == "stale")
    duringCheck, afterCheck = nil, nil
    observe()
    run()
    assert(current() and not next(env.PolestarCompanionCharDB.turnedIn))
    s.Stop()
    assert(not s.Plan() and not s.PolicyChanged(planner) and not frame.OnEvent and not frame.OnUpdate)
end

for _, suffix in ipairs({ "", "_Camelot" }) do exercise(suffix) end
print("PASS: policy-bound scheduler, stale snapshots, reentrant switches and checked publication (mock)")

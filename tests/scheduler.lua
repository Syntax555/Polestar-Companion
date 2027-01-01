-- Cancellation, combat, clock failures and stale callbacks under both packaged TOCs.
local addon, folder = "PolestarCompanion", arg[1] .. "/"

local function fixture(suffix)
    local f = { events = {}, now = 0, combat = false, calls = 0, creates = 0 }
    local env = {
        assert = assert, type = type, pairs = pairs, pcall = pcall, table = table, math = math,
        SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(), issecretvalue = function(value) return value == "restricted" end,
        UnitAffectingCombat = function(unit) assert(unit == "player") return f.combat end,
        debugprofilestop = function() return f.now end,
        CreateFrame = function() f.creates = f.creates + 1 return f end,
    }
    function f:SetScript(name, callback)
        if self.refuse and name == "OnUpdate" and callback then error("refused") end
        if self.teardown and name == "OnUpdate" and not callback then
            self.teardown = false
            error("detach refused")
        end
        self[name] = callback
    end
    function f:RegisterEvent(event)
        if event == self.bad then return false end
        self.events[event] = true
        -- Exercise registration APIs without a success return.
    end
    function f:IsEventRegistered(event) return self.events[event] == true end
    function f:UnregisterAllEvents() self.events = {} end
    function f:fire(event, ...)
        assert(self.events[event])
        self:OnEvent(event, ...)
    end
    function f:tick() self:OnUpdate(0.016) end
    env._G = env
    local ns = {}
    for file in io.lines(folder .. addon .. suffix .. ".toc") do
        if file:match("%.lua$") then setfenv(assert(loadfile(folder .. file)), env)(addon, ns) end
    end
    local s = ns.Scheduler
    local function step(changes, draft, token)
        f.calls = f.calls + 1
        draft.ids, draft.token = table.concat(changes.quests, ","), token
        draft.count = (draft.count or 0) + 1
        if f.work then return f.work(changes, draft, token) end
        return true
    end
    assert(not s.Invalidate("quest", 555) and not s.Start(nil) and f.creates == 0)
    f.bad = "QUEST_REMOVED"
    assert(not s.Start(step) and not f.OnEvent and not next(f.events) and s.Status().state == "eventsUnknown")
    f.bad = nil
    assert(s.Start(step) and not s.Start(step) and f.creates == 1)
    assert(not s.Invalidate("world") and not f.OnUpdate)
    return s, f, env, step
end

local function interruptions(suffix)
    local s, f, _, step = fixture(suffix)
    s.Invalidate("quest", 535)
    f:tick()
    local first, revision = s.Plan()
    f.work = function()
        f.now = f.now + 1.2 -- a single indivisible slow step
        return false
    end
    local started = s.Invalidate("quest", 555)
    local stale = f.OnUpdate
    f:tick()
    assert(f.calls == 2 and s.Status().steps == 1 and s.Status().elapsedMs == 1.2)
    assert(s.Plan() == first and not s.Cancel(revision))
    local nextToken = s.Invalidate("quest", 287)
    assert(nextToken > started and not s.Cancel(started))
    stale()
    assert(f.calls == 2 and s.Status().count == 2 and f.OnUpdate)
    assert(s.Cancel(nextToken) and not f.OnUpdate and s.Status().state == "cancelled")
    assert(not s.Cancel(nextToken) and s.Status().count == 2)
    f.work = nil
    assert(s.Resume() and not s.Resume())
    f:tick()
    local second, latest, current = s.Plan()
    assert(current and latest > nextToken and second.ids == "287,555" and second.count == 1)
    assert(first.ids == "535" and first ~= second and not f.OnUpdate)

    -- Supersede from inside the final step, then call a detached update.
    f.work = function()
        s.Invalidate("quest", 282)
        return true
    end
    s.Invalidate("quest", 7321)
    stale = f.OnUpdate
    f:tick()
    assert(s.Plan() == second and f.OnUpdate)
    f.work = nil
    stale()
    assert(s.Plan() == second)
    f:tick()
    assert(s.Plan().ids == "282,7321")
    local third = s.Plan()
    f.work = function(_, _, token)
        assert(s.Cancel(token))
        return true
    end
    s.Invalidate("bags")
    f:tick()
    assert(s.Plan() == third and not f.OnUpdate)
    f.work = function() s.Stop() return true end
    assert(s.Resume())
    stale = f.OnUpdate
    f:tick()
    assert(not s.Plan() and s.Status().state == "stopped" and not next(f.events))
    f.work = nil
    assert(s.Start(step) and f.creates == 1)
    s.Invalidate("quest", 533)
    stale()
    assert(not s.Plan() and f.OnUpdate)
    f:tick()
    assert(s.Plan().ids == "533")
    s.Invalidate("position")
    f.teardown = true
    s.Stop()
    assert(not f.OnEvent and not f.OnUpdate and not next(f.events))
end

local function sustained(suffix)
    local s, f = fixture(suffix)
    s.Invalidate("quest", 555)
    f:tick()
    local first, revision = s.Plan()
    f.work = function(changes, draft)
        assert(changes.log and changes.position)
        f.now = f.now + 0.4
        return draft.count == 3
    end
    f:fire("PLAYER_STOPPED_MOVING")
    f:fire("QUEST_ACCEPTED", 282)
    for i = 1, 200 do
        if i == 100 then f:fire("QUEST_WATCH_UPDATE", 287) end
        f:fire("QUEST_LOG_UPDATE")
        f:tick()
        local plan, token, current = s.Plan()
        assert(plan == first and token == revision and not current and f.OnUpdate)
        assert(s.Status().steps == 2)
    end
    -- One quiet frame lets the final draft finish with the entire dirty set.
    f:tick()
    local final, token, current = s.Plan()
    assert(current and token > revision and final.count == 3 and final.ids == "282,287")
    assert(not f.OnUpdate and s.Status().count == 0)
    s.Stop()
end

local function combat(suffix)
    local s, f, env = fixture(suffix)
    f:fire("PLAYER_REGEN_DISABLED")
    for _ = 1, 200 do f:fire("QUEST_WATCH_UPDATE", 555) end
    assert(not f.OnUpdate and f.calls == 0 and s.Status().count == 1)
    f.combat = true
    f:fire("PLAYER_REGEN_ENABLED")
    f:tick()
    assert(not f.OnUpdate and f.calls == 0 and s.Status().state == "combat")
    assert(not s.Resume())
    f.combat = false
    assert(s.Resume()) -- missed combat-end event
    f.work = function(_, draft)
        f.now = f.now + 0.8
        return draft.count == 2
    end
    f:tick()
    local old = f.OnUpdate
    f:fire("PLAYER_REGEN_DISABLED")
    old()
    assert(not f.OnUpdate and f.calls == 1 and not s.Plan())
    f:fire("PLAYER_REGEN_ENABLED")
    f:tick()
    assert(s.Plan().count == 2 and f.calls == 2 and not f.OnUpdate)
    f.work = function() f:fire("PLAYER_REGEN_DISABLED") return true end
    s.Invalidate("quest", 287)
    f:tick()
    assert(not f.OnUpdate and s.Plan().ids == "555")
    f.work = nil
    f:fire("PLAYER_REGEN_ENABLED")
    f:tick()
    assert(s.Plan().ids == "287")
    local calls = f.calls
    for _, bad in ipairs({ function() end, function() error("private") end, function() return "restricted" end }) do
        env.UnitAffectingCombat = bad
        s.Invalidate("zone")
        f:tick()
        assert(s.Status().state == "combatUnknown" and not f.OnUpdate and f.calls == calls)
    end
    env.UnitAffectingCombat = function() return false end
    assert(s.Resume())
    f:tick()
    assert(f.calls == calls + 1 and not f.OnUpdate)
    s.Stop()
end

local function failures(suffix)
    local s, f, env = fixture(suffix)
    f.refuse = true
    s.Invalidate("quest", 4604)
    assert(s.Status().state == "frameUnknown" and not f.OnUpdate and s.Status().count == 1)
    f.refuse = false
    local clock = env.debugprofilestop
    for _, bad in ipairs({ false, function() error("private") end, function() return "restricted" end,
                            function() return 0/0 end, function() return math.huge end }) do
        env.debugprofilestop = bad
        assert(s.Resume())
        f:tick()
        assert(not f.OnUpdate and f.calls == 0 and s.Status().state == "clockUnknown")
    end
    env.debugprofilestop, f.now = clock, 20
    f.work = function(_, draft)
        if draft.count == 1 then f.now = 20.25 return false end
        f.now = 1
        return true
    end
    assert(s.Resume())
    f:tick()
    assert(not f.OnUpdate and not s.Plan() and s.Status().state == "clockUnknown")
    assert(s.Status().elapsedMs == nil and s.Status().steps == 2)
    for _, bad in ipairs({ function() error("private") end, function() end }) do
        f.work = bad
        assert(s.Resume())
        f:tick()
        assert(s.Status().state == "workerError" and not s.Plan() and not f.OnUpdate)
    end
    f.work = nil
    assert(s.Resume())
    f.teardown = true
    f:tick()
    assert(s.Plan().ids == "4604" and s.Plan().count == 1 and not f.OnUpdate)
    for _, bad in ipairs({ 0, -1, 0.5, {}, "restricted", math.huge }) do
        f:fire("QUEST_WATCH_UPDATE", bad)
        f:tick()
        assert(not f.OnUpdate and s.Status().state == "incomplete" and s.Plan().ids == "4604")
        assert(s.Status().reconcile and s.Status().count == 0)
    end
    f.work = function(changes)
        assert(changes.reconcile and #changes.quests == 0)
        return "reconciled"
    end
    assert(s.Resume())
    f:tick()
    assert(s.Status().state == "idle" and not s.Status().reconcile and not f.OnUpdate)
    s.Stop()
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    interruptions(suffix)
    sustained(suffix)
    combat(suffix)
    failures(suffix)
end
print("PASS: cancellation, replacement, combat, unknown state, recovery and atomic snapshots (mock)")

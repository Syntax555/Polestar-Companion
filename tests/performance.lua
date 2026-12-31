-- Packaged companion, simulated native calls. Check structural bounds even
-- without local upstream files. Wall-clock thresholds stay out of shared CI.
local fixture = dofile("tests/fixtures/character.lua")
local scheduled = assert(loadfile("tests/objectives.lua"))("performance")
local function ms() return os.clock() * 1000 end
local function emit(name, value)
    assert(value >= 0 and value < math.huge)
    if arg[2] then print("PC33", name, ("%.6f"):format(value)) end
end

local function startup(suffix)
    for _ = 1, 25 do
        collectgarbage("collect")
        local start = ms()
        local character, f = fixture(suffix)
        local loaded = ms()
        f:login()
        f:fire("PLAYER_ENTERING_WORLD")
        local ready = ms()
        assert(character.Stamp() and f.reads == 0)
        emit("load", loaded - start)
        emit("login", ready - loaded)
    end
end

local function queue(suffix)
    -- Force a yield after one step. Measure retained drafts, outside timing.
    local _, f, env = fixture(suffix)
    f:login()
    local pending, clock = {}, 0
    env.C_Container.GetContainerNumFreeSlots = function() return 1, 0 end
    env.debugprofilestop = function() clock = clock + 1 return clock end
    env.C_Timer = { After = function(_, fn) pending[#pending + 1] = fn end }
    local cmd = env.SlashCmdList.POLESTARCOMPLETIONISTMATERIALS
    collectgarbage("collect")
    local base = collectgarbage("count")
    for _ = 1, 1000 do cmd("2318") end
    collectgarbage("collect")
    emit("queueKiB", collectgarbage("count") - base)
    emit("queued", #pending)
    assert(#pending == 1 and #f.captures == 0)
    env.SlashCmdList.POLESTARCOMPLETIONISTDIAG("disable")
    local before = clock
    pending[1]()
    assert(#pending == 1 and clock == before)
end

local function exercise(suffix)
    startup(suffix)
    queue(suffix)
    local c, f, env, _, ns = fixture(suffix)
    f:login()
    local s, frame = ns.Scheduler, { events = {}, RegisterEvent = f.RegisterEvent }
    local armed, timers, calls = 0, 0, 0
    function frame:SetScript(name, fn)
        if name == "OnUpdate" and fn then armed = armed + 1 end
        self[name] = fn
    end
    function frame:UnregisterAllEvents() self.events = {} end
    env.CreateFrame = function() return frame end
    env.C_Timer = { After = function() timers = timers + 1 end }
    env.debugprofilestop = ms
    env.C_QuestLog.IsQuestDisabledForSession = function() return false end

    local function idle()
        -- Only charge installed callbacks. The character fixture accepts
        -- OnEvent only, and the scheduler frame is the only other frame.
        local cpu, count, before = 0, 0, f.reads
        for _ = 1, 600 do
            if frame.OnUpdate then
                local start = ms()
                frame:OnUpdate(1 / 60)
                cpu, count = cpu + ms() - start, count + 1
            end
        end
        assert(count == 0 and before == f.reads and timers == 0, "idle work")
        emit("idle", cpu)
    end
    idle()
    assert(s.Start(function(changes, draft)
        calls = calls + 1
        assert(#changes.quests == 1 and changes.quests[1] == 47 and not changes.reconcile)
        draft.flags = c.Read("flags", 47)
        draft.burst = changes.log and changes.bags
        return true
    end))
    idle()
    local function fire(event, id)
        f:fire(event, id)
        frame:OnEvent(event, id)
    end
    local function update(burst)
        local before, reads, start = armed, f.reads, ms()
        if burst then
            for _ = 1, 50 do
                fire("QUEST_LOG_UPDATE")
                fire("BAG_UPDATE_DELAYED")
            end
        end
        fire("QUEST_WATCH_UPDATE", 47)
        fire("QUEST_WATCH_UPDATE", 47)
        local delivered = ms()
        assert(f.reads == reads and armed == before + 1 and s.Status().count == 1)
        local resumed = ms()
        frame:OnUpdate(1 / 60)
        local total = delivered - start + ms() - resumed
        local draft, _, current = s.Plan()
        assert(current and draft.flags.completed == false and c.Current(draft.flags))
        assert(not frame.OnUpdate and (draft.burst == true) == burst)
        if burst then emit("dispatch", delivered - start) end
        emit(burst and "burst" or "routine", total)
    end
    for _ = 1, 400 do update(false) end
    for _ = 1, 100 do update(true) end
    assert(calls == 500 and s.Status().slices == calls)
    idle()

    -- No clock means no work. Superseded wakes may never publish, even
    -- if delivered after cancel, disable, or a fresh worker installation.
    env.debugprofilestop = nil
    local token = s.Invalidate("quest", 47)
    frame:OnUpdate(1 / 60)
    assert(not frame.OnUpdate and s.Status().state == "clockUnknown" and calls == 500)
    env.debugprofilestop = ms
    assert(s.Resume())
    local stale = frame.OnUpdate
    assert(s.Cancel(token) and not s.Cancel(token) and s.Resume())
    stale()
    assert(calls == 500 and frame.OnUpdate)
    local pending = frame.OnUpdate
    local cmd = env.SlashCmdList.POLESTARCOMPLETIONISTDIAG
    cmd("disable")
    pending()
    assert(calls == 500 and not s.Plan() and not next(frame.events) and not s.Start(function() end))
    assert(ns.QuestData.Status() == "disabled" and ns.CodexStatus() == "disabled")
    idle()
    for _ = 1, 100 do
        local start = ms()
        for _ = 1, 50 do
            f:fire("QUEST_LOG_UPDATE")
            f:fire("BAG_UPDATE_DELAYED")
        end
        emit("disabled", ms() - start)
    end
    assert(c.Current(c.Read("money")) and s.Status().state == "stopped")
    cmd("enable")
    assert(not ns.PrivateDisabled and not frame.OnUpdate)
    scheduled(suffix, emit)
end

if arg[2] then
    exercise(arg[2]:find("Camelot") and "_Camelot" or "")
else
    exercise("")
    exercise("_Camelot")
end
print("PASS packaged login, idle, event coalescing, cancellation, isolation and staged local replans")

-- Optional release replay. Measure whole simulated OnUpdate callbacks in CPU ms.
local function millis() return os.clock() * 1000 end

return function(ns, env, ids, emit)
    local scheduler, frame = ns.Scheduler, { events = {} }
    local create, combat, clock = env.CreateFrame, env.UnitAffectingCombat, env.debugprofilestop
    function frame:SetScript(name, fn) self[name] = fn end
    function frame:RegisterEvent(name) self.events[name] = true return true end
    function frame:UnregisterAllEvents() self.events = {} end
    env.CreateFrame = function() return frame end
    env.UnitAffectingCombat = function(unit) assert(unit == "player") return false end
    env.debugprofilestop = millis

    local function run(reads)
        local times, steps, total, above, over = {}, 0, 0, 0, 0
        local function step(changes, draft, token)
            local i = (draft.count or 0) + 1
            local id = changes.quests[i]
            assert(id == ids[steps + 1])
            for _ = 1, reads do assert(ns.QuestData.Lookup(id).id == id) end
            steps, draft.count, draft.token = steps + 1, i, token
            return i == #changes.quests
        end
        assert(scheduler.Start(step))
        assert(frame.events.QUEST_WATCH_UPDATE and not frame.OnUpdate)
        collectgarbage("collect")
        for first = 1, #ids, 128 do
            local last = math.min(first + 127, #ids)
            for i = last, first, -1 do
                frame.OnEvent(frame, "QUEST_WATCH_UPDATE", ids[i])
                frame.OnEvent(frame, "QUEST_WATCH_UPDATE", ids[i])
            end
            assert(steps == first - 1 and frame.OnUpdate)
            while frame.OnUpdate do
                local previous, start = steps, millis()
                frame.OnUpdate(frame, 1 / 60)
                local elapsed = millis() - start
                assert(steps - previous <= 64 and #times < 2 * #ids, "step cap or stalled scheduler")
                times[#times + 1], total = elapsed, total + elapsed
                if elapsed > 0.75 then above = above + 1 end
                if elapsed > 1 then over = over + 1 end
            end
            local plan, token, current = scheduler.Plan()
            assert(current and plan.token == token and plan.count == last - first + 1 and steps == last)
        end
        scheduler.Stop()
        assert(not frame.OnUpdate and not frame.OnEvent and not next(frame.events))
        table.sort(times)
        if emit then
            for _, value in ipairs(times) do emit("lookup" .. reads, value) end
        end
        local n = #times
        local median = (times[math.floor((n + 1) / 2)] + times[math.ceil((n + 1) / 2)]) / 2
        print(("scheduler %dx: %d events, %d steps, %d reads, %d slices, %.3f CPU ms total, " ..
               "median %.3f, p95 %.3f, max %.3f ms, >0.75 ms %d, >1 ms %d"):format(
            reads, #ids * 2, steps, steps * reads, n, total, median, times[math.ceil(n * 0.95)], times[n], above, over))
    end
    run(1)
    run(8)
    -- Check overflow with real IDs. A normal completion cannot acknowledge lost precision.
    local reconcile = false
    assert(scheduler.Start(function(batch, draft)
        assert(batch.reconcile and #batch.quests == 0)
        if not reconcile then return true end
        draft.count = (draft.count or 0) + 1
        local id = ids[draft.count]
        assert(ns.QuestData.Lookup(id).id == id)
        if draft.count == 129 then return "reconciled" end
        return false
    end))
    for i = 1, 129 do frame:OnEvent("QUEST_ACCEPTED", ids[i]) end
    frame:OnUpdate(1 / 60)
    assert(not scheduler.Plan() and scheduler.Status().state == "incomplete" and not frame.OnUpdate)
    reconcile = true
    assert(scheduler.Resume())
    for _ = 1, 129 do
        if not frame.OnUpdate then break end
        frame:OnUpdate(1 / 60)
    end
    assert(scheduler.Plan().count == 129 and not frame.OnUpdate)
    scheduler.Stop()
    print("PASS: 129 distinct quest IDs, bounded overflow, staged reconciliation")
    env.CreateFrame, env.UnitAffectingCombat, env.debugprofilestop = create, combat, clock
end

-- Same packaged workload on 37A and 37B. Timings are local Lua CPU only.
-- No player files, positions, sampled IDs or log payloads leave the fixture.
local setup = assert(loadfile("tests/alpha.lua"))("helper")
local attach = dofile("tests/fixtures/dashboard.lua")
local fixture = dofile("tests/fixtures/character.lua")
local timed = arg[2] == "parent" or arg[2] == "candidate"
local function cpu() return os.clock() * 1000 end
local function heap() collectgarbage("collect") return collectgarbage("count") end

local function trial(suffix)
    local samples, n = {}, 0
    local function record(metric, value)
        if not timed then return end
        n = n + 1
        samples[n] = ("%s\t%s\t%s\t%.6f"):format(arg[2], suffix == "" and "standard" or "camelot", metric, value)
    end
    for _ = 1, timed and 25 or 1 do
        local first = cpu()
        local _, player = fixture(suffix)
        local loaded = cpu()
        player:login()
        player:fire("PLAYER_ENTERING_WORLD")
        local ready = cpu()
        assert(player.reads == 0)
        record("load", loaded - first)
        record("login", ready - loaded)
    end
    local d = setup(suffix)
    local f, ns, ui = d.f, d.ns, d.ui
    f.level = 50
    f.flags[555], f.flags[287] = true, true
    local db = d.env.PolestarCompanionCharDB
    db.turnedIn[783] = f.now - 100
    local original, reads = d.env.C_QuestLog.GetInfo, 0
    function d.env.C_QuestLog.GetInfo(i)
        reads = reads + 1
        return original(i)
    end
    function d.env.C_QuestLog.IsOnQuest(q)
        for _, entry in ipairs(f.log) do if q == entry.questID then return true end end
        return false
    end
    local function scatter()
        -- Synthetic mixed log with 20 other quests, plus one header.
        for _, q in ipairs({ 17, 27, 28, 47, 60, 62, 87, 151, 257, 282,
                298, 301, 308, 310, 373, 377, 389, 392, 403, 410 }) do
            f.log[#f.log + 1] = { isHeader = false, questID = q, isHidden = false }
        end
        f.log[#f.log + 1] = { isHeader = true }
        f.quests = #f.log - 1
    end
    scatter()
    local calls, spent = 0, 0
    d.sample = function(ms, phase)
        calls, spent = calls + 1, spent + ms
        record("callback", ms)
        record(phase, ms)
    end
    local start = cpu()
    d.start()
    record("initial", cpu() - start)
    assert(reads == 21 and d.status().quest == 7)
    d.accept()
    scatter()
    d.drain()
    assert(d.status().kind == "kill" and reads == 43 and not d.credit())
    local function idle(dash)
        local flags, before = f.reads, ns.Scheduler.Status().slices
        for _ = 1, 600 do
            assert(not d.frame.OnUpdate and not (dash and dash.frame.scripts.OnUpdate))
        end
        assert(f.reads == flags and ns.Scheduler.Status().slices == before)
    end
    idle()
    ui:hide()
    local dashboard = attach(d.env)
    local ids = { 7, 183, 2955 }
    ns.QuestData.Catalog = function()
        return { count = #ids, outside = 0, current = function() return true end,
            at = function(i) return ids[i] end }
    end
    dashboard.toggle()
    dashboard:finish(function(ms) record("dashboard", ms) end)
    assert(dashboard.frame:IsVisible())
    idle(dashboard)
    dashboard.toggle()
    assert(not dashboard.frame:IsVisible())
    idle(dashboard)
    local updates = timed and 100 or 3
    reads = 0
    for i = 1, updates do
        local since = cpu()
        d.progress(i % 10)
        d.drain()
        record("progress", cpu() - since)
        assert(d.status().follow and d.reviews == 2 and d.replacements == 1)
    end
    record("entryReads", reads)
    if arg[2] ~= "parent" then assert(reads == 0) end
    -- A stale log must be walked again even when its size has not changed.
    reads, f.now = 0, f.now + 31
    d.progress(2)
    d.drain()
    assert(reads == 22 and d.status().follow)
    for i = 1, timed and 50 or 2 do
        local since = cpu()
        for _ = 1, 25 do
            f:fire("QUEST_WATCH_UPDATE", 7)
            f:fire("QUEST_LOG_UPDATE")
            f:fire("BAG_UPDATE_DELAYED")
            f:fire("ZONE_CHANGED")
        end
        local batch = cpu()
        local before = reads
        d.drain()
        local ending = cpu()
        record("mixedDispatch", batch - since)
        record("mixedComplete", ending - since)
        assert(reads - before == 22 and d.reviews == 2 + i and d.plans == 1)
        assert(d.status().follow and d.replacements == 1)
    end
    ui:open()
    for _ = 1, timed and 25 or 1 do
        d.progress(4)
        local old = assert(d.frame.OnUpdate)
        f.combat = true
        local before = cpu()
        f:fire("PLAYER_REGEN_DISABLED")
        record("combatHold", cpu() - before)
        old()
        assert(not d.frame.OnUpdate and d.status().state == "paused" and not d.status().follow)
        f.combat = false
        f:fire("PLAYER_REGEN_ENABLED")
        assert(not d.frame.OnUpdate)
        ui:click("Resume")
        d.drain()
        assert(not d.status().follow and d.status().state == "ready")
        ui:click("Follow")
    end
    -- Write accumulated samples outside the timed regions before measuring
    -- retention. Reset the measurement buffer to a fixed size between cycles.
    local function flush()
        if timed then io.write(table.concat(samples, "\n"), "\n") end
        samples, n = {}, 0
    end
    flush()
    local baseline = heap()
    for i = 1, timed and 100 or 2 do
        local since = cpu()
        ui:click("Stop")
        assert(not d.frame.OnUpdate and not d.status().follow)
        ui:click("Start")
        d.drain()
        record("restart", cpu() - since)
        assert(d.status().state == "ready" and d.status().kind == "kill")
        ui:click("Follow")
        assert(d.registrations == 1 and d.switches == 1 and d.replacements == 1)
        if i % 10 == 0 then
            flush()
            record("restartKiB", heap() - baseline)
        end
    end
    -- Advancing from kill to turn-in can never use a borrowed log.
    reads = 0
    d.progress(10)
    d.drain()
    assert(reads == 22 and d.status().kind == "turnIn" and d.replacements == 2 and not d.credit())
    ui:click("Stop")
    ui:click("Return")
    assert(d.active == "example/guide" and d.switches == 2 and d.forbidden == 0)
    assert(db.turnedIn[783] == f.now - 131 and not db.turnedIn[7])
    idle(dashboard)
    record("totalCPU", spent)
    record("callbacks", calls)
    flush()
end

trial("")
trial("_Camelot")
if not timed then print("PASS: scattered log, stable progress, mixed bursts, combat, idle dashboard and repeated restart") end

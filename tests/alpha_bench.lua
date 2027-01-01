-- Extra offline measurements only. Redirect stdout to a file. One process per manifest.
local setup = assert(loadfile("tests/alpha.lua"))("helper")
local suffix = arg[2] == "standard" and "" or "_Camelot"
assert(arg[2] == "standard" or arg[2] == "camelot")
local function cpu() return os.clock() * 1000 end
local function heap() collectgarbage("collect") return collectgarbage("count") end
local function sample(name, value) print(arg[2], name, ("%.3f"):format(value)) end
local total, calls, internal, over = 0, 0, 0, 0
local function measure(d)
    d.sample = function(ms, phase)
        total, calls = total + ms, calls + 1
        if ms > 0.75 then over = over + 1 end
        sample(phase, ms)
    end
end

-- Fresh character, frame and host each time. Exclude fixture loading from
-- callback timings. Measure the click and first actionable result separately.
for _ = 1, 100 do
    local d = setup(suffix)
    measure(d)
    local since = cpu()
    d.ui:click("Start")
    local clicked = cpu()
    local frames = d.drain()
    local finished = cpu()
    assert(d.status().state == "ready" and d.plans == 1 and d.refresh == 3)
    sample("start", clicked - since)
    sample("first", finished - since)
    sample("index", d.indexCPU)
    sample("frames", frames)
    internal = internal + d.ns.Scheduler.Status().overruns
    d.ui:click("Stop")
    d.ui:click("Return")
end

local d = setup(suffix)
measure(d)
local base = heap()
local peak = base
local function retain()
    local current = heap()
    peak = math.max(peak, current)
    sample("retained", current - base)
end
d.start()
d.ui:hide()
local f = d.f
d.accept()
d.drain()
retain()
assert(d.replacements == 1 and d.reviews == 2)
local refresh = d.refresh
for i = 1, 500 do
    local since = cpu()
    d.progress(i % 10)
    if i % 5 == 0 then
        for _ = 1, 100 do f:fire("QUEST_WATCH_UPDATE", 7) end
        f:fire("QUEST_LOG_UPDATE")
        sample("burst102", cpu() - since)
    end
    d.drain()
    assert(d.status().follow and d.refresh == refresh and d.reviews == 2)
    if i % 10 == 0 then retain() end
end
for i = 1, 100 do
    f:fire("QUEST_WATCH_UPDATE", 783)
    d.drain()
    assert(d.refresh == refresh + i and d.status().follow)
    if i % 10 == 0 then retain() end
end
assert(d.replacements == 1 and d.plans == 1 and d.reviews == 102 and not d.credit())
d.progress(10)
d.drain()
assert(d.replacements == 2 and d.refresh == refresh + 101 and d.status().kind == "turnIn")
retain()
local state = d.ns.Scheduler.Status()
internal = internal + state.overruns
local reads = f.reads
for _ = 1, 600 do assert(not d.frame.OnUpdate) end
assert(d.ns.Scheduler.Status().slices == state.slices and reads == f.reads)
d.ns.Alpha.Stop()
sample("peakKiB", peak)
sample("baseKiB", base)
sample("afterStopKiB", heap())
sample("callbacks", calls)
sample("internalOver", internal)
sample("over", over)
sample("callbackCPU", total)

-- Force an interruption after one cooperative step. Synthetic clock deltas
-- are deliberately excluded from all timed samples and overrun counts.
d = setup(suffix)
d.force = true
for _ = 1, 200 do
    d.ui:click("Start")
    local old = assert(d.frame.OnUpdate)
    old()
    d.f:fire("QUEST_LOG_UPDATE")
    local fresh = assert(d.frame.OnUpdate)
    assert(fresh ~= old)
    local n = d.ns.Scheduler.Status().slices
    old()
    d.ui:click("Stop")
    fresh()
    assert(not d.frame.OnUpdate and d.ns.Scheduler.Status().slices == n)
    assert(d.registrations == 0 and d.switches == 0 and d.replacements == 0)
end
sample("cancelled", 200)

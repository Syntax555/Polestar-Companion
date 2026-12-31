-- Optional replay from the isolated pinned Polestar tree. Engine, Guides and
-- Free internals below represent the player and test observations only.
local folder, pin = assert(arg[1]), assert(arg[2])
local toc, reload = assert(arg[3]), arg[4] == "reload"
pin = pin .. "/" .. toc
local report = print
package.path = "tests/lua/?.lua;" .. package.path
dofile("tests/lua/wow_stub.lua")
dofile("tests/lua/stub_world.lua")
local stub = _G.stub
stub.clientBuild = "70790"
if reload then
    -- Only the fixture written below in verify_spike.py's temporary tree.
    local saved = setfenv(assert(loadfile(toc .. ".fixture")), {})()
    _G.PolestarDB, _G.PolestarCharDB = saved.account, saved.character
    _G.PolestarCompletionistCharDB = saved.companion
    stub.epoch = saved.epoch + 60
    stub.world.level = 59
    stub.world.complete({ 783, 298, 257 })
end
_G.IsLoggedIn = function() return stub.loggedIn == true end
-- Same synthetic world geometry as forge-addontest/tests/addontest/api.rs.
stub.world.addMap(1429, { name = "Elwynn Forest", c = 0, left = 1500, right = -1500, top = 500, bottom = -1500 })
stub.world.moveTo(1429, 20, 80)

local host = {}
for _, section in ipairs({ "Core", "Nav", "Lookup" }) do
    local dir = "addon/Polestar/" .. section .. "/"
    for line in io.lines(dir .. section .. ".xml") do
        local file = line:match('<Script file="([^"]+)"')
        if file then assert(loadfile(dir .. file))("Polestar", host) end
    end
end
stub.addonLoaded("Polestar")
local normal, spike = "example/guide", "lookup/polestarcompletionist/spike"
assert(host.RegisterPack({
    addon = "Example", id = "example", title = "Example", format = 5,
    author = "Test", version = "1", license = "Fixture",
}))
assert(host.RegisterGuide({
    id = normal, pack = "example", title = "Normal guide",
    steps = {
        { goals = { { t = "task", text = "Check" } } },
        { goals = { { t = "task", text = "Review" }, { t = "note", text = "Return point" } } },
    },
}))
stub.addonLoaded("Example")
local addon, companion = "PolestarCompletionist", {}
for file in io.lines(folder .. "/" .. toc) do
    if file:match("%.lua$") then assert(loadfile(folder .. "/" .. file))(addon, companion) end
end
stub.addonLoaded(addon)
stub.login()
stub.fire("QUEST_LOG_UPDATE")
-- Exercise real Compat v1 functions against the pinned engine's simulated character.
local read = companion.Character.Read
local who = read("identity")
assert(who.level == stub.world.level and who.classID == stub.world.classID and who.storage == "ready")
local engine, nav = host.Engine, host.Nav.API
local function active()
    local tabs, index = engine.GetTabs()
    return tabs[index] and tabs[index].guideId
end
local function assertDormant()
    assert(companion.Scheduler.Status().state == "stopped" and not companion.Scheduler.Plan())
end
assertDormant()
if reload then
    assert(active() == normal and engine.GetStepView(1).status == "done")
    assert(who.level == 59 and read("flags", 257).turnedInAt and not read("flags", 151).turnedInAt)
    assert(not read("flags", 287).turnedInAt and not read("flags", 287).completed)
    assert(not read("flags", 151).removed and not host.Guides.Get(spike))
    _G.SlashCmdList.POLESTARCOMPLETIONISTGUIDE("back")
    _G.SlashCmdList.POLESTARCOMPLETIONISTSPIKE("back")
    assert(active() == normal and not nav.Active())
    _G.SlashCmdList.POLESTARCOMPLETIONISTSPIKE("open")
    stub.advance(0.25)
    assert(active() == spike and engine.GetStepView(1).status == "done")
    _G.SlashCmdList.POLESTARCOMPLETIONISTSPIKE("back")
    assert(active() == normal)
    assertDormant()
    report(pin, "PASS: fresh process, simulated 59, stored hand-in and guide ticks, no automatic switch (stub client)")
    return
end
assert(who.level == 1 and not next(stub.world.log))
local originalFlag = stub.world.completed[555]
stub.world.completed[555] = true
stub.fire("QUEST_LOG_UPDATE")
local observed = read("quest", 555)
assert(observed.completed and observed.polestar.completed)
stub.world.completed[555] = originalFlag
stub.fire("QUEST_LOG_UPDATE")
assert(not companion.Character.Current(observed) and read("quest", 555).completed == false)
local function command(message)
    _G.SlashCmdList.POLESTARCOMPLETIONISTSPIKE(message)
    stub.advance(0.25)
end
local function progress()
    assert(active() == spike and engine.GetLiveStep() == 2)
    assert(engine.GetStepView(1).status == "done")
    return engine.GetStepView(2).title
end

assert(engine.SetGuide(normal))
stub.advance(0.25)
assert(active() == normal)
engine.ToggleGoal(1, 1)
stub.advance(0.25)
local function normalProgress()
    assert(active() == normal and engine.GetLiveStep() == 2 and engine.GetStepView(1).status == "done")
end
normalProgress()
assert(type(_G.SlashCmdList.POLESTARCOMPLETIONISTDASH) == "function")
assert(companion.Scheduler.Status().state == "stopped")
report(pin, "PASS: ordinary guide advanced without opening dashboard (stub client)")
stub.inCombat = true
command("open")
assert(active() == normal and not host.Guides.Get(spike))
stub.inCombat = false
command("open")
assert(active() == spike and engine.GetLiveStep() == 1)
engine.ToggleGoal(1, 1)
stub.advance(0.25)
local before = progress()
command("update")
local after = progress()
assert(before and after and before ~= after, "expected fresh steps with the same manual progress")
assert(not nav.Active())
-- Price one certified walk through the real v1 API. Geometry, the
-- service and route access are synthetic. Preserve guide/target ownership.
local serial, at = companion.Character.Stamp()
local visit = assert(companion.City.Plan({
    serial = serial, at = at, safe = true, budget = 0, secondsPerCopper = 0,
    city = { map = 1429, x = 0.3, y = 0.8, current = true, access = true, hostile = false },
    tasks = { { key = 1, stop = 1, map = 1429, kind = "bank", access = true, current = true,
        ready = true, matches = true, lossClear = true, copper = 0, seconds = 3 } },
    visits = { 2 }, routes = { { key = 1, connected = true, navMatch = true, legs = {
        { kind = "walk", from = 1429, to = 1429, useNav = true, copper = 0,
            current = true, access = true, hostile = false },
    } } },
}))
assert(visit.state == "feasible", visit.reason or visit.state)
assert(visit.route.seconds > 0 and visit.route.total == visit.route.seconds + 5)
assert(visit.route.legs[1].estimated and not nav.Active() and progress() == after)
report(pin, "PASS: city timing through real Nav API v1 without changing the guide or target (stub client)")
command("nav 1429 0.3 0.8")
local navigating, owner = nav.Active()
assert(navigating and owner == "PolestarCompletionist.Spike")
command("cancel")
assert(not nav.Active())
command("back")
normalProgress()
command("open")
assert(progress() == after)

-- The stubs omit these client calls. Supply synthetic character answers.
_G.UnitIsConnected = function() return true end
_G.UnitIsDeadOrGhost = function() return false end
_G.UnitIsPVP = function() return false end
_G.C_QuestLog.IsQuestDisabledForSession = function() return false end
_G.C_QuestLog.IsFailed = function() return false end
_G.C_QuestLog.IsRepeatableQuest = function() return false end
_G.C_QuestLog.IsQuestFlaggedCompletedOnAccount = function() return false end
local function play(message)
    _G.SlashCmdList.POLESTARCOMPLETIONISTGUIDE(message)
    stub.advance(0.25)
end
local log = "lookup/polestarcompletionistroute/log"
play("track 287")
assert(active() == spike and not host.Guides.Get(log))
command("back")
normalProgress()
play("open")
normalProgress()
assertDormant()
stub.world.complete({ 783, 298 })
stub.world.setLevel(50)
stub.fire("QUEST_LOG_UPDATE")
assert(not companion.Character.Current(who) and read("identity").level == 50 and read("flags", 298).completed)
local absent = read("quest", 287)
stub.world.accept(287, { 5, 1 })
local accepted = read("quest", 287)
assert(not companion.Character.Current(absent) and companion.Character.Current(accepted) and accepted.active)
stub.world.progress(287, 1, 2)
local partial = read("quest", 287)
assert(not companion.Character.Current(accepted) and partial.objectives[1].have == 2 and not partial.ready)
stub.world.accept(151, { { required = 8, type = "item" } })
stub.world.accept(257, { 6 })
play("track 287 151 257")
assert(active() == log and engine.GetLiveStep() == 1)
local firstLog = host.Guides.Get(log)
engine.ToggleGoal(1, 1)
stub.advance(0.25)
assert(engine.GetLiveStep() == 2 and not stub.world.completed[287])
assert(engine.Skip() == 2)
stub.advance(0.25)
assert(engine.GetLiveStep() == 3)
play("track 151 287 257")
local revised = host.Guides.Get(log)
assert(revised ~= firstLog and revised.steps[1].goals[1].quest == 151)
assert(engine.GetStepView(1).status == "skipped" and engine.GetStepView(2).status == "done")
assert(engine.GetLiveStep() == 3)
play("update")
assert(host.Guides.Get(log) == revised)
-- While dispatching, ReplaceSteps must refuse without changing the guide.
local retry = host.On("GUIDE_CHANGED", function()
    _G.SlashCmdList.POLESTARCOMPLETIONISTGUIDE("track 151 287 257 28")
end)
stub.world.accept(28, { { required = 1, type = "object" } })
host.Fire("GUIDE_CHANGED", log)
host.Off(retry)
assert(host.Guides.Get(log) == revised)
stub.advance(0.1)
assert(#host.Guides.Get(log).steps == 4)
play("track 151 287 257")
revised = host.Guides.Get(log)
assert(#revised.steps == 3 and engine.GetLiveStep() == 3)
host.API.version = 2
play("track 287 151")
host.API.version = 1
assert(host.Guides.Get(log) == revised and active() == log)
play("point 1429 0.3 0.8")
local waypoint = engine.GetWaypoint()
assert(active() ~= log and waypoint and waypoint.map == 1429 and waypoint.x == 30 and waypoint.y == 80)
local guided, caller = nav.Active()
local target = nav.Target()
assert(guided and not caller and target.kind == "goto" and target.map == 1429)
assert(math.abs(target.x - 0.3) < 1e-8 and math.abs(target.y - 0.8) < 1e-8)
-- Test observation only. The addon neither reads nor writes private pin layers.
local pins = host.Pins.GetLayer("nav.target")
assert(pins and #pins == 1 and pins[1].map == 1429 and pins[1].x == 30 and pins[1].y == 80)
assert(nav.Navigate("Example", 1429, 0.3, 0.8, "Example"))
play("back")
assert(select(2, nav.Active()) == "Example" and nav.Cancel("Example"))
play("back")
normalProgress()
play("track 151 287 257")
assert(active() == log and engine.GetLiveStep() == 3)
local ongoing = read("quest", 257)
stub.world.finish(257)
stub.advance(0.5)
local finished = read("quest", 257)
assert(not companion.Character.Current(ongoing) and finished.ready and finished.complete and not finished.turnedInAt)
assert(engine.GetStepView(3).status == "done" and not stub.world.completed[257])
stub.world.turnIn(257)
stub.advance(0.25)
local delivered = read("quest", 257)
assert(not companion.Character.Current(finished) and delivered.completed and delivered.turnedInAt and not delivered.active)
local tracked = read("quest", 151)
stub.world.abandon(151)
stub.advance(0.25)
local abandoned = read("quest", 151)
assert(not companion.Character.Current(tracked) and abandoned.removed and not abandoned.completed and not abandoned.turnedInAt)
local retained = host.Guides.Get(log)
play("update")
assert(host.Guides.Get(log) == retained and active() == log)
stub.world.accept(151, { { required = 8, type = "item" } })
assert(not companion.Character.Current(abandoned) and not read("quest", 151).removed)
assertDormant()
report(pin, "PASS: 1 to mixed 50, partial 287, ready vs hand-in 257, removal and reaccept 151 (stub client)")
play("back")
normalProgress()
-- Run the packaged worker / action gate through real registration and
-- replacement. The observation provider and inventory are scripted.
local proposed
local scheduler = companion.Scheduler
_G.C_QuestLog.GetTimeAllowed = function(q) if q == 28 then return 1800, 100 end end
assert(scheduler.Start(function(_, draft)
    draft.action = proposed
    return true
end, function(a)
    local revision, now = companion.Character.Stamp()
    return { current = true, available = true, matches = true, lossClear = true, slots = 0, copper = 0,
        seconds = 12, serial = revision, at = now, stackSize = 10, stackRoom = 0, freeSlots = 1,
        mechanics = { known = true, limit = a.quest == 28 and 1800 or 0,
            journey = { ready = true, group = true, supplies = true, travel = 60, work = 300, delivery = 10, reserve = 30 } } }
end))
local function action(request, expected)
    proposed = request
    scheduler.Invalidate("log")
    stub.advance(0.05)
    assert(select(3, scheduler.Plan()), scheduler.Status().refusal or scheduler.Status().state)
    play("open")
    local first = host.Guides.Get(active()).steps[1].goals[1]
    assert(first.t == expected, first.t)
    return first
end
local kill = action({ kind = "kill", quest = 287, objective = 1, npc = 1123 }, "kill")
assert(kill.quest == 287 and kill.oi == 1 and kill.npc == 1123)
local loot = action({ kind = "loot", quest = 151, objective = 1, item = 1528, quantity = 2 }, "collect")
assert(loot.quest == 151 and loot.oi == 1 and loot.count == 8)
local object = action({ kind = "interact", quest = 28, objective = 1, targetKind = "object", target = 15885 }, "interact")
assert(object.object == 15885 and object.oi == 1)
action({ kind = "wait", seconds = 2.5 }, "wait")
action({ kind = "defer", quest = 287, reason = "choice" }, "task")
scheduler.Stop()
play("back")
normalProgress()
for _, q in ipairs({ 151, 287, 28 }) do stub.world.abandon(q) end
command("open")
assert(progress() == after)
report(pin, "PASS: native quest tracking, tick and skip reorder, busy retry, waypoint and pin, version drift and return (stub client)")

-- Start the actual on-demand Free Mode against an empty Codex. The exclusion
-- uses a verified catalog ID from docs/research/release.md, with no quest data.
dofile("addon/Polestar_FreeMode/Order.lua")
dofile("addon/Polestar_FreeMode/Free.lua")
stub.addonLoaded("Polestar_FreeMode")
host.Codex.Register("meta", {})
local free = host.Free
free.State().out[86752] = true
assert(free.Start())
stub.advance(0.5)
assert(active() == free.GUIDE and free.State().from == normal and free.State().out[86752])
local state = stub.serialize(free.State())
local plan, original = host.Guides.Get(free.GUIDE), host.Guides.Get(spike)
for _, message in ipairs({ "open", "back", "update" }) do
    command(message)
    assert(active() == free.GUIDE and host.Guides.Get(free.GUIDE) == plan, message)
    assert(host.Guides.Get(spike) == original and stub.serialize(free.State()) == state, message)
end
for _, message in ipairs({ "track 287", "point 1429 0.3 0.8", "update", "back" }) do
    play(message)
    assert(active() == free.GUIDE and host.Guides.Get(free.GUIDE) == plan and stub.serialize(free.State()) == state)
    assert(host.Guides.Get(log) == revised)
end
local tabs, selected = engine.GetTabs()
assert(#tabs == 2 and selected == 2 and tabs[1].guideId == spike)
engine.SelectTab(1)
stub.advance(0.25)
assert(progress() == after and free.IsOn() and stub.serialize(free.State()) == state)
command("back")
normalProgress()
play("point 1429 0.3 0.8")
assert(engine.GetWaypoint() and free.IsOn() and stub.serialize(free.State()) == state)
play("back")
normalProgress()
assert(free.IsOn() and host.Guides.Get(free.GUIDE) == plan and stub.serialize(free.State()) == state)
report(pin, "PASS: real Polestar quest flags, registration, tick, replacement, navigation, return and Free Mode (stub client)")

assertDormant()
stub.fire("PLAYER_LOGOUT")
local snapshot = stub.serialize({ account = _G.PolestarDB, character = _G.PolestarCharDB,
    companion = _G.PolestarCompletionistCharDB, epoch = _G.GetServerTime() })
local file = assert(io.open(toc .. ".fixture", "w"))
assert(file:write("return ", snapshot))
assert(file:close())

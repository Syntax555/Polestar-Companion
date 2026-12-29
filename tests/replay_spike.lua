-- Optional replay from the isolated pinned Polestar tree. Engine, Guides and
-- Free internals below represent the player and test observations only.
local folder, pin = assert(arg[1]), assert(arg[2])
local report = print
package.path = "tests/lua/?.lua;" .. package.path
dofile("tests/lua/wow_stub.lua")
dofile("tests/lua/stub_world.lua")
local stub = _G.stub
stub.clientBuild = "70790"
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
for file in io.lines(folder .. "/" .. addon .. ".toc") do
    if file:match("%.lua$") then assert(loadfile(folder .. "/" .. file))(addon, companion) end
end
stub.addonLoaded(addon)
stub.login()
stub.fire("QUEST_LOG_UPDATE")
-- Exercise real Compat v1 functions against the pinned engine's simulated character.
local read = companion.Character.Read
local who = read("identity")
assert(who.level == stub.world.level and who.classID == stub.world.classID and who.storage == "ready")
local originalFlag = stub.world.completed[555]
stub.world.completed[555] = true
stub.fire("QUEST_LOG_UPDATE")
local observed = read("quest", 555)
assert(observed.completed and observed.polestar.completed)
stub.world.completed[555] = originalFlag
stub.fire("QUEST_LOG_UPDATE")
assert(not companion.Character.Current(observed) and read("quest", 555).completed == false)
local engine, nav = host.Engine, host.Nav.API
local function active()
    local tabs, index = engine.GetTabs()
    return tabs[index] and tabs[index].guideId
end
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
local tabs, selected = engine.GetTabs()
assert(#tabs == 2 and selected == 2 and tabs[1].guideId == spike)
engine.SelectTab(1)
stub.advance(0.25)
assert(progress() == after and free.IsOn() and stub.serialize(free.State()) == state)
report(pin, "PASS: real Polestar quest flags, registration, tick, replacement, navigation, return and Free Mode (stub client)")

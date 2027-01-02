-- Public surfaces only. The optional replay_spike.lua exercises the actual host engine.
local folder = (arg[1] or "addon/PolestarCompanion") .. "/"
local addon, normal = "PolestarCompanion", "ordinary/chapter"
local id = "lookup/polestarcompletionist/spike"

local function fixture()
    local f = { plans = 0, registrations = 0, replacements = 0, switches = 0, timers = {}, loggedIn = true }
    local env = {
        pcall = pcall, type = type, tonumber = tonumber, math = math, SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(),
        print = function(line) f.output = line end,
        GetLocale = function() return f.locale or "enUS" end,
        GetBuildInfo = function() return "1.60.1", f.build or "70790", nil, 16001 end,
        IsLoggedIn = function() return f.loggedIn end,
        UnitAffectingCombat = function(unit) assert(unit == "player") return f.combat == true end,
        C_Timer = { After = function(delay, cb)
            assert(delay == 0)
            f.timers[#f.timers + 1] = cb
        end },
    }
    env._G = env
    local host = { API = { version = 1 }, Engine = {}, Lookup = {}, Nav = { API = { version = 1 } } }
    f.host, f.env = host, env
    function host.On(message, callback)
        assert(message == "GUIDE_CHANGED" and not f.event)
        f.event = callback
        return callback
    end
    function host.Off(handle)
        if f.event == handle then f.event = nil end
    end
    function host.Lookup.RegisterPlanner(kind, builder)
        f.plans = f.plans + 1
        assert(kind == "polestarcompletionist")
        f.builder = builder
    end
    function host.Lookup.BuildGuide(kind, chapter)
        local def = f.builder(chapter)
        if f.substitute then def.steps = { {}, {} } end
        def.pack, def.id = "lookup", f.foreign or ("lookup/" .. kind .. "/" .. chapter)
        return def
    end
    function host.RegisterGuide(def)
        f.registrations = f.registrations + 1
        if f.rejectGuide then return false, "refused" end
        f.guide = def
        if f.onRegister then f.onRegister() end
        return true
    end
    function host.Engine.SetGuide(guide)
        f.switches = f.switches + 1
        assert(guide == normal or guide == id)
        if f.rejectSwitch then return false end
        f.event(guide)
        return true
    end
    function host.API.ReplaceSteps(guide, steps)
        f.replacements = f.replacements + 1
        assert(guide == id and f.guide and steps ~= f.guide.steps)
        assert(steps[1].goals[1] ~= f.guide.steps[1].goals[1])
        if f.rejectUpdate then return false, f.rejectUpdate end
        f.guide.steps = steps
        f.event(guide)
        return true
    end
    local nav = host.Nav.API
    function nav.Active() return f.active ~= nil, f.active end
    function nav.Estimate(a, b, c, map, x, y)
        f.estimated = { a, b, c, map, x, y }
        if f.onEstimate then f.onEstimate() end
        return f.seconds, f.reason
    end
    function nav.Navigate(owner, map, x, y)
        f.waypoint = { map, x, y }
        f.active = owner
        return true
    end
    function nav.Cancel(owner)
        f.cancelled = owner
        f.active = nil
        return true
    end
    function f.load(suffix)
        local ns = {}
        for file in io.lines(folder .. addon .. suffix .. ".toc") do
            if file:match("%.lua$") then
                local chunk = assert(loadfile(folder .. file))
                setfenv(chunk, env)
                chunk(addon, ns)
            end
        end
        assert(env.SLASH_POLESTARCOMPANIONSPIKE1 == "/pcspike" and f.plans == 0)
    end
    function f.run(input, expected)
        f.output = nil
        env.SlashCmdList.POLESTARCOMPANIONSPIKE(input)
        assert(f.output and f.output:find(expected, 1, true), input .. " -> " .. tostring(f.output))
    end
    return f
end

local function exercise(suffix)
    -- Companion first, late host, drift, login and absence of an observed return point.
    local f = fixture()
    local env, host, run = f.env, f.host, f.run
    f.load(suffix)
    run("", "/pcspike")
    run("open", "/pcstatus")
    env.Polestar = host
    f.loggedIn = false
    run("open", "/pcstatus")
    f.loggedIn, f.build = true, "70791"
    run("open", "/pcstatus")
    f.build, host.API.version = nil, 2
    run("open", "/pcstatus")
    assert(not f.event)
    host.API.version = 1
    run("open", "Select a normal guide")
    f.event("lookup/free/log")
    run("open", "Select a normal guide")
    f.event(normal)
    local nav = host.Nav.API
    nav.version = 2
    run("open", "Navigation API unavailable")
    nav.version, f.active = 1, "other"
    run("open", "current navigation")
    run("cancel", "No test target")
    f.active = "PolestarCompletionist.Spike"
    run("cancel", "No test target")
    assert(f.plans == 0 and not f.cancelled)
    f.active, f.foreign = nil, "lookup/free/log"
    run("open", "refused")
    assert(f.registrations == 0)
    f.foreign, f.rejectGuide = nil, true
    run("open", "refused")
    assert(f.switches == 0)
    f.rejectGuide, f.rejectSwitch = nil, true
    run("open", "refused")
    run("update", "Select the test")
    f.rejectSwitch = nil
    run("open", "Test guide open")
    run("open", "Test guide open")
    assert(f.plans == 1 and f.registrations == 2 and f.switches == 2)
    assert(f.builder("other") == nil and f.guide.id == id)
    assert(f.guide.title == "Polestar Companion • Completionist test")
    local original = f.guide.steps
    assert(original[1].goals[1].t == "task" and original[2].goals[2].t == "note")
    f.rejectUpdate = "invalid"
    run("update", "refused")
    assert(f.guide.steps == original)
    f.rejectUpdate = "busy"
    run("update", "retry queued")
    run("update", "retry queued")
    assert(#f.timers == 1 and f.replacements == 2)
    f.timers[1]()
    assert(#f.timers == 1 and f.replacements == 3 and f.guide.steps == original)
    run("update", "retry queued")
    f.event("lookup/free/log")
    f.event(id)
    f.timers[2]()
    assert(f.replacements == 4) -- switching away invalidated this retry, even after returning
    run("update", "retry queued")
    f.rejectUpdate = nil
    f.timers[3]()
    run("update", "already applied")
    assert(f.replacements == 6 and f.guide.steps[2].title ~= original[2].title)

    -- Only explicit, valid fractions and an available estimate may set a target.
    for _, args in ipairs({ "nav", "nav1429 0 1", "nav 0 0 1", "nav 1429 30 80", "nav 1429 -1 0",
        "nav 1429 0.1 1 x", "nav 1429 0,,3 0.8", "  nav 1429 1,5 0  " }) do
        run(args, "/pcspike")
    end
    assert(not f.estimated)
    local point = "  nav 1429 0,3 0,8  "
    run(point, "No reliable")
    f.reason = "busy"
    run(point, "busy")
    assert(not f.waypoint)
    f.reason, f.seconds = nil, 0
    run(point, "about 0 s")
    assert(f.waypoint[1] == 1429 and f.waypoint[2] == 0.3 and f.waypoint[3] == 0.8)
    local owner = f.active
    f.active = "other"
    run("cancel", "No test target")
    run("back", "current navigation")
    assert(not f.cancelled and f.active == "other")
    f.active = owner
    run("cancel", "cancelled")
    assert(f.cancelled == "PolestarCompletionist.Spike")
    f.rejectSwitch = true
    run("back", "refused")
    f.rejectSwitch = nil
    run("back", "Returned")
    run("back", "Select the test")
    assert(f.switches == 4)

    -- Polestar first, no snapshot, malformed capability and a failure without leaking its contents.
    local early = fixture()
    early.env.Polestar, early.locale = early.host, "deDE"
    early.load(suffix)
    early.event(normal)
    early.run("open", "Testguide geöffnet")
    assert(early.guide.title == "Polestar Companion • Completionist-Test")
    assert(early.guide.steps[1].goals[1].text:find("Hake"))
    early.host.API.ReplaceSteps = function() error("private message") end
    early.run("update", "nicht bestätigt")
    assert(not early.output:find("private message"))
    early.host.API.ReplaceSteps = nil
    early.run("update", "/pcstatus")
    early.env.Polestar = nil
    early.run("back", "/pcstatus")
    assert(early.switches == 1)
end

local function safety(suffix)
    local f = fixture()
    f.env.Polestar = f.host
    f.load(suffix)
    f.event(normal)
    f.combat = true
    f.run("open", "combat")
    local combat = f.env.UnitAffectingCombat
    f.env.UnitAffectingCombat = nil
    f.run("open", "combat")
    f.env.UnitAffectingCombat = function() return nil end
    f.run("open", "combat")
    -- Only the combat result is restricted. Loader checks also return false.
    local combatRead
    f.env.UnitAffectingCombat = function() combatRead = true return false end
    f.env.issecretvalue = function(value) return combatRead and value == false end
    f.run("open", "combat")
    f.env.issecretvalue = nil
    f.env.UnitAffectingCombat = function() error("unknown") end
    f.run("open", "combat")
    assert(f.plans == 0 and f.registrations == 0 and f.switches == 0)
    f.env.UnitAffectingCombat, f.combat = combat, false
    f.substitute = true
    f.run("open", "refused")
    assert(f.registrations == 0)
    f.substitute = nil
    f.onRegister = function()
        f.event("lookup/free/log")
        f.event(normal)
    end
    f.run("open", "changed")
    assert(f.registrations == 1 and f.switches == 0)
    f.run("open", "Test guide open")
    f.rejectUpdate = "busy"
    f.run("update", "retry queued")
    f.combat, f.rejectUpdate = true, nil
    f.timers[1]()
    for _, op in ipairs({ "update", "back", "nav 1429 0.3 0.8" }) do f.run(op, "combat") end
    assert(f.replacements == 1 and f.switches == 1 and not f.estimated)
    f.combat, f.seconds = false, 5
    f.onEstimate = function() f.event("lookup/free/log") end
    f.run("nav 1429 0.3 0.8", "changed")
    assert(not f.waypoint and not f.cancelled)
    f.event(id)
    f.onEstimate = function() f.combat = true end
    f.run("nav 1429 0.3 0.8", "changed")
    assert(not f.waypoint and not f.cancelled)
    f.combat, f.onEstimate = false, nil
    f.run("nav 1429 0.3 0.8", "Test target set")
    f.combat = true
    f.run("cancel", "combat")
    assert(f.active and not f.cancelled)
    f.combat = false
    f.run("cancel", "cancelled")
    f.run("back", "Returned")
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    exercise(suffix)
    safety(suffix)
    local f = fixture()
    f.env.Polestar = f.host
    f.load(suffix)
    f.event(normal)
    f.run("open", "Test guide open")
    f.rejectUpdate = "busy"
    f.run("update", "retry queued")
    f.rejectUpdate, f.seconds = nil, 5
    f.onEstimate = function() f.env.C_AddOns.DoesAddOnExist = function() return true end end
    f.run("nav 1429 0.3 0.8", "changed")
    f.timers[1]()
    assert(not f.waypoint and not f.cancelled and f.replacements == 1 and f.switches == 1)
end
print("PASS: load orders, isolation, refusals, bounded retries, owner checks and return (mock)")

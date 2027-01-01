-- Isolate the shared v1 adapter from scheduling and UI. These checked-plan
-- doubles exercise races inside public callbacks. The pinned-engine replay
-- separately runs the real validator, scheduler, manual marks and selection.
local fixture = dofile("tests/fixtures/character.lua")
local normal, foreign = "example/guide", "lookup/free/log"
local chapter = "lookup/polestarcompletionistroute/alpha-7"
local accept = { kind = "accept", quest = 7 }
local kill = { kind = "kill", quest = 7, objective = 1, npc = 6 }
local delivery = { kind = "turnIn", quest = 7 }
local function setup(suffix)
    local _, f, env, _, ns = fixture(suffix)
    f:login()
    local g = ns.Guide
    local d = dofile("tests/fixtures/guide.lua")(f, env, ns)
    ns.Alpha = { Selection = function() d.revoked = d.revoked + 1 end }
    function ns.Scheduler.Plan() return d.plan, d.generation, not d.stale end
    function d.propose(request)
        d.plan = { policy = "completionist", settingsRevision = ns.Settings.Revision(),
            action = { state = "feasible", mode = "advisory", request = request,
                requires = { objectiveTotal = request.kind == "kill" and 10 or nil } } }
        d.generation = d.generation + 1
    end
    function d.authorized() return d.valid end
    function d.send(initial, success, reason)
        local ok, why = g.Publish(d.ticket, initial, d.authorized)
        assert(ok == success and (not reason or why == reason), tostring(why))
        assert(d.forbidden == 0)
    end
    function d.begin()
        d.ticket = assert(g.Begin())
        assert(g.Current(d.ticket))
    end
    assert(not g.Begin() and d.listener and not d.builder)
    d.select(foreign)
    assert(not g.Begin())
    d.select(normal)
    d.propose(accept)
    return d, g
end

local function session(suffix)
    local d, g = setup(suffix)
    d.occupied = true
    assert(not g.Begin())
    d.occupied = false
    d.begin()
    d.send(false, false, "inactive")
    d.valid = false
    d.send(true, false)
    d.valid = true
    d.plan.policy = "toy"
    d.send(true, false, "stale")
    d.plan.policy, d.plan.settingsRevision = "completionist", -1
    d.send(true, false, "stale")
    d.propose(accept)
    d.env.SlashCmdList.POLESTARCOMPANIONGUIDE("open")
    assert(not d.builder and d.switches == 0)
    d.send(true, true, "opened")
    local def = d.defs[chapter]
    assert(d.active == chapter and d.registrations == 1 and d.switches == 1)
    assert(def.steps[1].goals[1].t == "task" and not def.steps[1].goals[2])
    d.send(true, false, "inactive")
    d.propose(accept)
    d.send(false, true, "same")
    d.propose({ kind = "accept", quest = 183 })
    d.send(false, false, "chapter")
    d.propose({ kind = "kill", quest = 7, objective = 2, npc = 6 })
    d.send(false, false, "chapter")
    d.propose(kill)
    d.f.combat = true
    d.send(false, false, "paused")
    d.f.combat, d.occupied, d.owner = false, true, "foreign"
    d.send(false, false)
    assert(not g.Return(d.ticket, d.authorized))
    d.occupied, d.owner, d.ns.PrivateDisabled = false, nil, true
    d.send(false, false)
    d.ns.PrivateDisabled, d.stale = nil, true
    d.send(false, false, "stale")
    assert(d.replacements == 0 and d.revoked == 0)
    d.stale, d.reason = false, "busy"
    d.send(false, false, "busy")
    d.reason = nil
    d.send(false, true, "updated")
    local goal = def.steps[1].goals[1]
    assert(goal.t == "kill" and goal.quest == 7 and goal.npc == 6 and goal.oi == 1 and goal.count == 10)
    d.propose({ kind = "kill", quest = 7, objective = 1, npc = 708 })
    d.send(false, false, "chapter")
    assert(d.replacements == 2)
    d.propose(delivery)
    d.send(false, true, "updated")
    local goals = def.steps[1].goals
    assert(goals[1].t == "task" and goals[2].t == "complete" and goals[2].quest == 7)
    assert(d.replacements == 3 and d.switches == 1 and d.revoked == 0)
    -- Explicit Start can re-adopt the active owned guide after a stop.
    local prior = d.ticket
    d.begin()
    assert(not g.Current(prior) and not g.Return(prior, d.authorized))
    d.send(true, true)
    assert(d.registrations == 1 and d.replacements == 3 and d.switches == 1)
    d.valid = false
    assert(not g.Return(d.ticket, d.authorized))
    d.valid = true
    assert(g.Return(d.ticket, d.authorized) and d.active == normal and d.switches == 2)
    assert(not g.Return(d.ticket, d.authorized) and d.revoked == 0 and d.forbidden == 0)
end

local function interrupted(suffix)
    local d, g = setup(suffix)
    local revoke
    d.api.Active = function()
        if revoke then d.valid = false end
        return false
    end
    d.begin()
    d.send(true, true)
    d.propose(kill)
    revoke = true
    d.send(false, false, "changed")
    d.valid = true
    assert(not g.Return(d.ticket, d.authorized))
    assert(d.switches == 1 and d.replacements == 0)
    d, g = setup(suffix)
    d.begin()
    d.build = function(def) def.steps = {} end
    d.send(true, false, "refused")
    d.build = function() d.generation = d.generation + 1 end
    d.send(true, false, "changed")
    assert(d.registrations == 0)
    d.build, d.register = nil, function() d.valid = false end
    d.send(true, false, "changed")
    assert(d.registrations == 1 and d.switches == 0)
    d.valid = true
    d.begin()
    d.send(true, true)
    assert(d.registrations == 1)
    d.propose(kill)
    d.reason = "busy"
    d.send(false, false, "busy")
    d.select(foreign)
    d.select(chapter)
    d.reason = nil
    d.send(false, false, "inactive")
    assert(not g.Return(d.ticket, d.authorized) and not g.Begin())
    assert(d.revoked == 1 and d.replacements == 1 and d.switches == 1)
    d.select(normal)
    d.begin()
    d.send(true, false, "chapter") -- no replacement of an inactive chapter
    d.propose(accept)
    d.send(true, true)
    d.select(chapter) -- an unsolicited same-ID revision cannot extend consent
    assert(not g.Current(d.ticket) and d.revoked == 2)
    d.select(normal)
    d.begin()
    d.send(true, false, "changed")
    d, g = setup(suffix)
    d.begin()
    d.send(true, true)
    d.select(nil)
    assert(not g.Current(d.ticket) and d.revoked == 1 and not g.Begin())

    d, g = setup(suffix)
    d.begin()
    d.silent = true
    d.send(true, false, "failed")
    assert(not g.Current(d.ticket) and not g.Begin())
    d.silent = false
    d.select(normal)
    d.begin()
    d.send(true, true)
    d.propose(kill)
    d.host.API.version = 2
    d.send(false, false)
    d.host.API.version = 1
    d.host.API.ReplaceSteps = function() error("substituted API") end
    d.send(false, false, "changed")
    d.env.Polestar = {}
    assert(not g.Current(d.ticket) and not g.Return(d.ticket, d.authorized))
    assert(d.replacements == 0 and d.switches == 2)
end

local function waypoint(suffix)
    local d, g = setup(suffix)
    d.propose({ kind = "travel", map = 1429, x = 0.3, y = 0.8 })
    d.begin()
    d.send(true, true)
    local goal = d.defs[d.active].steps[1].goals[1]
    assert(goal.t == "goto" and goal.map == 1429 and goal.x == 30 and goal.y == 80)
    d.target, d.occupied = { kind = "goto", map = 1429, x = 0.3, y = 0.8 }, true
    d.owner = "other"
    assert(not g.Return(d.ticket, d.authorized))
    d.owner, d.target.kind = nil, "manual"
    assert(not g.Return(d.ticket, d.authorized))
    d.target.kind = "goto"
    assert(g.Return(d.ticket, d.authorized) and d.active == normal and d.forbidden == 0)
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    session(suffix)
    interrupted(suffix)
    waypoint(suffix)
end
print("PASS: both manifests, guarded alpha guide, stable identity, no-op, host drift, navigation and explicit return")

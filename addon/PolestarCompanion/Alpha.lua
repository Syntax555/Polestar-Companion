-- Single session controller. No persisted consent, automatic login start,
-- timer, extra event frame or direct host/waypoint calls.
local _, ns = ...
local alpha, scheduler, provider = {}, ns.Scheduler, ns.Provider
ns.Alpha = alpha
local run, ticket, gate, resumeFollow
local state, reason, epoch = "off", "pending", 0
local nextKind, nextQuest, available, held
local function display(value, why)
    state, reason = value, why
    if ns.Controls then ns.Controls.Refresh() end
end

function alpha.Status()
    return { state = state, reason = reason, kind = nextKind, quest = nextQuest,
        held = held, available = available, follow = run and run.follow or false,
        canReturn = ticket and ticket.opened == true or false,
        stale = nextKind ~= nil and state ~= "ready" and state ~= "following" }
end

local function retire()
    epoch = epoch + 1
    if run then
        run = nil
        scheduler.Stop()
    end
end

function alpha.Reset(why)
    if not run and not ticket and state == "off" and not why then return end
    retire()
    ns.Guide.Forget(ticket)
    resumeFollow = nil
    ticket, gate, nextKind, nextQuest, available, held = nil, nil, nil, nil, nil, nil
    display("off", why or "pending")
end

function alpha.Selection()
    if ticket then alpha.Reset("selection") end
end

local function hold(why)
    retire()
    display("held", why or "provider")
    return false, reason
end

function alpha.Suspend(why)
    if why ~= "paused" then resumeFollow = nil end
    if run then
        if why == "paused" and run.follow then resumeFollow = run.settings end
        retire()
        display(ticket and ticket.opened and "paused" or "held", why or "paused")
    end
end

function alpha.Pause()
    if not run then return false, "paused" end
    alpha.Suspend("paused")
    return true
end

function alpha.Stop()
    resumeFollow = nil
    retire()
    nextKind, nextQuest, available, held = nil, nil, nil, nil
    display("stopped")
    return true
end

local function current(r)
    if not run or run ~= r or r.epoch ~= epoch or r.settings ~= ns.Settings.Revision() then return false end
    return provider.Gate(gate) ~= nil and run == r and r.epoch == epoch
end

-- A capability check can call back into Pause, Stop or a new Start.
-- Never suspend the replacement run on behalf of the retired one.
local function refuse(r, why)
    if run ~= r then return false, "stale" end
    return hold(why or "stale")
end

local function schedule(r, kind, arg)
    if run ~= r then return false, "stale" end
    scheduler.Invalidate(kind, arg)
    if run ~= r then return false, "stale" end
    if not scheduler.Scheduled() then return hold("provider") end
    return true
end

local function finish(r, token, result, refusal)
    if run ~= r then return end
    if result ~= "idle" then
        if result == "combat" or result == "combatUnknown" then return alpha.Suspend("combat") end
        return hold(refusal or (result == "stale" and "stale" or "provider"))
    end
    local ready, why = ns.Guide.Current(ticket)
    if not ready or not current(r) then return refuse(r, why) end
    local plan, generation, fresh = scheduler.Plan()
    if run ~= r then return end
    if not fresh or generation ~= token then return hold("stale") end
    -- A freshly checked but identical goal needs no second inspection or
    -- guide call. The native tracker handles counters on this same target.
    if r.follow and not r.initial and not r.resume and r.index.Unchanged(plan.action) then
        available, held = r.index.available, r.index.held
        display("following", r.index.reason)
        return
    end
    local function valid()
        if not current(r) or (not r.initial and not r.resume and not r.follow) then return false end
        local out, serial, usable = scheduler.Plan()
        return usable and out == plan and serial == token and run == r
    end
    local checked = ns.Actions.Check(plan.action.request, r.index.Inspect, token, r.index.Certified)
    if checked.state ~= "feasible" or not valid() then
        if run == r then return hold(checked.reason or "stale") end
        return
    end
    local ok, status = ns.Guide.Publish(ticket, r.initial, valid)
    if run ~= r then return end
    if not ok then
        if status == "busy" and not r.retry and valid() then
            r.retry = true
            return schedule(r, "log")
        end
        return refuse(r, status)
    end
    if not valid() then return refuse(r) end
    local request = checked.request
    if status ~= "same" or r.resume then r.index.Commit(checked) end
    r.initial, r.resume, r.retry = false, false, false
    nextKind, nextQuest = request.kind, request.quest
    available, held = r.index.available, r.index.held
    display(r.follow and "following" or "ready", r.index.reason)
end

local function launch(resume)
    if run then return false, "busy" end
    local expected = epoch
    local anchor, why = provider.Gate(resume and gate or nil)
    if epoch ~= expected then return false, "stale" end
    if not anchor then return hold(why) end
    if resume then
        local valid, failure = ns.Guide.Current(ticket)
        if epoch ~= expected then return false, "stale" end
        if not valid then return hold(failure) end
    else
        local session, failure = ns.Guide.Begin()
        if epoch ~= expected then
            ns.Guide.Forget(session)
            return false, "stale"
        end
        if not session then return hold(failure) end
        gate, ticket = anchor, session
    end
    epoch = epoch + 1
    expected = epoch
    local index = provider.New(gate, expected)
    if epoch ~= expected then return false, "stale" end
    if not index then return hold("provider") end
    local r = { index = index, epoch = epoch, settings = ns.Settings.Revision(), initial = not resume,
        resume = resume, follow = resume and resumeFollow == ns.Settings.Revision() or false }
    resumeFollow = nil
    local function settle(...)
        local ok = pcall(finish, r, ...)
        if not ok and run == r then hold("provider") end
    end
    local callbacks = { Begin = index.Begin, Finish = settle, Certified = index.Certified }
    if not scheduler.Start(index.Step, index.Inspect, index, callbacks) then
        return hold("busy")
    end
    if epoch ~= expected then
        scheduler.Stop()
        return false, "stale"
    end
    run = r
    display("starting")
    return schedule(r, "log")
end

local function guarded(fn, ...)
    local ok, accepted, why = pcall(fn, ...)
    if ok then return accepted, why end
    return hold("provider")
end

function alpha.Start() return guarded(launch, false) end
function alpha.Resume()
    if state ~= "paused" or not ticket or not ticket.opened then return false, "paused" end
    return guarded(launch, true)
end

local function follow()
    local r = run
    if not r or state ~= "ready" then return false, "stale" end
    local valid, why = ns.Guide.Current(ticket)
    if not valid or not current(r) then return refuse(r, why) end
    r.follow = true
    display("following", reason)
    -- Follow may be clicked another server second after Start.
    if not select(3, scheduler.Plan()) then
        if run ~= r then return false, "stale" end
        display("starting")
        return schedule(r, "log")
    end
    return run == r
end
function alpha.Follow() return guarded(follow) end

local function restore()
    if not ticket or not ticket.opened then return false, "selection" end
    alpha.Stop()
    local expected, previous, settings = epoch, ticket, ns.Settings.Revision()
    local function valid()
        return provider.Gate(gate) ~= nil and ticket == previous and epoch == expected
            and ns.Settings.Revision() == settings
    end
    if not valid() then return false, "stale" end
    local ok, why = ns.Guide.Return(previous, valid)
    if ok then alpha.Reset() else display("stopped", why) end
    return ok, why
end
function alpha.Return() return guarded(restore) end

local changes = {
    QUEST_LOG_UPDATE = "log", QUEST_ACCEPTED = "quest", QUEST_TURNED_IN = "quest",
    QUEST_WATCH_UPDATE = "quest", GOSSIP_SHOW = "log", GOSSIP_CLOSED = "log",
    GOSSIP_OPTIONS_REFRESHED = "log", PLAYER_MAP_CHANGED = "zone", ZONE_CHANGED = "zone",
    ZONE_CHANGED_INDOORS = "zone", ZONE_CHANGED_NEW_AREA = "zone", PLAYER_STOPPED_MOVING = "position",
    PLAYER_LEVEL_UP = "log", NEUTRAL_FACTION_SELECT_RESULT = "log", BAG_UPDATE_DELAYED = "bags",
    PLAYER_CONTROL_GAINED = "recovery",
}
-- Called by the existing character frame after scoped revision invalidation.
-- Never plan, inspect a catalog or call a guide writer in event dispatch.
function alpha.Event(event, arg)
    if event == "PLAYER_REGEN_DISABLED" then return alpha.Suspend("combat") end
    if event == "PLAYER_DEAD" or event == "UNIT_CONNECTION" or event == "PLAYER_CONTROL_LOST"
        or event == "QUEST_REMOVED" or event == "CONFIRM_SUMMON" or event == "PARTY_INVITE_REQUEST" then
        return alpha.Suspend("stale")
    end
    if not run then return end
    local kind = changes[event]
    if not kind then return end
    if not run.initial and not run.resume and not run.follow then return alpha.Suspend("stale") end
    local r = run
    r.retry = false
    if state ~= "starting" then display("starting") end
    schedule(r, kind, arg)
end

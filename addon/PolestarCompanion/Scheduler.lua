-- One private planning lane. No frame or event subscriptions until a worker starts.
local _, ns = ...
local scheduler = {}
ns.Scheduler = scheduler

local ID_LIMIT = 128
local events = {
    QUEST_ACCEPTED = "quest", QUEST_REMOVED = "quest", QUEST_TURNED_IN = "quest",
    QUEST_WATCH_UPDATE = "quest", QUEST_LOG_UPDATE = "log", BAG_UPDATE_DELAYED = "bags",
    ZONE_CHANGED = "zone", ZONE_CHANGED_INDOORS = "zone", ZONE_CHANGED_NEW_AREA = "zone",
    PLAYER_STARTED_MOVING = "position", PLAYER_STOPPED_MOVING = "position", PARTY_KILL = "kills",
    PLAYER_DEAD = "recovery", PLAYER_ALIVE = "recovery", PLAYER_UNGHOST = "recovery",
    UNIT_CONNECTION = "recovery", PLAYER_LEAVING_WORLD = "recovery", PLAYER_ENTERING_WORLD = "recovery",
    PLAYER_LOGOUT = "recovery", PARTY_INVITE_REQUEST = "recovery", PARTY_INVITE_CANCEL = "recovery",
    GROUP_ROSTER_UPDATE = "recovery", GROUP_JOINED = "recovery", GROUP_LEFT = "recovery",
    PLAYER_MAP_CHANGED = "zone", PLAYER_CONTROL_LOST = "recovery", PLAYER_CONTROL_GAINED = "recovery",
    PLAYER_PVP_FLAG_CHANGED = "recovery", CALENDAR_UPDATE_EVENT_LIST = "recovery",
    UPDATE_FACTION = "recovery", FACTION_STANDING_CHANGED = "recovery",
    CONFIRM_SUMMON = "recovery", CANCEL_SUMMON = "recovery",
    PLAYER_REGEN_DISABLED = "pause", PLAYER_REGEN_ENABLED = "resume",
}

local frame, worker, inspect, context, armed, running, combat
local pending, job, published, driver, delivery
local generation, state = 0, "stopped"
local lastSteps, lastMs, refusal = 0, nil, nil
local slices, steps, overruns, peak = 0, 0, 0, nil

-- A new job cannot make a stale planner snapshot current. Keep this binding
-- private until publication, outside the worker's mutable draft.
local function policyStamp(binding)
    local serial, at = ns.Character.Stamp()
    local id, version, revision, observed, when, settings, planVersion = context:Stamp()
    if not serial or observed ~= serial or not at or when ~= at or settings ~= ns.Settings.Revision() then
        return false
    end
    if binding then
        return serial == binding.serial and at == binding.at and settings == binding.settingsRevision
            and id == binding.policy and version == binding.policyVersion and revision == binding.policyRevision
            and planVersion == binding.planVersion
    end
    if type(id) ~= "string" or id == ""
        or type(version) ~= "number" or version < 1 or version % 1 ~= 0
        or type(revision) ~= "number" or revision < 0 or revision % 1 ~= 0
        or (planVersion ~= nil and (type(planVersion) ~= "number" or planVersion < 0 or planVersion % 1 ~= 0)) then
        return false
    end
    return { policy = id, policyVersion = version, policyRevision = revision,
        settingsRevision = settings, serial = serial, at = at, planVersion = planVersion }
end

-- Borrowed read-only result. The old plan remains visible during work as stale.
function scheduler.Plan()
    local result = published
    if not result then return nil, nil, false end
    local current = result.token == generation
    if current and result.plan.action then current = ns.Recovery.Current(result.plan.action) end
    if current and context then
        local ok, fresh = pcall(policyStamp, result.plan)
        current = ok and fresh
    end
    if result ~= published then return nil, nil, false end
    return result.plan, result.token, current and result.token == generation
end

-- Event dispatch only needs the wake result. Avoid allocating a full
-- diagnostics table for every member of a coalesced burst.
function scheduler.Scheduled()
    return state == "scheduled" and armed ~= nil
end

function scheduler.Status()
    return {
        state = state, generation = generation, count = pending and pending.count or 0, refusal = refusal,
        slices = slices, totalSteps = steps, overruns = overruns, peakMs = peak,
        reconcile = pending and pending.reconcile or false, steps = lastSteps, elapsedMs = lastMs,
    }
end

local function readable(value)
    local guard = _G.issecretvalue
    return not guard or guard(value) == false
end

local function validID(id)
    return readable(id) and type(id) == "number" and id > 0 and id <= 2147483647 and id % 1 == 0
end

local function stamp()
    local t = _G.debugprofilestop()
    if readable(t) and type(t) == "number" and t >= 0 and t < math.huge then return t end
end

local function fighting()
    local value = _G.UnitAffectingCombat("player")
    if readable(value) and type(value) == "boolean" then return value end
end

local function sleep(reason)
    state = reason
    if armed then
        armed = nil
        -- Invalidate the handle first. Retry a refused detach once, never poll.
        if not pcall(frame.SetScript, frame, "OnUpdate", nil)
            and not pcall(frame.SetScript, frame, "OnUpdate", nil) then state = "frameUnknown" end
    end
end

-- Keep the union of invalidations until successful publication. An interrupted
-- worker may already have consumed part of the batch in its private draft.
local function discard(reason)
    job, delivery = nil, nil
    generation = generation + 1
    sleep(reason)
end

-- Policy switches retire even a complete advisory. Retain the dirty batch
-- and the one listener set, but wait for an explicit restart.
function scheduler.PolicyChanged(planner)
    if not context or planner ~= context then return false end
    published = nil
    discard(pending and "cancelled" or "idle")
    return true
end

local function fresh(token)
    if token ~= generation then return false end
    if job.binding and not policyStamp(job.binding) then
        if token == generation then discard("stale") end
        return false
    end
    return token == generation
end

local function snapshot()
    local quests = {}
    for id in pairs(pending.ids) do quests[#quests + 1] = id end
    table.sort(quests)
    return {
        quests = quests, settings = pending.settings, log = pending.log, bags = pending.bags, zone = pending.zone,
        position = pending.position, kills = pending.kills, reconcile = pending.reconcile, recovery = pending.recovery,
    }
end

local function slice(token)
    lastSteps, lastMs, refusal = 0, nil, nil
    local ok, locked = pcall(fighting)
    if not ok or locked == nil then return sleep("combatUnknown") end
    if locked then
        combat = true
        return sleep("combat")
    end
    local timed, start = pcall(stamp)
    if not timed or not start then return sleep("clockUnknown") end
    if generation ~= token then return end
    if delivery then
        -- Native publication runs in its own callback, outside host dispatch.
        -- Detach before the writer can cause a new observation or Stop.
        delivery = nil
        sleep("idle")
        driver.Finish(token, "idle")
        local now = stamp()
        if now and now >= start then
            lastMs = now - start
            if not peak or lastMs > peak then peak = lastMs end
            if lastMs > ns.Settings.Limits() then overruns = overruns + 1 end
        end
        return
    end
    if not job then
        if driver then
            driver.Begin(token)
            if generation ~= token then return end
        end
        local binding = context and policyStamp()
        if generation ~= token then return end
        if context and not binding then return discard("stale") end
        job = { changes = snapshot(), draft = {}, binding = binding }
    elseif not fresh(token) then return end
    local previous = start
    local target, limit = ns.Settings.Limits()
    for i = 1, limit do
        local success, done
        if job.ready then success, done = true, "reconciled"
        else success, done = pcall(worker, job.changes, job.draft, token) end
        -- Even the final step can cancel itself, stop, or invalidate another ID.
        if not fresh(token) then return end
        lastSteps = i
        if not success then return discard("workerError") end
        if driver and done == "held" then
            refusal = job.draft.reason
            return discard("held")
        end
        -- The bridged worker also pays for a fresh independent action check.
        -- Yield before this indivisible step, then again before native delivery.
        if driver and done == "reconciled" and not job.ready then
            job.ready, done = true, false
        end
        -- Only one immediate action can be supported by this observation.
        -- Check it after the last worker step, inside the timed slice.
        local checked
        if done ~= false then
            if done ~= true and done ~= "reconciled" then return discard("workerError") end
            if pending.reconcile and done ~= "reconciled" then return discard("incomplete") end
            if job.draft.actions ~= nil then return discard("invalidAction") end
            if inspect or job.draft.action ~= nil then
                checked = ns.Actions.Check(job.draft.action, inspect, token, driver and driver.Certified)
                if generation ~= token then return end
                if checked.state ~= "feasible" then
                    refusal = checked.reason
                    return discard(checked.state .. "Action")
                end
            end
        end
        local measured, now = pcall(stamp)
        if not fresh(token) then return end
        if not measured or not now or now < previous then
            lastMs = nil
            return discard("clockUnknown")
        end
        previous, lastMs = now, now - start
        if not peak or lastMs > peak then peak = lastMs end
        if lastMs > target then overruns = overruns + 1 end
        if done ~= false then
            local plan = job.draft
            if checked then
                plan = job.binding or {}
                if job.binding and (plan.serial ~= checked.serial or plan.at ~= checked.at) then
                    return discard("stale")
                end
                plan.action = checked
            end
            published = { plan = plan, token = token }
            job, pending = nil, nil
            if driver then
                delivery, state = true, "delivering"
                return
            end
            return sleep("idle")
        end
        if job.ready or lastMs >= target then break end
    end
end

-- One transient OnUpdate instead of a polling driver or a chain of zero-delay
-- timers. A detached callback cannot consume a replacement generation.
local function wake()
    if armed or not pending then return end
    if combat then return sleep("combat") end
    local token = generation
    local function tick()
        if running or armed ~= tick or token ~= generation then return end
        local listener = driver
        running = true
        local ok = pcall(slice, token)
        slices, steps = slices + 1, steps + lastSteps
        running = false
        if not ok and generation == token then discard("unknown") end
        if listener and listener == driver and not armed and state ~= "idle" and state ~= "superseded" then
            pcall(listener.Finish, token, state, refusal)
        end
    end
    state, armed = "scheduled", tick
    if not pcall(frame.SetScript, frame, "OnUpdate", tick) then
        state, armed = "frameUnknown", nil
    end
end

local function mark(kind, id)
    if delivery then discard("superseded") end
    if not pending then
        generation = generation + 1
        pending = { ids = {}, count = 0 }
    elseif job then
        discard("superseded")
    end
    if kind == "settings" then pending.reconcile = true end
    if kind ~= "quest" then
        pending[kind] = true
    elseif not pending.reconcile then
        local ok, valid = pcall(validID, id)
        if not ok or not valid or (not pending.ids[id] and pending.count == ID_LIMIT) then
            -- Lost precision requires an explicit staged reconciliation by the worker.
            pending.ids, pending.count, pending.reconcile = {}, 0, true
        elseif not pending.ids[id] then
            pending.ids[id], pending.count = true, pending.count + 1
        end
    end
    wake()
    return generation
end

local function onEvent(_, event, id)
    if not worker then return end
    local kind = events[event]
    if kind == "pause" then
        combat = true
        if running then discard("combat")
        elseif armed then sleep("combat") end
    elseif kind == "resume" then
        combat = false
        if state == "combat" or state == "combatUnknown" then wake() end
    elseif kind then
        mark(kind, id)
    end
end

local function listen(bridged)
    frame = frame or _G.CreateFrame("Frame")
    -- The character adapter already tracks the scoped worker's signals.
    if bridged then return true end
    frame:SetScript("OnEvent", onEvent)
    for event in pairs(events) do
        local registered = frame:RegisterEvent(event)
        if registered ~= true and not (registered == nil and frame:IsEventRegistered(event) == true) then
            return false
        end
    end
    return true
end

local function detach()
    if frame then
        pcall(frame.SetScript, frame, "OnUpdate", nil)
        pcall(frame.UnregisterAllEvents, frame)
        pcall(frame.SetScript, frame, "OnEvent", nil)
    end
end

function scheduler.Start(step, inspectAction, planner, callbacks)
    if ns.PrivateDisabled or worker or type(step) ~= "function" or (inspectAction ~= nil and type(inspectAction) ~= "function") then
        return false
    end
    if planner ~= nil and (not inspectAction or type(planner) ~= "table" or type(planner.Stamp) ~= "function") then
        return false
    end
    if callbacks and (not planner or type(callbacks) ~= "table" or type(callbacks.Begin) ~= "function"
        or type(callbacks.Finish) ~= "function") then return false end
    local ok, ready = pcall(listen, callbacks)
    if not ok or not ready then
        detach()
        state = "eventsUnknown"
        return false
    end
    worker, inspect, context, state, combat = step, inspectAction, planner, "idle", false
    driver = callbacks
    lastSteps, lastMs, refusal = 0, nil, nil
    return true
end

function scheduler.Invalidate(kind, id)
    if not worker then return nil end
    if kind == "settings" or kind == "quest" or kind == "log" or kind == "bags" or kind == "zone"
        or kind == "position" or kind == "kills" or kind == "recovery" then
        return mark(kind, id)
    end
end

function scheduler.Cancel(token)
    if not pending or token ~= generation then return false end
    discard("cancelled")
    return true
end

function scheduler.Resume()
    if not pending or armed then return false end
    -- Recover from a missed combat-end event only after an affirmative check.
    if combat then
        local ok, locked = pcall(fighting)
        if not ok or locked ~= false then return false end
        combat = false
    end
    wake()
    return armed ~= nil
end

function scheduler.Stop()
    if not worker then return end
    driver = nil
    worker, inspect, context, pending, published, refusal = nil, nil, nil, nil, nil, nil
    discard("stopped")
    detach()
end

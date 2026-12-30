-- Advisory review of one caller-selected dungeon, character and difficulty.
-- No catalog scan, saved plan, automatic entry, acceptance or reset.
local _, ns = ...
local dungeons = {}
ns.Dungeons = dungeons

local function id(n)
    return type(n) == "number" and n > 0 and n <= 2147483647 and n % 1 == 0
end

local function list(t, limit)
    if type(t) ~= "table" then return false end
    local n = 0
    for i in next, t do
        if not id(i) or i > limit then return false end
        n = n + 1
    end
    for i = 1, n do if t[i] == nil then return false end end
    return true
end

local function optionalFlag(value)
    return value == nil or type(value) == "boolean"
end

local function add(t, v) t[#t + 1] = v end

local function current(kind, key)
    local value = ns.Character.Read(kind, key)
    if ns.Character.Current(value) then return value end
    return {}
end

-- A party key cannot substitute for a personal item. Quest progress alone
-- never establishes possession. The caller has selected applicable rules.
local function progress(gate)
    local unknown
    for _, q in ipairs(gate.goal) do
        local flags = current("flags", q)
        local done = flags.completed
        if gate.onAccept and done ~= true then
            if flags.active == true then done = true
            elseif flags.active ~= false then done = nil end
        end
        if gate.any and done then return "met" end
        if not gate.any and done == false then return "missing" end
        if done == nil then unknown = true end
    end
    if unknown then return "unknown" end
    return gate.any and "missing" or "met"
end

local function access(plan, scope, run)
    local seen = {}
    for _, g in ipairs(scope.gates) do
        if type(g) ~= "table" or type(g.id) ~= "string" or g.id == "" or seen[g.id]
            or (g.need ~= "one" and g.need ~= "each") or (g.item ~= nil and not id(g.item))
            or not optionalFlag(g.onAccept) or not optionalFlag(g.optional)
            or (g.door ~= nil and (type(g.door) ~= "string" or not run.door))
            or (not g.item and not g.goal) then return false end
        seen[g.id] = true
        local door = g.door ~= nil and g.door == run.door
        local row = { id = g.id, item = g.item, goal = g.goal, reportedOpen = g.open, optional = g.optional == true and not door }
        if g.goal then
            if not list(g.goal, 16) or (#g.goal == 0 and not g.item) or type(g.any) ~= "boolean" then return false end
            for _, q in ipairs(g.goal) do if not id(q) then return false end end
            if #g.goal > 0 then row.progress = progress(g) end
        end
        row.state = row.progress
        if g.item then
            local count = current("item", g.item).count
            local shared = g.need == "one" and not door
            local other = run.partyKeys and run.partyKeys[g.item]
            if count and count > 0 or shared and other == true then row.state = "met"
            elseif count == 0 and (not shared or other == false) then row.state = "missing"
            else row.state = "unknown" end
        end
        add(plan.gates, row)
        if row.state ~= "met" then
            if row.optional then add(plan.warnings, row)
            else add(plan.blockers, row) end
        end
    end
    return true
end

local function lockout(run)
    local s, now = run.save, run.at
    if type(s) ~= "table" or s.map ~= run.map or s.difficulty ~= run.difficulty then return "unknown" end
    if s.serial ~= run.serial or not id(s.observed) or not id(s.expires) or now < s.observed or now >= s.expires
        or now - s.observed > 30 or (s.resetAt ~= nil and (not id(s.resetAt) or now >= s.resetAt)) then
        return "stale"
    end
    if type(s.locked) ~= "boolean" then return "unknown" end
    return s.locked and "saved" or "unsaved", s
end

local kinds = { outside = true, exterior = true, inside = true, starter = true, delivery = true, turnin = true, followup = true, unknown = true }
local function order(scope)
    if not list(scope.wings, 16) or not list(scope.gates, 16) or not list(scope.work, 64) then return end
    local wings, seen, work = {}, {}, {}
    for i, wing in ipairs(scope.wings) do
        if type(wing) ~= "string" or wing == "" or wings[wing] then return end
        wings[wing] = i
    end
    for _, w in ipairs(scope.work) do
        if type(w) ~= "table" or not kinds[w.kind] or not id(w.quest) or not id(w.slot) or w.slot > 64
            or w.wing ~= nil and not wings[w.wing] or w.after == w.quest or not optionalFlag(w.optional)
            or (w.finishMap ~= nil) ~= (w.finishNPC ~= nil)
            or w.kind == "starter" and not w.item or w.exitNPC and not w.after then return end
        for _, name in ipairs({ "encounter", "actor", "item", "after", "exitNPC", "order", "pickupMap", "pickupNPC", "finishMap", "finishNPC" }) do
            if w[name] ~= nil and not id(w[name]) then return end
        end
        local key = w.quest .. "/" .. w.slot
        if seen[key] then return end
        seen[key] = true
        add(work, w)
    end
    table.sort(work, function(a, b)
        if a.wing ~= b.wing then return (wings[a.wing] or 0) < (wings[b.wing] or 0) end
        if a.order ~= b.order then return (a.order or 0) < (b.order or 0) end
        if a.quest ~= b.quest then return a.quest < b.quest end
        return a.slot < b.slot
    end)
    return work
end

-- Collecting an item that starts a quest and handing in a delivery do not
-- need a synthetic objective in the active log.
local function classify(w, inspect)
    local ok, facts = pcall(inspect, w.quest, w.slot)
    if not ok or type(facts) ~= "table" then facts = nil end
    local delivery = w.kind == "starter" or w.kind == "delivery" or w.kind == "turnin" or w.kind == "followup"
    local row = ns.Readiness.Classify(w, facts, delivery)
    row.work = w
    if row.reason == "loss" then row.risk = facts.site.risk end
    return row
end

local function hold(plan, row, reason, trigger, key)
    row.hold = reason
    if trigger then row.trigger = { kind = trigger, key = key } end
    add(plan.warnings, row)
    add(plan.returns, row)
end

local function assign(plan, row, run, save, prepared, outside)
    local w, q = row.work, row.quest
    if row.state == "excluded" or row.state == "resolved" then return end
    if row.state == "uncertain" or w.kind == "unknown" then
        add(plan.review, row)
        add(plan.warnings, row)
        return
    end
    if run.deferred and run.deferred[q] or w.optional and run.skipOptional then
        return hold(plan, row, "deferred", "choice", q)
    end
    if w.kind == "followup" then
        row.step = row.state == "delivery" and "handIn" or "checkAfter"
        add(plan.after, row)
        return
    end
    if row.state == "later" then return hold(plan, row, row.reason) end
    if row.state == "delivery" and w.kind ~= "turnin" then
        row.step = "handIn"
        if w.kind == "starter" then add(plan.after, row)
        else add(plan.before, row) end
        return
    end
    local pickup = row.state ~= "prepared"
    if pickup and w.kind == "starter" then
        local count = current("item", w.item).count
        if not count then return hold(plan, row, "inventory", "item", w.item) end
        if count > 0 then
            row.step = "itemHeld"
            add(plan.before, row)
            return
        end
    end
    if w.encounter then
        local done
        if save and type(save.encounters) == "table" then done = save.encounters[w.encounter] end
        if done ~= false then
            return hold(plan, row, done == true and "encounterDone" or "encounterUnknown", "encounter", w.encounter)
        end
    end
    if row.state == "delivery" then
        row.step = "handIn"
        add(plan.inside, row)
        return
    end
    -- Only a verified outside witness between two interior tasks can
    -- establish a necessary return. It says nothing about a reset.
    if pickup and row.reason == "chain" then
        local parent = row.trigger.key
        if run.deferred and run.deferred[parent] then return hold(plan, row, "deferredPrerequisite") end
        if w.exitNPC and w.after == parent and prepared[parent] then
            row.required = true
            return hold(plan, row, "reentry")
        end
        if w.kind == "inside" then
            if w.after ~= parent or not prepared[parent] then return hold(plan, row, "prerequisite") end
            row.step = "handoff"
            add(plan.followups, row)
            return
        end
        -- A scoped parent must itself be feasible outside. An unlisted
        -- predecessor still needs the provider's explicit path review.
        if outside[parent] == false then return hold(plan, row, "prerequisite") end
        row.step = "prerequisite"
        add(plan.before, row)
        return
    end
    if pickup and w.kind ~= "inside" and w.kind ~= "starter" then
        row.step = "pickup"
        add(plan.before, row)
    elseif w.kind == "exterior" then
        row.step = "exterior"
        add(plan.before, row)
    else
        row.step = not pickup and "objective" or w.kind == "starter" and "findStarter" or "acceptInside"
        add(plan.inside, row)
    end
end

local function decide(plan, run, save)
    -- Reserve distinct log slots, including conditional inside accepts.
    -- No proposed turn-in frees a slot. Joint feasibility covers intermediate
    -- prerequisites, choices, inventory and any higher peak demand.
    local seen, count = {}, 0
    local function reserve(row)
        if not seen[row.quest] then
            seen[row.quest], count = true, count + 1
            return true
        end
    end
    for _, row in ipairs(plan.before) do
        if (row.step == "pickup" or row.step == "itemHeld") and reserve(row) then add(plan.pickups, row.quest)
        elseif row.step == "prerequisite" then reserve(row) end
    end
    table.sort(plan.pickups)
    for _, row in ipairs(plan.inside) do
        if row.step == "acceptInside" or row.step == "findStarter" then reserve(row) end
    end
    for _, row in ipairs(plan.followups) do reserve(row) end
    plan.slots = count
    local free = run.freeLogSlots
    if count > 0 and (not id(free) or free < count or run.joint ~= true) then
        plan.preparation = "reviewCapacity"
    end
    local function block(reason) add(plan.blockers, { reason = reason }) end
    if run.access ~= true then block("access") end
    if run.safe ~= true then block("safety") end
    if run.group ~= true then block(run.group == false and "groupUnavailable" or "groupUnknown") end
    if not save or save.compatible ~= true then block("lockout") end
    if ns.Settings.Get("group") == "defer" then
        plan.reason = "groupDeferred"
        return "defer"
    end
    if run.mode == "defer" then return "defer" end
    if #plan.blockers > 0 then return "blocked" end
    if run.mode == "opportunity" and plan.preparation then
        local active = {}
        for _, row in ipairs(plan.inside) do
            if row.step == "objective" or row.step == "handIn" then add(active, row)
            else hold(plan, row, "capacity", "log", row.quest) end
        end
        for _, row in ipairs(plan.followups) do hold(plan, row, "capacity", "log", row.quest) end
        plan.inside, plan.followups = active, {}
    end
    if run.mode == "opportunity" and #plan.inside > 0 and (#plan.before > 0 or #plan.warnings > 0) then
        for _, row in ipairs(plan.before) do hold(plan, row, "skippedPreparation") end
        return "opportunity"
    end
    if plan.preparation then return "review" end
    if #plan.before > 0 then return "prepare" end
    if #plan.inside == 0 then return "defer" end
    if #plan.warnings > 0 then return "partial" end
    return "ready"
end

function dungeons.Plan(scope, run, inspect)
    if type(scope) ~= "table" or not id(scope.map) or type(run) ~= "table" or run.map ~= scope.map
        or (run.partyKeys ~= nil and type(run.partyKeys) ~= "table")
        or (run.deferred ~= nil and type(run.deferred) ~= "table")
        or (run.door ~= nil and (type(run.door) ~= "string" or run.door == ""))
        or not optionalFlag(run.skipOptional) or (run.difficulty ~= 0 and not id(run.difficulty)) or
        (run.mode ~= "plan" and run.mode ~= "defer" and run.mode ~= "opportunity") then return nil, "scope" end
    local work = order(scope)
    if not work then return nil, "scope" end
    local serial, at = ns.Character.Stamp()
    if not serial or serial ~= run.serial or at ~= run.at then return nil, "stale" end
    local lock, save = lockout(run)
    local plan = { map = scope.map, difficulty = run.difficulty, lockout = lock, resetAt = save and save.resetAt,
        gates = {}, blockers = {}, rows = {}, pickups = {}, before = {}, inside = {}, after = {}, followups = {},
        returns = {}, review = {}, warnings = {} }
    if scope.covered ~= true then add(plan.warnings, { reason = "coverage" }) end
    if not access(plan, scope, run) then return nil, "scope" end
    local prepared, pending, outside, finishes = {}, {}, {}, {}
    for _, w in ipairs(work) do
        local row = classify(w, inspect)
        add(plan.rows, row)
        if row.reason == "chain" and w.kind ~= "followup" then
            add(pending, row)
        else
            assign(plan, row, run, save, prepared, outside)
        end
        if row.step == "objective" or (row.step == "handIn" and w.kind == "turnin") then
            prepared[w.quest] = true
        end
        -- One exterior hand-in check per carried quest. Finished slots alone
        -- cannot establish turn-in readiness or release a log slot.
        if w.finishNPC and not finishes[w.quest] and (row.step == "objective" or row.reason == "finished") then
            add(plan.after, { quest = w.quest, work = w, step = "checkHandIn",
                trigger = { kind = "ready", key = w.quest } })
            finishes[w.quest] = true
        end
        local feasible = row.step == "pickup" or row.step == "exterior" or row.step == "itemHeld"
            or (row.step == "handIn" and w.kind == "delivery")
        outside[w.quest] = outside[w.quest] ~= false and feasible
    end
    -- Conditional edges can refer to a later row. Only actual work in
    -- this visit can anchor one. A hypothetical handoff cannot anchor more.
    for _, row in ipairs(pending) do assign(plan, row, run, save, prepared, outside) end
    plan.decision = decide(plan, run, save)
    plan.wings = {}
    for _, row in ipairs(plan.inside) do
        local wing = row.work.wing
        if wing and wing ~= plan.wings[#plan.wings] then add(plan.wings, wing) end
    end
    local latest, checkedAt = ns.Character.Stamp()
    if latest ~= serial or checkedAt ~= at then return nil, "changed" end
    return plan
end

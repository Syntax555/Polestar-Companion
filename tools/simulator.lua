-- Offline only. Compare player policies on identical, finite target sets.
-- Load the shipped decision code with a private slash command registry.
local sim = { xp = { 400, 900, 1400 }, policies = { "planner", "nearest", "accepted-only" } }
local folder = (...) or "addon/PolestarCompanion"
local ns, env = { Bind = function() end }, setmetatable({ _G = { SlashCmdList = {} } }, { __index = _G })
for _, name in ipairs({ "Ledger", "Settings", "Policies", "Planner", "Diagnostics" }) do
    setfenv(assert(loadfile(folder .. "/" .. name .. ".lua")), env)("PolestarCompanion", ns)
end
ns.Settings.Load({})
sim.newPlan = ns.Planner.New

function sim.pick(plan, actions)
    local report = assert(plan:Review())
    if not report.selected then return end
    local action = assert(actions[report.selected.quest])
    assert(plan:Acknowledge(report))
    return action
end

local function integer(n, low, high)
    return type(n) == "number" and n >= low and n <= high and n % 1 == 0
end

local function initial(w, seed)
    assert(integer(seed, 1, 2147483646), "invalid seed")
    local size = 0
    for _ in pairs(w.quests) do size = size + 1 end
    assert(integer(size, 1, 8192), "target count")
    assert(integer(w.logCap, 0, 40) and integer(w.slots, 0, 100) and integer(w.copper, 0, 2147483647), "capacity")
    assert(w.groupAt == nil or w.groupAt == false or integer(w.groupAt, 0, 86400), "group time")
    assert(w.places[w.start] and integer(w.map, 1, 2147483647) and (w.side == "A" or w.side == "H"), "start")
    assert(integer(w.skill, 1, 2147483647) and integer(w.faction, 1, 2147483647), "skill or faction")
    assert(w.skills[w.skill] == nil or integer(w.skills[w.skill], 0, 10000), "profession rank")
    for site, point in pairs(w.places) do
        assert(integer(site, 1, 2147483647) and integer(point[1], 0, 100000) and integer(point[2], 0, 100000), "site")
    end
    local s = {
        ids = {}, quests = {}, rules = {}, streams = {}, active = {}, done = {}, pending = {}, trace = {},
        credited = 0, level = 1, xp = 0, copper = w.copper, rank = w.skills[w.skill] or 0, rep = 0,
        log = 0, logPeak = 0, bags = 0, bagPeak = 0, stock = {}, rolls = 0,
        site = w.start, visited = { [w.start] = 1 }, visits = 1, returns = 0, travel = 0, wait = 0, seconds = 0,
    }
    for i = 1, size do
        local q = assert(w.quests[i], "sparse targets")
        local id = q.id
        assert(integer(id, 1, 2147483647) and not s.quests[id], "duplicate or invalid quest")
        assert(integer(q.minimum, 1, 60) and integer(q.xp, 0, 100000) and integer(q.copper, 0, 2147483647)
            and integer(q.fee or 0, 0, 2147483647) and integer(q.rank or 0, 0, 10000)
            and integer(q.rep or 0, 0, 100000), "invalid requirements or rewards")
        assert(q.kind == "none" and q.count == 0 or (q.kind == "kill" or q.kind == "item")
            and integer(q.count, 1, 10000) and integer(q.target, 1, 2147483647), "invalid objective")
        assert(q.chance == nil or integer(q.chance, 0, 100), "invalid chance")
        s.ids[#s.ids + 1], s.quests[id] = id, q
        -- Independent streams align the nth try for this quest across policies.
        s.streams[id] = (seed - 1 + id * 48271) % 2147483646 + 1
        s.rules[id] = { side = w.side, complete = true, minLevel = q.minimum,
            any = q.before and { q.before }, closedBy = q.blocker and { q.blocker },
            skill = q.rank and w.skill, skillRank = q.rank,
            rep = q.rep and { faction = w.faction, standing = 4, points = q.rep } }
    end
    table.sort(s.ids)
    local function read(kind, key)
        if kind == "identity" then return { side = w.side, level = s.level } end
        if kind == "flags" and s.quests[key] then
            return { completed = s.done[key] == true, active = s.active[key] ~= nil,
                repeatable = false, sessionDisabled = false }
        end
        if kind == "skill" and key == w.skill then return { rank = s.rank } end
        if kind == "reputation" and key == w.faction then return { reaction = 4, lower = 0, standing = s.rep } end
    end
    return s, assert(sim.newPlan(#s.ids, function(id) return s.rules[id] end, read))
end

local function progress(s, q)
    if q.kind == "item" then return s.stock[q.target] or 0 end
    return s.active[q.id] or 0
end

local function action(w, s, q)
    local kind, site, duration = "accept", q.giver, 6
    if s.active[q.id] then
        local remaining = q.count - progress(s, q)
        if remaining <= 0 then
            kind, site = "turnin", q.ender
        else
            if q.kind == "item" then
                if q.chance == nil then return nil, "unknownDrop" end
                if q.chance == 0 then return nil, "noDrop" end
                if not s.stock[q.target] and s.bags >= w.slots then return nil, "bagsFull" end
            end
            if q.group then
                if w.groupAt == nil then return nil, "unknownGroup" end
                if w.groupAt == false then return nil, "noGroup" end
                if s.seconds < w.groupAt then return nil, "groupLater" end
            end
            kind, site = "work", q.site
            -- Only expected work enters the quote. The random stream is private to execution.
            duration = remaining * (q.kind == "item" and 800 / q.chance or 11)
        end
    elseif s.log >= w.logCap then return nil, "logFull"
    elseif s.copper < (q.fee or 0) then return nil, "money" end
    local a, b = w.places[s.site], w.places[site]
    if not b then return nil, "unknownPlace" end
    local travel = math.abs(a[1] - b[1]) + math.abs(a[2] - b[2])
    return { kind = kind, id = q.id, site = site, travel = travel, duration = duration }
end

-- Refresh the small whole scope before inspecting guards. A later row may
-- protect a breadcrumb from an earlier row. All policies see the same holds.
local function selectAction(w, s, plan, policy)
    local actions, holds = {}, {}
    for _, id in ipairs(s.ids) do
        local a, why
        if not s.done[id] then a, why = action(w, s, s.quests[id]) end
        actions[id], holds[id] = a, why
        local combat = a and a.kind == "work" and s.quests[id].kind == "kill" and a.duration or 0
        assert(plan:Refresh(id, { current = true, safe = true, feasible = a ~= nil,
            region = w.side == "A" and 0 or 1, zone = w.map, area = a and a.site,
            cost = a and { travel = a.travel, combat = combat, waiting = a.duration - combat, group = 0, revisit = 0 } }))
    end
    local best, later, unknown, outside
    s.pending = {}
    for _, id in ipairs(s.ids) do
        if not s.done[id] then
            local info = assert(plan:Explain(id))
            if info.reason == "candidate" then
                local a = assert(actions[id])
                if policy == "accepted-only" and s.log > 0 and not s.active[id] then
                    s.pending[id], outside = "outsideLog", true
                elseif not best or a.travel < best.travel then
                    best = a -- sorted IDs settle ties
                end
            else
                local reason = info.reason == "feasibility" and holds[id] or info.reason
                if info.prerequisite then reason = "prerequisite/" .. info.prerequisite end
                if info.risk then reason = "protect/" .. info.risk end
                s.pending[id] = reason
                if reason == "groupLater" then later = true end
                if reason:match("^unknown") or info.lifetime == "unknown" then unknown = true end
            end
        end
    end
    if policy == "planner" then
        local choice = sim.pick(plan, actions)
        assert((best ~= nil) == (choice ~= nil), "candidate disagreement")
        best = choice
    end
    if best then return best end
    if later then return { kind = "wait", id = 0, site = s.site, travel = 0 } end
    return nil, unknown and "unknown" or outside and "policyStall" or "deadlock"
end

function sim.gain(s, xp, curve)
    curve = curve or sim.xp
    s.xp = s.xp + xp
    while curve[s.level] and s.xp >= curve[s.level] do
        s.xp, s.level = s.xp - curve[s.level], s.level + 1
    end
end

local function attempt(s, q)
    if q.kind == "kill" then
        s.active[q.id] = s.active[q.id] + 1
        sim.gain(s, 50)
        s.seconds = s.seconds + 11
        return "kill"
    end
    s.seconds = s.seconds + 8
    if q.chance < 100 then
        local draw = s.streams[q.id] * 48271 % 2147483647
        s.streams[q.id], s.rolls = draw, s.rolls + 1
        if draw * 100 >= q.chance * 2147483647 then return "miss" end
    end
    if not s.stock[q.target] then s.bags = s.bags + 1 end
    s.stock[q.target] = (s.stock[q.target] or 0) + 1
    return "collect"
end

local function advance(w, s, a)
    local q, event = s.quests[a.id], a.kind
    if s.site ~= a.site then
        if s.visited[a.site] then s.returns = s.returns + 1 end
        s.visited[a.site] = (s.visited[a.site] or 0) + 1
        s.site, s.visits = a.site, s.visits + 1
        s.travel, s.seconds = s.travel + a.travel, s.seconds + a.travel
    end
    if event == "wait" then
        assert(w.groupAt > s.seconds)
        s.wait, s.seconds = s.wait + w.groupAt - s.seconds, w.groupAt
    elseif event == "accept" then
        s.copper = s.copper - (q.fee or 0)
        s.active[q.id], s.log, s.seconds = 0, s.log + 1, s.seconds + 6
    elseif event == "work" then
        event = attempt(s, q)
    else
        assert(event == "turnin" and s.active[q.id] and not s.done[q.id] and progress(s, q) >= q.count)
        if q.kind == "item" then
            local left = s.stock[q.target] - q.count
            if left == 0 then s.bags, s.stock[q.target] = s.bags - 1, nil
            else s.stock[q.target] = left end
        end
        s.active[q.id], s.log, s.seconds = nil, s.log - 1, s.seconds + 6
        s.done[q.id], s.credited = true, s.credited + 1
        s.copper, s.rep = s.copper + q.copper, s.rep + 10
        if q.practice and s.rank > 0 then s.rank = s.rank + 1 end
        sim.gain(s, q.xp)
    end
    assert(s.copper >= 0 and s.log <= w.logCap and s.bags <= w.slots)
    s.logPeak, s.bagPeak = math.max(s.logPeak, s.log), math.max(s.bagPeak, s.bags)
    s.trace[#s.trace + 1] = { at = s.seconds, action = event, id = a.id, site = s.site,
        progress = q and progress(s, q) or 0, level = s.level, xp = s.xp, copper = s.copper,
        log = s.log, bags = s.bags, rank = s.rank, rep = s.rep }
end

function sim.run(world, policy, seed, limit)
    assert(policy == "planner" or policy == "nearest" or policy == "accepted-only", "policy")
    limit = limit or 4096
    assert(integer(limit, 1, 100000), "event limit")
    local s, plan = initial(world, seed)
    while s.credited < #s.ids do
        if #s.trace == limit then
            s.status = "limit"
            for _, id in ipairs(s.ids) do
                if not s.done[id] then s.pending[id] = "limit" end
            end
            return s
        end
        local a, reason = selectAction(world, s, plan, policy)
        if not a then s.status = reason return s end
        -- Stay at a selected camp until completion or the event bound.
        -- Every failed attempt still costs time and consumes one event.
        repeat
            advance(world, s, a)
            local q = s.quests[a.id]
        until a.kind ~= "work" or progress(s, q) >= q.count or #s.trace == limit
    end
    s.status, s.pending = "complete", {}
    return s
end

return sim

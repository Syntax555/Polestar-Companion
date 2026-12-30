-- Offline regional replay. Input is a finite typed projection, never Lua code.
local sim = assert(loadfile("tools/simulator.lua"))(arg[1])
local profile, class, party = arg[2], assert(tonumber(arg[3])), arg[4] == "group"
local skills, changes = {}, {}
local side, race, horizon
for i = 5, #arg, 2 do skills[tonumber(arg[i])] = assert(tonumber(arg[i+1])) end
local function list(raw)
    local result = {}
    if raw ~= "-" then
        for id in raw:gmatch("[^,]+") do result[#result+1] = assert(tonumber(id)) end
    end
    return result
end

local ids, quests, levels, ready, here = {}, {}, {}, {}
for row in io.lines() do
    local f = {}
    for value in row:gmatch("[^\t]+") do f[#f+1] = value end
    local tag, id = f[1], tonumber(f[2])
    if tag == "xp" then
        for j = 2, #f do levels[j-1] = assert(tonumber(f[j])) end
    elseif tag == "identity" then
        assert(not side and (f[2] == "A" or f[2] == "H"))
        side, race, horizon = f[2], assert(tonumber(f[3])), assert(tonumber(f[4]))
    elseif tag == "change" then
        assert(not changes[id])
        changes[id] = { old = tonumber(f[3]), new = tonumber(f[4]), rank = tonumber(f[5]) }
    elseif tag == "origin" then
        here = { map = id, x = tonumber(f[3]), y = tonumber(f[4]), area = 0 }
    elseif tag == "party" then
        ready[id] = assert(tonumber(f[3]))
    elseif tag == "quest" then
        assert(#f == 18 and not quests[id])
        local r = { complete = true, minLevel = tonumber(f[6]), races = tonumber(f[9]),
            classes = tonumber(f[10]), any = list(f[13]), all = list(f[14]), closedBy = list(f[15]) }
        if f[18] == "A" or f[18] == "H" then r.side = f[18] end
        if f[11] ~= "0" then r.skill, r.skillRank = tonumber(f[11]), tonumber(f[12]) end
        local q = { id = id, rule = r, level = tonumber(f[7]), xp = f[8] == "-" and 0 or assert(tonumber(f[8])), goals = {}, slot = 1 }
        if f[16] ~= "-" then q.hold = f[16] end
        if not party and f[17] == "group-elite" then q.hold = q.hold or "noGroup" end
        quests[id], ids[#ids+1] = q, id
    elseif tag == "guard" then
        local mask = tonumber(f[4])
        if mask == 0 or math.floor(mask / class) % 2 == 1 then
            local q = quests[id]
            q.hold = q.hold or "externalGuard/" .. f[3]
        end
    else
        local q = assert(quests[id])
        local a = { map = tonumber(f[3]), x = tonumber(f[4]), y = tonumber(f[5]), area = tonumber(f[6]),
            kind = f[7], target = tonumber(f[8]), amount = tonumber(f[9]), id = id, tag = tag }
        if tag == "goal" then
            assert(a.amount > 0)
            a.sources, a.index = list(f[10]), #q.goals + 1
            q.goals[a.index] = a
        else
            assert((tag == "start" or tag == "end") and not q[tag])
            q[tag] = a
        end
    end
end
table.sort(ids)
assert(here and #ids > 0 and side and race > 0 and horizon > 0 and #levels > horizon)

local s = { level = 1, xp = 0, log = 0 }
local function observe(kind, id)
    if kind == "identity" then return { side = side, raceBit = race, classBit = class, level = s.level } end
    if kind == "skill" then return { rank = s.level >= 5 and (skills[id] or 0) or 0 } end
    if kind == "flags" and quests[id] then
        local q = quests[id]
        return { active = q.active == true, completed = q.done == true, repeatable = false, sessionDisabled = false }
    end
end
local plan = assert(sim.newPlan(#ids, function(id) return quests[id].rule end, observe))
local pool = {}
for _, id in ipairs(ids) do
    local q = quests[id]
    local row = assert(plan:Refresh(id))
    if row.current == "ineligible" then q.hold = row.reason end
    if not q.hold and not party then
        if ready[q.start.area] or ready[q["end"].area] then q.hold = "noGroup" end
        for _, work in ipairs(q.goals) do
            if ready[work.area] then q.hold = "noGroup" end
        end
    end
    if not q.hold then
        assert(q.start and q["end"])
        pool[#pool+1] = id
    end
end

-- Travel is a lower-bound surface estimate between projected world points.
-- One portal represents an interior. Do not mix indoor and outdoor coordinates.
local function distance(a)
    local x, y = a.x - here.x, a.y - here.y
    return math.ceil(math.sqrt(x*x + y*y) / 7)
end

local function emit(action, a, amount, via, shared)
    local seconds = distance(a)
    here = a
    print(profile, action, a.id or 0, s.level, a.map, a.area, seconds, a.index or 0, a.kind or "-",
        a.target or 0, amount or 0, via or 0, shared or 0, s.log)
end

local function nextAction(q)
    if q.done then return end
    if not q.active and s.log == 40 then return nil, "logFull" end
    if q.level > s.level + 5 then return nil, "difficulty" end
    local a = not q.active and q.start or q.goals[q.slot] or q["end"]
    if ready[a.area] and s.level < ready[a.area] then return nil, "groupLater" end
    return a
end

-- Batch by entrance, not by quest ID. Only a source witnessed in this
-- area may stand in for several objective slots during one visit.
local function credit(q, a, via, shared)
    assert(q.active and q.goals[q.slot] == a)
    q.slot = q.slot + 1
    if a.kind == "kill" then sim.gain(s, a.amount * (45 + 5 * s.level), levels) end
    emit("work", a, a.amount, via, shared)
end

local function pickup(q, a, shared)
    assert(not q.done and not q.active and q.start == a and s.log < 40)
    q.active, s.log = true, s.log + 1
    emit("accept", a, a.amount, a.kind == "npc" and a.target or 0, shared)
end

local function visit(chosen, available)
    local area, batch, kills, demand = chosen.area, {}, {}, {}
    for _, id in ipairs(pool) do
        local q, a = quests[id], available[id]
        if a and a.tag == "goal" and a.area == area and (area > 0 or chosen == a) then
            for j = q.slot, #q.goals do
                local work = q.goals[j]
                if work.area ~= area or (area == 0 and j ~= q.slot) then break end
                batch[#batch+1] = work
                if work.kind == "kill" then kills[work.target] = work.id end
                -- Prefer a common bulk source over an actor tied to a singleton.
                for _, src in ipairs(work.sources) do
                    demand[src] = (demand[src] or 0) + (work.amount > 1 and 1 or -1)
                end
            end
        end
    end
    local encounters = {}
    for _, work in ipairs(batch) do
        local via = work.kind == "kill" and work.target or nil
        local best = -math.huge
        for _, src in ipairs(work.sources) do
            local score = demand[src] + (kills[src] and #batch or 0)
            if score > best then best, via = score, src end
        end
        local other = via and encounters[via]
        credit(quests[work.id], work, via, other ~= work.id and other or nil)
        if via then encounters[via] = encounters[via] or work.id end
    end
    -- An outdoor step cannot establish that two actors are at the same site.
    if area == 0 then return end
    -- A starter is a distinct pickup, even when the same boss supplies loot.
    for _, id in ipairs(pool) do
        local a = available[id]
        if a and a.tag == "start" and a.area == area and s.log < 40 then
            local other = a.kind == "npc" and encounters[a.target]
            if a == chosen or (other and a.amount > 0) then pickup(quests[id], a, other) end
        end
    end
end

local function choose()
    local actions, available, preparing = {}, {}, {}
    for _, id in ipairs(pool) do
        local q = quests[id]
        if not q.retired then
            local a, hold = nextAction(q)
            q.wait = hold
            local fact = a and { current = true, safe = true, feasible = true, region = 0, zone = a.map,
                area = a.area > 0 and a.area or a.map,
                cost = { travel = distance(a), combat = 0, waiting = 0, group = 0, revisit = 0 } }
            assert(plan:Refresh(id, fact))
            actions[id], q.retired = a, q.done
        end
    end
    -- Only inspect loss guards after every row is current. Prefer preparing
    -- outstanding eligible pickups before starting an interior visit.
    for _, id in ipairs(pool) do
        local a, q = actions[id], quests[id]
        if a and plan:Explain(id).reason == "candidate" then
            available[id] = a
            if a.tag == "start" and a.area == 0 then
                for _, o in ipairs(q.goals) do preparing[o.area] = true end
            end
        end
    end
    -- A ready prerequisite elsewhere can bring one more task to this
    -- entrance. Do not deadlock if two entrances would wait on each other.
    local pending, protected = {}, {}
    for _, id in ipairs(pool) do
        if actions[id] and not available[id] then
            local why = plan:Explain(id)
            local step = available[why.prerequisite]
            if step then
                -- A mandatory precursor at risk of closure must not sit
                -- behind every local errand just because its pickup is away.
                if why.risk == why.prerequisite and step.area == 0 then protected[id] = true end
                for _, work in ipairs(quests[id].goals) do
                    if step.area ~= work.area then pending[work.area] = true end
                end
            end
        end
    end
    if next(protected) then
        for id, a in pairs(available) do
            local keep = false
            for _, child in ipairs(quests[id].rule.closedBy) do
                if protected[child] and a.area == 0 then keep = true end
            end
            if not keep then
                assert(plan:Refresh(id))
                available[id] = nil
            end
        end
    end
    local outdoor, nearby = {}, false
    for _, a in pairs(available) do
        if a.area == 0 then outdoor[a.map] = true end
    end
    local other = false
    for _, a in pairs(available) do
        if a.area == 0 or not pending[a.area] then other = true end
    end
    local function defer(a)
        return a.area > 0 and (preparing[a.area] or outdoor[a.map] or (other and pending[a.area]))
    end
    for _, a in pairs(available) do
        if a.map == here.map and not defer(a) then nearby = true end
    end
    for _, id in ipairs(pool) do
        local a = available[id]
        if a and ((nearby and a.map ~= here.map) or defer(a)) then
            assert(plan:Refresh(id))
            available[id] = nil
        end
    end
    return sim.pick(plan, available), available
end

local stopped = false
for _ = 1, 10000 do
    local a, available = choose()
    if not a then
        if s.level >= horizon then stopped = true break end
        -- Explicit external XP only when no regional step remains at this level.
        local short = levels[s.level] - s.xp
        sim.gain(s, short, levels)
        emit("train", { x = here.x, y = here.y, map = here.map, area = 0 }, short)
    elseif a.tag == "end" then
        local q = quests[a.id]
        assert(q.active and q.slot > #q.goals)
        q.done, q.active, s.log = true, false, s.log - 1
        sim.gain(s, q.xp, levels)
        emit("turnin", a, q.xp)
        local change = changes[q.id]
        if change then
            assert(q.rule.skill == change.old and skills[change.old] and not skills[change.new] and change.rank > 0)
            skills[change.old], skills[change.new] = nil, change.rank
        end
    elseif a.tag == "start" and a.area == 0 then
        pickup(quests[a.id], a)
    else
        visit(a, available)
    end
end
assert(stopped, "regional step budget exhausted")
for _, id in ipairs(ids) do
    local q, e = quests[id], plan:Explain(id)
    local why = q.hold or (e.risk and "protect/" .. e.risk) or (e.prerequisite and "prerequisite/" .. e.prerequisite)
        or (e.reason == "evidence" and q.wait) or e.reason
    print(profile, "result", id, q.done and "credited" or why)
end

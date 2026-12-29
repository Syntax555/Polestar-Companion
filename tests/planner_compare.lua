-- Offline only. Compare full routes under the same observations and costs.
-- The verified endpoints describe pickups and hand-ins. All times, access,
-- intermediate work and simulated completion events are assumptions.
local regions = { [1432] = 0, [1453] = 0, [1455] = 0, [1447] = 1 }
local fields = { "travel", "combat", "waiting", "group", "revisit" }

local function distance(a, b)
    if a == b then return 5 end
    return regions[a] == regions[b] and 60 or 240
end

-- Price both the approach and the quest. A forecast gets its own copy
-- of the visited zones, so it cannot change the cost of the next choice.
local function project(path, q, row)
    local nextPath = { zone = path.zone, seen = {} }
    for zone in pairs(path.seen) do nextPath.seen[zone] = true end
    local cost = { travel = 0, combat = q == 2040 and 120 or 0, waiting = 0,
        group = q == 2040 and 60 or 0, revisit = 0 }
    for _, dest in ipairs({ row[6], row[7] }) do
        local origin = nextPath.zone
        cost.travel = cost.travel + distance(origin, dest)
        if regions[origin] ~= regions[dest] then cost.waiting = cost.waiting + 45 end
        if origin ~= dest and nextPath.seen[dest] then cost.revisit = cost.revisit + 30 end
        nextPath.zone, nextPath.seen[dest] = dest, true
    end
    return cost, nextPath
end

local function simulate(ns, fixtures, ids, start, hierarchical)
    local path, done, trace = { zone = start, seen = { [start] = true } }, {}, {}
    local character = { level = 45, side = "A", raceBit = 1 }
    local function rules(q)
        local r = fixtures[q]
        return { complete = true, side = "A", races = 4294967373, minLevel = r[1],
            any = r[2] ~= 0 and { r[2] } or nil, closedBy = r[3] ~= 0 and { r[3] } or nil }
    end
    local function observe(kind, q)
        if kind == "identity" then return character end
        assert(kind == "flags" and fixtures[q])
        return { active = false, completed = done[q] == true, repeatable = false, sessionDisabled = false }
    end
    local planner = hierarchical and assert(ns.Planner.New(#ids, rules, observe))

    -- Independent safety oracle and baseline. Never take a closer before
    -- its unfinished victim. Prefer the shortest approach, then numeric ID.
    local function eligible(q)
        local r = fixtures[q]
        if done[q] or character.level < r[1] or (r[2] ~= 0 and not done[r[2]]) or done[r[3]] then return false end
        for victim, other in pairs(fixtures) do
            if other[3] == q and not done[victim] then return false end
        end
        return true
    end

    local total = 0
    for step = 1, #ids + 1 do
        local choice, best, available = nil, nil, 0
        for _, q in ipairs(ids) do
            local r = fixtures[q]
            if eligible(q) then
                available = available + 1
                local approach = distance(path.zone, r[6])
                if not best or approach < best or (approach == best and q < choice) then
                    best, choice = approach, q
                end
            end
            if planner then
                local fact = { region = regions[r[6]], zone = r[6], area = r[4], current = true,
                    feasible = true, safe = true, cost = project(path, q, r) }
                if r[2] ~= 0 then
                    local _, after = project(path, r[2], fixtures[r[2]])
                    fact.afterQuest, fact.after = r[2], project(after, q, r)
                end
                assert(planner:Refresh(q, fact))
            end
        end
        local function nextCost(first, second)
            assert(eligible(first) and eligible(second) and first ~= second)
            local _, after = project(path, first, fixtures[first])
            return { current = true, safe = true, feasible = true, cost = project(after, second, fixtures[second]) }
        end
        local review = planner and assert(planner:Review(nextCost))
        if review then
            assert(review.total == #ids and review.available == available and review.held == #ids - available)
            for _, c in ipairs(review.candidates) do assert(eligible(c.quest)) end
            choice = review.selected and review.selected.quest
        end
        if step > #ids then
            assert(not choice and available == 0)
            break
        end
        assert(choice and eligible(choice), "blocked, duplicate or unsafe choice")
        local cost, nextPath = project(path, choice, fixtures[choice])
        for _, field in ipairs(fields) do
            if review then assert(review.selected.cost[field] == cost[field]) end
            total = total + cost[field]
        end
        if planner then assert(planner:Acknowledge(review)) end
        -- Only this simulator advances character state.
        trace[step], done[choice], path = choice, true, nextPath
    end
    for q in pairs(fixtures) do
        assert(done[q] and (not planner or planner:Explain(q).current == "completed"))
    end
    return total, table.concat(trace, ",")
end

return function(ns, fixtures, suffix)
    local ids, reverse = {}, {}
    for q in pairs(fixtures) do ids[#ids + 1] = q end
    assert(#ids == 8)
    table.sort(ids)
    for i = #ids, 1, -1 do reverse[#reverse + 1] = ids[i] end
    local wins, ties, losses = 0, 0, 0
    for _, start in ipairs({ 1432, 1453, 1455, 1447 }) do
        local function compare(hierarchical)
            local seconds, trace = simulate(ns, fixtures, ids, start, hierarchical)
            local other, reversed = simulate(ns, fixtures, reverse, start, hierarchical)
            assert(seconds == other and trace == reversed, "input order changed the route")
            return seconds
        end
        local planned, nearest = compare(true), compare(false)
        if planned < nearest then wins = wins + 1
        elseif planned == nearest then ties = ties + 1
        else losses = losses + 1 end
        if suffix == "" then
            print(("Start %d | 8/8 each | planner %ds | nearest safe %ds"):format(start, planned, nearest))
        end
    end
    assert(losses == 0 and wins >= 1, "regression on the four fixed return scenarios")
    if suffix == "" then
        print(("Planner vs nearest safe | %d wins, %d ties, %d losses"):format(wins, ties, losses))
    end
end

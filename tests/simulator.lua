-- Replay the packaged Ledger and Planner with the same per-quest rolls.
local sim = assert(loadfile("tools/simulator.lua"))(arg[1])
local function worlds() return dofile("tools/sim_worlds.lua") end
local function get(w, id)
    for _, q in ipairs(w.quests) do if q.id == id then return q end end
    error("missing test target")
end

-- Reconstruct movement, time and credit independently from the event trace.
local function audit(w, r)
    local site, seen, visits, returns = w.start, { [w.start] = true }, 1, 0
    local travel, now, wait, rolls = 0, 0, 0, 0
    local done, held, outcomes = {}, {}, {}
    local log, bags, copper, rank, rep = 0, 0, w.copper, 1, 0
    for _, row in ipairs(r.trace) do
        if row.site ~= site then
            local a, b = w.places[site], w.places[row.site]
            local leg = math.abs(a[1] - b[1]) + math.abs(a[2] - b[2])
            travel, now, visits = travel + leg, now + leg, visits + 1
            if seen[row.site] then returns = returns + 1 end
            site, seen[row.site] = row.site, true
        end
        local id, event = row.id, row.action
        if event == "wait" then
            assert(now < w.groupAt)
            wait, now = wait + w.groupAt - now, w.groupAt
        else
            local q = get(w, id)
            assert(not done[id])
            if event == "accept" then
                assert(not held[id] and site == q.giver and row.level >= q.minimum)
                assert(not q.before or done[q.before])
                for _, other in ipairs(w.quests) do assert(other.blocker ~= id or done[other.id]) end
                assert(rank >= (q.rank or 0) and rep >= (q.rep or 0))
                held[id], log, now, copper = 0, log + 1, now + 6, copper - (q.fee or 0)
            elseif event == "turnin" then
                assert(site == q.ender and held[id] == q.count)
                done[id], held[id], log, now, copper = true, nil, log - 1, now + 6, copper + q.copper
                if q.kind == "item" then bags = bags - 1 end
                if q.practice then rank = rank + 1 end
                rep = rep + 10
            else
                assert(site == q.site and held[id] and held[id] < q.count)
                assert(not q.group or now >= w.groupAt)
                if q.kind == "item" then
                    assert(event == "collect" or event == "miss")
                    if q.chance < 100 then rolls = rolls + 1 end
                    if event == "collect" and held[id] == 0 then bags = bags + 1 end
                    outcomes[id] = (outcomes[id] or "") .. event:sub(1, 1)
                    now = now + 8
                else
                    assert(event == "kill")
                    now = now + 11
                end
                if event ~= "miss" then held[id] = held[id] + 1 end
                assert(held[id] == row.progress)
            end
        end
        assert(log == row.log and log <= w.logCap and bags == row.bags and bags <= w.slots)
        assert(now == row.at and copper >= 0 and copper == row.copper and rep == row.rep and rank == row.rank)
    end
    assert(r.status == "complete" and r.credited == #w.quests and #r.ids == #w.quests)
    assert(not next(held) and not next(r.stock) and not next(r.pending))
    assert(r.visits == visits and r.returns == returns and r.travel == travel)
    assert(r.seconds == now and r.wait == wait and r.rolls == rolls)
    for _, q in ipairs(w.quests) do assert(r.done[q.id] and done[q.id]) end
    return outcomes
end

for index, w in ipairs(worlds()) do
    local reverse = worlds()[index]
    for i, q in ipairs(w.quests) do reverse.quests[#w.quests + 1 - i] = q end
    for _, seed in ipairs({ 1, 29, 742, 2026, 2147483646 }) do
        local first
        for _, policy in ipairs(sim.policies) do
            local r, other = sim.run(w, policy, seed), sim.run(reverse, policy, seed)
            local outcomes = audit(w, r)
            first = first or outcomes
            for id, draws in pairs(outcomes) do assert(draws == first[id]) end
            assert(#r.trace == #other.trace and r.level == 3 and r.xp == (index == 1 and 775 or 640))
            for i, row in ipairs(r.trace) do
                for field, value in pairs(row) do assert(other.trace[i][field] == value) end
            end
            assert(r.logPeak == (policy == "accepted-only" and 1 or 2) and r.bagPeak == 1)
        end
    end
end

local function blocked(change, reason, status)
    local w = worlds()[1]
    change(w, get(w, 18))
    local r = sim.run(w, "planner", 29)
    assert(r.status == (status or "deadlock") and r.credited == 5 and not r.done[18] and r.pending[18] == reason)
    return r
end
blocked(function(w) w.skills = {} end, "profession/164")
blocked(function(_, q) q.rank = 3 end, "rank/164")
blocked(function(_, q) q.rep = 60 end, "reputation/72")
blocked(function(_, q) q.minimum = 4 end, "level/4")
assert(blocked(function(_, q) q.fee = 66 end, "money").copper == 65)
blocked(function(w) w.groupAt = nil end, "unknownGroup", "unknown")
blocked(function(w) w.places[3] = nil end, "unknownPlace", "unknown")
blocked(function(_, q) q.chance = nil end, "unknownDrop", "unknown")
blocked(function(_, q) q.chance = 0 end, "noDrop")
local solo = blocked(function(w) w.groupAt = false end, "noGroup")
assert(solo.wait == 0 and solo.active[18] == 0)
local w = worlds()[1]
w.groupAt = false
local stall = sim.run(w, "accepted-only", 29)
assert(stall.status == "policyStall" and stall.pending[5261] == "outsideLog" and stall.credited == 3)
w = worlds()[1]
w.logCap = 0
local full = sim.run(w, "nearest", 29)
assert(full.status == "deadlock" and #full.trace == 0 and full.pending[783] == "logFull")
w.logCap, w.slots = 2, 0
local bags = sim.run(w, "planner", 29)
assert(bags.credited == 4 and bags.pending[33] == "bagsFull" and bags.rolls == 0)
w = worlds()[1]
get(w, 783).before = 7
for _, policy in ipairs(sim.policies) do
    local cycle = sim.run(w, policy, 29)
    assert(cycle.status == "deadlock" and cycle.credited == 0 and cycle.pending[7] == "prerequisite/783")
    assert(cycle.pending[783] == "prerequisite/7" and cycle.pending[33] == "protect/5261")
end
w = worlds()[1]
get(w, 18).chance = 1
local dry = sim.run(w, "planner", 29, 100)
assert(dry.status == "limit" and dry.pending[18] == "limit" and #dry.trace == 100 and not dry.done[18])
assert(not pcall(sim.run, w, "planner", 0) and not pcall(sim.run, w, "planner", 2147483647))
assert(not pcall(sim.run, w, "bad", 1))
for _, change in ipairs({
    function(x) x.quests[5] = nil end, function(x) x.quests[2] = x.quests[1] end,
    function(x) x.skill = nil end, function(x) x.faction = nil end,
    function(x) x.skills[164] = -1 end, function(x) get(x, 18).chance = 101 end,
}) do
    w = worlds()[1]
    change(w)
    assert(not pcall(sim.run, w, "planner", 29))
end
print("PASS: two starts, equal targets and rolls, 30 paired order checks, resource gates, deadlocks and event bound")

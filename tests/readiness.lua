-- Phase 09 mine memberships. Timings, eligibility, level, access and inventory
-- are simulated. No live route or quest action runs during these checks.
local fixture = dofile("tests/fixtures/character.lua")
local function work(q, slot) return { quest = q, slot = slot or 1 } end
local fargodeep = { work(91775, 2), work(60), work(62), work(91775), work(47), work(87) }
local jasperlode = { work(91732), work(91723), work(76) }
local level = { [47] = 4, [60] = 3, [62] = 4, [87] = 5, [91775] = 1, [76] = 4, [91723] = 6, [91732] = 6 }
local pre = { [87] = 84, [91775] = 91772, [76] = 62 }
local examples = {}
local function ids(rows)
    local out = {}
    for _, row in ipairs(rows) do out[#out + 1] = row.quest .. "." .. row.slot end
    return table.concat(out, ",")
end

local function setup(suffix)
    local _, f, e, ledger, ns = fixture(suffix)
    f:login()
    f.level, f.log, f.finished, f.flags = 6, {}, {}, { [84] = true, [91772] = true }
    e.C_QuestLog.IsOnQuest = function(q) return f.log[q] == true end
    e.C_QuestLog.IsQuestDisabledForSession = function() return false end
    e.C_QuestLog.ReadyForTurnIn = function() return false end
    e.C_QuestLog.IsComplete = function() return false end
    e.C_QuestLog.GetQuestObjectives = function(q)
        local result = {}
        for i = 1, q == 91775 and 2 or 1 do
            local kind = (q == 62 or q == 76) and "event" or q == 91723 and "monster" or "item"
            local done = f.finished[q] == i
            result[i] = { type = kind, finished = done, numFulfilled = done and 1 or 0, numRequired = 1 }
        end
        return result
    end
    -- Supply complete test rules only for the eight reviewed quests.
    ledger.Rules = function(q)
        if level[q] then return { complete = true, minLevel = level[q], any = pre[q] and { pre[q] } } end
    end
    local function inspect(_, q, slot)
        local site = { current = true, matches = true, lossClear = true, access = true, canPrepare = true,
            nearby = q ~= 87 and q ~= 76 }
        if q == 91775 and slot == 1 then site.matches = nil end -- floor unverified
        if f.change then f.change(site, q, slot) end
        return ns.Readiness.Observe(q, site)
    end
    return ns.Readiness, f, inspect
end

local function cost(seconds, back, slots)
    return { current = true, feasible = true, preparationSeconds = seconds, returnSeconds = back, freeLogSlots = slots }
end

local function consolidate(suffix)
    local r, f, inspect = setup(suffix)
    local visit = r.New("mine/57", 100, 120)
    f.log[47], f.log[62] = true, true
    local function quote(area, quests)
        assert(area == "mine/57")
        local key = table.concat(quests, ",")
        if key == "60,87,91775" then return cost(70, 180, 3) end
        if key == "60,91775" then return cost(20, 50, 3) end
        assert(key == "87")
        return cost(60, 75, 3)
    end
    local report = assert(visit:Review(100, fargodeep, inspect, quote))
    assert(ids(report.visit) == "47.1,62.1")
    assert(ids(report.prepare) == "60.1,87.1,91775.2" and report.best.saving == 110)
    assert(report.prepare[1].state == "nearby" and report.prepare[2].state == "external")
    assert(ids(report.review) == "91775.1" and report.review[1].reason == "target")
    assert(#report.returns == 0 and not f.log[60] and not f.log[87]) -- no projected credit
    local reversed = {}
    for i = #fargodeep, 1, -1 do reversed[#reversed + 1] = fargodeep[i] end
    local again = visit:Review(101, reversed, inspect, quote)
    assert(again.deadline == 220 and ids(again.prepare) == ids(report.prepare))
    assert(ids(again.rows) == ids(report.rows) and fargodeep[1].quest == 91775)
    for _, q in ipairs({ 60, 87, 91775 }) do
        f.log[q] = true
        f:fire("QUEST_ACCEPTED", q)
    end
    assert(visit:Commit(170) and not visit:Commit(171))
    local inside = visit:Review(172, fargodeep, inspect, quote)
    assert(inside.committedAt == 170 and ids(inside.visit) == "47.1,60.1,62.1,87.1,91775.2")
    assert(#inside.prepare == 0 and #inside.comparisons == 0 and #inside.review == 1)
    if suffix == "" then
        examples[#examples + 1] = ("Fargodeep | prepared %s | prepare %s | %d s vs %d s | saved %d s"):format(
            ids(report.visit), ids(report.prepare), report.best.preparationSeconds, report.best.returnSeconds, report.best.saving)
        examples[#examples + 1] = ("Fargodeep | after observed acceptance %s | uncertain %s"):format(
            ids(inside.visit), ids(inside.review))
    end
    f.finished[60] = 1
    f:fire("QUEST_WATCH_UPDATE", 60)
    assert(visit:Leave(200) and not visit:Leave(201))
    local after = visit:Review(201, fargodeep, inspect, quote)
    assert(after.leftAt == 200 and #after.visit == 0 and ids(after.returns) == "47.1,62.1,87.1,91775.2")
    assert(after.rows[2].state == "resolved" and after.returns[1].trigger.kind == "revisit")
end

local function unavoidable(suffix)
    local r, f, inspect = setup(suffix)
    f.log[91723], f.log[91732] = true, true
    local visit = r.New("mine/54", 0, 90)
    local function quote() return cost(50, 200, 1) end
    local before = visit:Review(0, jasperlode, inspect, quote)
    assert(ids(before.visit) == "91723.1,91732.1" and ids(before.prepare) == "76.1")
    assert(before.prepare[1].reason == "chain" and before.prepare[1].trigger.key == 62)
    assert(visit:Commit(5))
    local inside = visit:Review(6, jasperlode, inspect, quote)
    local pending = inside.returns[1]
    assert(ids(inside.visit) == ids(before.visit) and pending.decision == "committed")
    assert(pending.quest == 76 and pending.trigger.kind == "completed" and pending.trigger.key == 62)
    assert(not inside.best and #inside.prepare == 0)
    f.finished[91723], f.finished[91732] = 1, 1
    assert(visit:Leave(10))
    f.flags[62] = true
    f:fire("QUEST_TURNED_IN", 62)
    local pickup = visit:Review(60, jasperlode, inspect, quote).returns[1]
    assert(pickup.decision == "left" and pickup.trigger.kind == "accepted" and pickup.trigger.key == 76)
    f.log[76] = true
    f:fire("QUEST_ACCEPTED", 76)
    assert(visit:Review(61, jasperlode, inspect, quote).returns[1].trigger.kind == "revisit")
    local nextVisit = r.New("mine/54", 62, 0)
    assert(ids(nextVisit:Review(62, jasperlode, inspect, quote).visit) == "76.1")
    if suffix == "" then
        examples[#examples + 1] = ("Jasperlode | %s %s | return for %s after %s %d then %s %d"):format(
            pending.decision, ids(inside.visit), ids(inside.returns), pending.trigger.kind,
            pending.trigger.key, pickup.trigger.kind, pickup.trigger.key)
    end
    -- Level four can do the scout now. Future level-six work never stalls it.
    f.log[91723], f.log[91732], f.level = nil, nil, 4
    local scout = nextVisit:Review(63, jasperlode, inspect, quote)
    assert(ids(scout.visit) == "76.1" and ids(scout.returns) == "91723.1,91732.1")
    for _, row in ipairs(scout.returns) do
        assert(row.state == "later" and row.trigger.kind == "level" and row.trigger.key == 6)
    end
    assert(not scout.best and #scout.comparisons == 0)
    if suffix == "" then
        examples[#examples + 1] = ("Jasperlode | level 4 visit %s | recheck %s at level %d"):format(
            ids(scout.visit), ids(scout.returns), scout.returns[1].trigger.key)
    end
end

local function economic(suffix)
    local r, f, inspect = setup(suffix)
    f.log[47] = true
    local workset = { work(47), work(60) }
    local visit = r.New("mine/57", 10, 30)
    local function check(quote, expected)
        local report = visit:Review(10, workset, inspect, function() return quote end)
        assert(ids(report.visit) == "47.1" and ids(report.returns) == "60.1")
        assert(report.returns[1].decision == expected and not report.best)
        if expected == "capacity" then assert(report.returns[1].recheck == "log") end
        if expected == "cost" then assert(report.returns[1].recheck == "quote") end
    end
    check(cost(15, 10, 1), "cheaperReturn")
    check(cost(nil, 10, 1), "cost")
    check(cost(1, math.huge, 1), "cost")
    check(cost(0 / 0, 5, 1), "cost")
    check(cost(10, 100, 0), "capacity")
    check(cost(31, 100, 1), "horizon")
    local incompatible = cost(5, 50, 1)
    incompatible.feasible = false
    check(incompatible, "incompatible")
    local function equal() return cost(10, 10, 1) end
    assert(visit:Review(30, workset, inspect, equal).best.saving == 0)
    assert(visit:Review(31, workset, inspect, equal).returns[1].decision == "horizon")
    local endOfWindow = visit:Review(40, workset, inspect, equal)
    assert(endOfWindow.boundary == "horizon" and #endOfWindow.comparisons == 0)
    assert(not visit:Review(39, workset, inspect, equal))
    assert(visit:Review(1000, workset, inspect, equal).deadline == 40)
    -- Two slots on the same quest share a pickup and one log slot.
    f.change = function(site) site.matches = true end
    local mine = r.New("mine/57", 0, 30)
    local both = mine:Review(0, { work(91775), work(91775, 2) }, inspect, equal)
    assert(#both.prepare == 2 and #both.best.quests == 1 and #both.comparisons == 1)
    local function mixed(_, qs)
        if #qs == 2 then return cost(25, 100, 1) end
        return cost(5, 10, 1)
    end
    local one = mine:Review(1, { work(87), work(60) }, inspect, mixed)
    assert(ids(one.prepare) == "60.1" and ids(one.returns) == "87.1")
    assert(one.comparisons[1].reason == "capacity")
end

local function safeguards(suffix)
    local r, f, inspect = setup(suffix)
    assert(not r.New("mine/54", 0, math.huge) and not r.New("", 0, 10))
    local visit = r.New("mine/54", 0, 120)
    assert(not visit:Review(1, { work(76), work(76) }, inspect))
    assert(not visit:Review(1, { [2] = work(76) }, inspect))
    assert(not visit:Review(1, { [65] = work(76) }, inspect))
    assert(not r.Classify(work(76, 65), nil))
    local conflict = work(76)
    conflict.conflict = true
    assert(r.Classify(conflict, nil).reason == "conflict")
    assert(r.Classify(work(76), nil).state == "uncertain")
    local empty = visit:Review(0, {}, inspect)
    assert(#empty.rows == 0 and not empty.best)
    local unknown = visit:Review(1, jasperlode, function() error("restricted") end)
    assert(#unknown.review == 3 and not unknown.best)
    local missing = visit:Review(1, jasperlode, inspect, function() error("unavailable price") end)
    assert(not missing.best and #missing.returns == 3 and missing.returns[1].decision == "cost")
    local facts = inspect(nil, 91723, 1)
    f.log[91723] = true
    f:fire("QUEST_ACCEPTED", 91723)
    assert(r.Classify(work(91723), facts).reason == "stale")
    local report, why = visit:Review(2, jasperlode, inspect, function()
        f.log[91723] = false
        f:fire("QUEST_REMOVED", 91723)
        return cost(10, 100, 4)
    end)
    assert(not report and why == "changed")
    local aged = inspect(nil, 76, 1)
    f.now = f.now + 1
    assert(r.Classify(work(76), aged).reason == "stale")
    f.change = function(site, q)
        if q == 91723 then site.current = false
        elseif q == 91732 then site.lossClear = false
        else site.canPrepare = false end
    end
    local held = visit:Review(3, jasperlode, inspect)
    assert(ids(held.review) == "91723.1,91732.1" and held.review[2].reason == "loss")
    assert(held.rows[1].state == "later" and held.returns[1].trigger.key == 62)
    f.change = nil
    local lost, reason = visit:Review(4, jasperlode, inspect, function()
        visit:Commit(4)
        return cost(1, 120, 4)
    end)
    assert(not lost and reason == "changed")

    local _, char, _, ledger, ns = fixture(suffix)
    char:login()
    local site = { current = true, matches = true, lossClear = true, access = true,
        canPrepare = true, nearby = false, prerequisite = 62 }
    -- Synthetic alternative and incomplete rules cannot establish a chain.
    for _, rule in ipairs({ { any = { 62 } }, { any = { 62, 84 }, complete = true },
                            { all = { 62 }, complete = true, disputed = true },
                            { any = { 62 }, all = { 84 }, complete = true } }) do
        ledger.Rules = function() return rule end
        local observation = ns.Readiness.Observe(76, site)
        assert(not observation.ledger.prerequisite)
        assert(ns.Readiness.Classify(work(76), observation).state == "later")
    end
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    consolidate(suffix)
    unavoidable(suffix)
    economic(suffix)
    safeguards(suffix)
end
for _, example in ipairs(examples) do print(example) end
print("PASS: both manifests, Fargodeep consolidation, Jasperlode return, cost comparisons, triggers and commitments")

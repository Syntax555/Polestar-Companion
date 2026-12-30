-- Pinned quest/target pairs, synthetic gates, outcomes, prices and character.
local fixture = dofile("tests/fixtures/character.lua")
local function constant(v) return function() return v end end
local accept = { kind = "accept", quest = 287 }
local kill = { kind = "kill", quest = 287, objective = 1, npc = 1123 }
local turn = { kind = "turnIn", quest = 287 }
local loot = { kind = "loot", quest = 151, objective = 1, item = 1528, quantity = 8 }
local interact = { kind = "interact", quest = 28, objective = 1, targetKind = "object", target = 15885 }
local use = { kind = "useItem", quest = 55, objective = 1, item = 7297 }
local buy = { kind = "buy", vendor = 1678, item = 787, quantity = 2 }
local craft = { kind = "craft", spell = 7752, skill = 185, item = 787, quantity = 1 }
local gather = { kind = "gather", node = 176589, item = 13468, skill = 182, quantity = 1 }
local travel = { kind = "travel", map = 1436, x = 0.46, y = 0.383 }
local group = { kind = "group", members = 5 }

local function setup(suffix)
    local _, f, e, ledger, ns = fixture(suffix)
    f:login()
    f.quests, f.ready, f.money, f.bags = 39, false, 50, 1
    f.objectives = { { type = "monster", numFulfilled = 0, numRequired = 5, finished = false } }
    e.C_QuestLog.IsQuestDisabledForSession = constant(false)
    e.C_QuestLog.IsComplete = function() return f.ready end
    e.GetMoney = function() return f.money end
    local facts = { current = true, available = true, lossClear = true, matches = true, logComparable = true,
        slots = 0, freeSlots = 1, stackSize = 10, stackRoom = 0, copper = 0, seconds = 12.5, inputs = {} }
    local function proof(a)
        facts.serial, facts.at = ns.Character.Stamp()
        facts.mechanics = { known = true, limit = 0 }
        if a.quest == 28 then
            facts.mechanics.limit = 1800
            facts.mechanics.journey = { ready = true, group = true, supplies = true, travel = 60,
                work = 300, delivery = 10, reserve = 30 }
        end
        return facts
    end
    e.C_QuestLog.GetTimeAllowed = function(q) if q == 28 then return 1800, 100 end end
    local function expect(a, state, why)
        local checked = ns.Actions.Check(a, proof)
        assert(checked.state == state and checked.reason == why,
            a.kind .. " " .. checked.state .. " " .. tostring(checked.reason))
        if state == "feasible" then
            assert(checked.mode == "advisory" and checked.outcome == "unconfirmed" and checked.request ~= a)
            assert(checked.requires and checked.effects and checked.cost and checked.request.kind == a.kind)
        else assert(not checked.request and not checked.effects) end
        return checked
    end
    expect(accept, "unknown", "eligibility") -- real ledger with no compatible pack
    ledger.Rules = function(id)
        assert(id == 287)
        return { complete = true, minLevel = 1 }
    end
    return ns, f, e, facts, expect
end

local function quests(suffix)
    local _, f, e, facts, expect = setup(suffix)
    f.quests = 40
    expect(accept, "blocked", "logFull")
    f.quests = 39
    e.C_QuestLog.GetMaxNumQuests = constant(39)
    expect(accept, "blocked", "logFull")
    e.C_QuestLog.GetMaxNumQuests = constant(100)
    e.C_QuestLog.GetMaxNumQuestsCanAccept = constant(0)
    expect(accept, "unknown", "logCap")
    e.C_QuestLog.GetMaxNumQuestsCanAccept = constant(40)
    facts.logComparable = nil
    expect(accept, "unknown", "logScope")
    facts.logComparable, facts.lossClear = true, false
    expect(accept, "blocked", "loss")
    facts.lossClear = nil
    expect(accept, "unknown", "loss")
    facts.lossClear = true
    local a = expect(accept, "feasible")
    assert(a.requires.logSlots == 1 and a.effects.logSlots == 1 and a.effects.activate == 287)
    assert(not f.active and f.quests == 39)
    for _, action in ipairs({ kill, loot, interact, use, turn }) do expect(action, "blocked", "notActive") end
    f.active, f.quests = 287, 40
    f:fire("QUEST_ACCEPTED", 287)
    expect(accept, "blocked", "logFull")
    expect(turn, "blocked", "notReady")
    facts.matches = false
    expect(kill, "blocked", "target")
    facts.matches = nil
    expect(kill, "unknown", "target")
    facts.matches = true
    f.objectives[1].type = "item"
    expect(kill, "unknown", "objectiveType")
    f.objectives[1].type = "monster"
    assert(expect(kill, "feasible").effects.attempt == 1 and f.objectives[1].numFulfilled == 0)
    e.C_QuestLog.IsFailed = constant(true)
    expect(kill, "blocked", "failed")
    e.C_QuestLog.IsFailed = constant(false)
    f.ready = true
    expect(turn, "unknown", "quest") -- readiness contradicts count
    f.objectives[1].numFulfilled, f.objectives[1].finished = 5, true
    expect(kill, "blocked", "finished")
    facts.slots = 2
    expect(turn, "blocked", "bagsFull")
    facts.slots = 1
    local t = expect(turn, "feasible")
    assert(t.effects.complete == 287 and t.effects.logSlots == -1 and f.quests == 40)
    expect(accept, "blocked", "logFull")
    f.ready, f.active, facts.slots = false, 151, 0
    expect(kill, "blocked", "notActive")
    f.objectives = { { type = "item", numFulfilled = 0, numRequired = 8, finished = false } }
    assert(expect(loot, "feasible").effects.receive.quantity == 8)
    f.active, f.objectives[1].type = 28, "object"
    expect(interact, "feasible")
    f.active, f.objectives[1].type, f.bags = 55, "monster", 0
    expect(use, "blocked", "items")
    f.bags = 1
    assert(not expect(use, "feasible").effects.consume[7297])
    facts.inputs = { [7297] = 1 }
    assert(expect(use, "feasible").effects.consume[7297] == 1)
    f.objectives[1].numRequired = "secret"
    expect(use, "unknown", "objective")
    f.active, f.quests, f.flags[287] = nil, 39, true
    expect(accept, "blocked", "eligibility")
    f.flags[287] = false
    expect(accept, "unknown", "eligibility") -- prior credit survives a cleared flag
end

local function supplies(suffix)
    local _, f, e, facts, expect = setup(suffix)
    facts.copper, facts.stock, facts.freeSlots = 50, 2, 0
    expect(buy, "blocked", "bagsFull")
    facts.stackRoom = 1
    expect(buy, "blocked", "bagsFull")
    facts.stackRoom = 2
    e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("budget 49")
    expect(buy, "blocked", "budget")
    e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("budget 50")
    local b = expect(buy, "feasible")
    assert(b.cost.copper == 50 and b.requires.bagSlots == 0 and f.money == 50)
    facts.stackRoom = nil
    expect(buy, "unknown", "stack")
    facts.stackRoom, facts.freeSlots, facts.stackSize = 0, 1, 1
    expect(buy, "blocked", "bagsFull")
    facts.freeSlots, f.money = 2, 49
    expect(buy, "blocked", "money")
    f.money = "secret"
    expect(buy, "unknown", "money")
    f.money, facts.stock = 50, 1
    expect(buy, "blocked", "stock")
    facts.stock, facts.copper = 2, nil
    expect(buy, "unknown", "price")
    facts.copper, facts.minRank = 0, 1
    e.C_SkillInfo = { GetSkillLineInfoByID = function(id)
        return { skillID = id, isHeader = false, rank = f.skillRank, maxRank = 300 }
    end }
    e.C_SpellBook = { IsSpellKnown = constant(true) }
    e.C_TradeSkillUI = { IsRecipeProfessionLearned = constant(true) }
    expect(gather, "blocked", "rank")
    expect(craft, "blocked", "rank")
    f.skillRank, facts.minRank = 299, 300
    expect(gather, "blocked", "rank")
    f.skillRank = 300
    expect(gather, "feasible")
    f.skillRank, facts.minRank = 1, 1
    e.C_SpellBook.IsSpellKnown = constant(false)
    expect(craft, "blocked", "recipe")
    e.C_SpellBook.IsSpellKnown = constant(true)
    facts.inputs, f.total, f.bags = { [6303] = 1 }, 100, 0
    expect(craft, "blocked", "items") -- bank cannot cover a carried deficit
    f.bags = 1
    local c = expect(craft, "feasible")
    assert(c.requires.rank == 1 and c.effects.receive.item == 787 and c.effects.consume[6303] == 1)
    facts.inputs[6303] = 2
    assert(c.effects.consume[6303] == 1 and f.bags == 1 and f.skillRank == 1)
    facts.inputs = nil
    expect(craft, "unknown", "inputs")
    facts.inputs = {}
    for i = 1, 17 do facts.inputs[i] = 1 end
    expect(craft, "invalid", "inputs")
end

local function boundaries(suffix)
    local ns, _, e, facts, expect = setup(suffix)
    e.UnitOnTaxi = constant(false)
    e.GetNumGroupMembers = constant(0)
    assert(expect(travel, "feasible").effects.destination.map == 1436)
    e.UnitOnTaxi = constant(true)
    expect(travel, "blocked", "inTransit")
    e.UnitOnTaxi = constant(false)
    facts.remaining = 12
    expect(travel, "blocked", "deadline")
    facts.seconds = nil
    expect(travel, "unknown", "deadline")
    facts.remaining = nil
    assert(expect(travel, "feasible").cost.seconds == "unknown")
    facts.current = false
    expect(travel, "unknown", "stale")
    facts.current, facts.available = true, false
    expect(group, "blocked", "unavailable")
    facts.available = true
    e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("group defer")
    expect(group, "blocked", "groupDeferred")
    e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS("group allow")
    assert(expect(group, "feasible").effects.members == 5)
    e.GetNumGroupMembers = constant(5)
    expect(group, "blocked", "groupReady")
    assert(expect({ kind = "wait", seconds = 2.5 }, "feasible").cost.seconds == 2.5)
    assert(expect({ kind = "defer", quest = 287, reason = "choice" }, "feasible").effects.deferred == 287)
    assert(ns.Actions.Check(accept).reason == "evidence")
    assert(ns.Actions.Check(accept, function() error("private") end).reason == "unreadable")
    local ran = false
    local function unsafe() ran = true end
    for _, action in ipairs({
        { kind = "abandon", quest = 287 }, { kind = "accept", quest = 0 },
        { kind = "accept", quest = 287, execute = unsafe }, { kind = "accept", quest = 287, canAccept = true },
        { kind = "kill", npc = 1123 }, { kind = "wait", seconds = 0 / 0 },
        { kind = "wait", seconds = math.huge }, { kind = "defer", quest = 287, reason = "macro" },
        { kind = "travel", map = 1436, x = 1.1, y = 0 }, { kind = "loot", item = 1528, quantity = 8 },
        setmetatable({ kind = "accept" }, { __index = unsafe }),
    }) do expect(action, "invalid", "shape") end
    assert(not ran)
end

local function publication(suffix)
    local ns, f, e, facts = setup(suffix)
    local s, frame, proposed, during, partial = ns.Scheduler, {}, accept
    local protectedCalls = 0
    local function forbidden() protectedCalls = protectedCalls + 1 end
    e.AcceptQuest, e.CompleteQuest, e.GetQuestReward, e.RunMacroText = forbidden, forbidden, forbidden, forbidden
    e.CreateFrame, e.debugprofilestop = constant(frame), constant(0)
    frame.RegisterEvent = constant(true)
    function frame:SetScript(name, fn) self[name] = fn end
    function frame.UnregisterAllEvents() end
    local calls = 0
    local function step(_, draft)
        draft.action, draft.scratch = proposed, true
        if partial then partial = false return false end
        return true
    end
    local function inspect(copy, token)
        assert(copy ~= proposed and token == s.Status().generation)
        calls = calls + 1
        if during then during() end
        facts.serial, facts.at = ns.Character.Stamp()
        facts.mechanics = { known = true, limit = 0 }
        return facts
    end
    assert(s.Start(step, inspect))
    local function tick() frame:OnUpdate() end
    local function refresh() s.Invalidate("log") tick() end
    partial = true
    refresh()
    local first, revision, valid = s.Plan()
    assert(valid and calls == 1 and not first.scratch and first.action.request.quest == 287)
    proposed = kill
    refresh()
    local old, token, current = s.Plan()
    assert(old == first and revision == token and not current and not frame.OnUpdate)
    assert(s.Status().state == "blockedAction" and s.Status().refusal == "notActive")
    proposed, f.quests = accept, 40
    refresh()
    assert(s.Status().refusal == "logFull" and s.Plan() == first)
    f.quests, facts.current = 39, false
    refresh()
    assert(s.Status().state == "unknownAction" and s.Plan() == first)
    facts.current = true
    during = function() s.Invalidate("bags") end
    refresh()
    assert(s.Plan() == first and frame.OnUpdate)
    during = nil
    tick()
    local nextPlan, newer, fresh = s.Plan()
    assert(fresh and newer > token and nextPlan ~= first and not s.Status().refusal)
    proposed = { kind = "accept", quest = 287, macro = "/run" }
    refresh()
    assert(s.Status().state == "invalidAction" and s.Plan() == nextPlan)
    proposed = accept
    local oldMoney = e.GetMoney
    facts.copper = 1
    e.GetMoney = function() f:fire("QUEST_LOG_UPDATE") return 50 end
    refresh()
    assert(s.Status().refusal == "stale" and s.Plan() == nextPlan)
    e.GetMoney = oldMoney
    s.Stop()
    assert(s.Start(function(_, draft) draft.actions = { accept, kill } return true end))
    refresh()
    assert(s.Status().state == "invalidAction" and not s.Plan())
    s.Stop()
    assert(s.Start(step))
    refresh()
    assert(s.Status().refusal == "evidence" and not s.Plan())
    s.Stop()
    assert(protectedCalls == 0)
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    quests(suffix)
    supplies(suffix)
    boundaries(suffix)
    publication(suffix)
end
print("PASS: both manifests, 13 advisory actions, acceptance before credit, log and bag limits, costs and publication guards")

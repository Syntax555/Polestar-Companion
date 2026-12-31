-- Reduced Phase 05 gates (Codex and QuestDB, skill ranks from Codex).
-- Rule completeness, character observations, readiness, costs and urgency
-- are simulated. No live availability, cap or XP observation is assumed.
local fixture = dofile("tests/fixtures/character.lua")
local rules = {
    [783] = { complete = true, zone = 1429, minLevel = 1 },
    [7] = { complete = true, zone = 1429, minLevel = 1, any = { 783 } },
    [18] = { complete = true, zone = 1429, minLevel = 2, any = { 783 } },
    [5261] = { complete = true, zone = 1429, minLevel = 1, any = { 783 }, closedBy = { 33 } },
    [33] = { complete = true, zone = 1429, minLevel = 1 },
    [298] = { complete = true, zone = 1432, minLevel = 10 },
    [301] = { complete = true, zone = 1432, minLevel = 10, any = { 298 } },
    [302] = { complete = true, zone = 1455, minLevel = 10, any = { 301 } },
    [3448] = { complete = true, zone = 1455, minLevel = 45 },
    [91751] = { complete = true, zone = 1429, minLevel = 5, skill = 393, skillRank = 1 },
    [91753] = { complete = true, zone = 1429, minLevel = 5, skill = 333, skillRank = 1 },
    [387] = { complete = true, zone = 1453, minLevel = 22 },
    -- 2955 is reference-only. Leave both its rule and placement absent.
}

local function facts(q)
    if not rules[q] then return end
    return { current = true, safe = true, feasible = true, region = 0, zone = rules[q].zone, area = 1,
        urgent = q == 5261, group = q == 387,
        cost = { travel = 1, combat = 0, waiting = 0, group = 0, revisit = 0 } }
end

local function scenario(suffix, emit, case, level, ids)
    local c, f, env, _, ns = fixture(suffix)
    f.level = level
    env.C_QuestLog.IsQuestDisabledForSession = function() return false end
    -- Rebuild from the adapter on each observation. Only character evidence
    -- can carry credit across these independent planner and ledger instances.
    local function record(step)
        local plan = assert(ns.Planner.New(#ids, function(q) return rules[q] end, c.Read))
        for _, q in ipairs(ids) do assert(plan:Refresh(q, facts(q))) end
        local report = assert(plan:Review())
        local pick = report.selected
        local fields = { "level=" .. c.Read("identity").level, "total=" .. report.total,
            "held=" .. report.held, "pick=" .. (pick and pick.quest .. "/" .. pick.reason or report.state) }
        for _, q in ipairs(ids) do
            local x = assert(plan:Explain(q))
            local why = x.reason == x.gate and x.reason or x.gate .. "/" .. x.reason
            if x.risk then why = why .. "/" .. x.risk end
            fields[#fields + 1] = q .. "=" .. x.current .. "/" .. x.lifetime .. "/" .. why
        end
        emit(case, step, table.concat(fields, " "))
        return plan
    end
    return f, env, record, c
end

local function start(suffix, emit)
    local f, _, record = scenario(suffix, emit, "level1", 1, { 783, 7, 18, 5261, 33 })
    f:login()
    record("fresh")
    f.flags[783] = true
    f:fire("QUEST_LOG_UPDATE")
    record("after-783")
end

local function irregular(suffix, emit)
    local f, env, record, c = scenario(suffix, emit, "irregular50", 50, { 783, 298, 301, 302, 3448, 2955 })
    f.history, f.flags = { 783, 298 }, { [783] = true, [298] = true }
    f.active, f.quests = 301, 2
    f.log = { { isHeader = false, questID = 301, isHidden = false },
        { isHeader = false, questID = 3448, isHidden = true } }
    -- A visible ID cannot fill in an unreadable point check.
    env.C_QuestLog.IsOnQuest = function(q)
        if q ~= 3448 then return q == f.active end
    end
    f:login()
    local history = c.Read("history").ids
    table.sort(history)
    local hidden = c.Read("entry", 2)
    assert(hidden.hidden)
    emit("irregular50", "observations", "history=" .. table.concat(history, ",") ..
        " log=" .. c.Read("log").quests .. " visible=" .. c.Read("entry", 1).questID ..
        " hidden=" .. hidden.questID .. " flags=" .. c.Read("flags", hidden.questID).state)
    record("mixed-log")
    f.active, f.flags[301] = nil, true
    f.quests, f.log = 1, { f.log[2] }
    f:fire("QUEST_LOG_UPDATE")
    record("after-301")
end

local function cleanup(suffix, emit)
    -- Level 60 stands in for cap in this fixture only.
    local f, _, record = scenario(suffix, emit, "cap", 60, { 783, 7, 2955 })
    f.flags[783] = true
    f:login()
    record("unfinished")
    f.flags[7] = true
    f:fire("QUEST_LOG_UPDATE")
    record("after-7")
end

local function profession(suffix, emit)
    local f, env, record = scenario(suffix, emit, "profession", 5, { 91751, 91753 })
    f.skillID = 393
    env.C_SkillInfo = { GetSkillLineInfoByID = function(id)
        return { isHeader = false, skillID = id, rank = id == f.skillID and 1 or 0, maxRank = 300 }
    end }
    f:login()
    record("skinning")
    f.flags[91751] = true
    f:fire("QUEST_LOG_UPDATE")
    record("credited")
    f.skillID, f.flags[91751] = 333, false
    f:fire("SKILL_LINES_CHANGED")
    f:fire("QUEST_LOG_UPDATE")
    record("enchanting")
end

local function deferred(suffix, emit)
    local f, env, record = scenario(suffix, emit, "deferred", 26, { 387, 2955 })
    f:login()
    local settings = env.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS
    settings("group defer")
    local old = record("group-defer")
    settings("group allow")
    local report, why = old:Review()
    assert(not report and why == "settings")
    record("group-allow")
end

return function(suffix, emit)
    start(suffix, emit)
    irregular(suffix, emit)
    cleanup(suffix, emit)
    profession(suffix, emit)
    deferred(suffix, emit)
end

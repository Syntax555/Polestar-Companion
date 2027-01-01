-- Independent Phase 18 control, using the same character adapter, ledger and
-- clock as the worker. No profile injection, guide writer or claim of travel.
local setup, mines = assert(loadfile("tests/dungeons.lua"))("alpha")
local scope = { map = mines.map, work = {}, gates = mines.gates, wings = mines.wings }
for _, task in ipairs(mines.work) do
    if task.quest == 166 then scope.work[1] = task end
end
assert(scope.work[1].pickupNPC == 234 and scope.work[1].encounter == 2747)

local function review(suffix)
    local f, run, plan, ns, env = setup(suffix, scope)
    local character = ns.Character
    local session = assert(character.Session())
    local started, why = ns.Alpha.Start()
    assert(not ns.AlphaProfile() and not started and why == "pending")
    -- Phase 31 Human warrior already observed in Dun Morogh. Coordinates,
    -- player state, group, save and access evidence are simulated.
    f.level, f.class, f.race, f.map = 19, 1, 1, 1426
    env.C_Map = {
        GetBestMapForUnit = function() return f.map end,
        GetPlayerMapPosition = function() return { x = 0.4, y = 0.5 } end,
    }
    local who, origin = character.Read("identity"), character.Read("map")
    assert(who.raceToken == "Human" and who.classToken == "WARRIOR" and who.faction == "Alliance")
    assert(character.Current(origin) and origin.uiMapID == 1426)
    run.access = nil
    local exterior
    f.change = function(site)
        local map = character.Read("map")
        site.access = character.Current(map) and map.uiMapID == 1436 and exterior
        site.canPrepare = site.access
    end
    f:accept(155)
    local away = assert(plan())
    assert(away.decision == "blocked" and #away.before == 0 and #away.inside == 0)
    assert(away.returns[1].trigger.key == 155 and not f.log[166])

    -- Observe a second arrival. Neither map alone supplies a usable path.
    f.map = 1436
    f:fire("ZONE_CHANGED_NEW_AREA")
    local stale, reason = ns.Dungeons.Plan(scope, run)
    assert(not stale and reason == "stale" and not character.Current(origin))
    local unverified = assert(plan())
    assert(unverified.decision == "blocked" and #unverified.before == 0)
    exterior = true
    local pending = assert(plan())
    local row = pending.before[1]
    assert(row.quest == 166 and row.step == "prerequisite" and row.trigger.key == 155)
    assert(row.trigger.kind == "completed" and #pending.pickups == 0 and #pending.inside == 0)
    assert(ns.Ledger.Lookup(166).prerequisite == 155 and not character.Read("flags", 155).completed)

    -- Unreadable history must withhold both a pickup and a claimed path.
    local flagged = env.C_QuestLog.IsQuestFlaggedCompleted
    env.C_QuestLog.IsQuestFlaggedCompleted = function(q)
        if q ~= 155 then return flagged(q) end
    end
    f:fire("QUEST_LOG_UPDATE")
    local unknown = assert(plan())
    assert(unknown.review[1].state == "uncertain" and #unknown.before == 0 and #unknown.inside == 0)
    env.C_QuestLog.IsQuestFlaggedCompleted = flagged
    f:finish(155)
    assert(character.Read("flags", 155).turnedInAt == f.now)
    assert(not ns.Dungeons.Plan(scope, run))
    local unlocked = assert(plan())
    assert(unlocked.pickups[1] == 166 and not f.log[166] and #unlocked.inside == 0)
    assert(unlocked.decision == "blocked" and unlocked.blockers[1].reason == "access")
    run.access, exterior = true, nil
    local missing = assert(plan())
    assert(missing.review[1].reason == "access" and #missing.pickups == 0)
    exterior = true
    assert(plan().decision == "prepare")
    f:accept(166)
    local carried = assert(plan())
    -- Reviewing one task cannot make the full dungeon ready.
    assert(carried.decision == "partial" and carried.warnings[1].reason == "coverage")
    assert(carried.inside[1].quest == 166 and carried.inside[1].step == "objective")
    assert(character.Session() == session and not character.Read("flags", 166).completed)
    assert(not ns.Provider.Gate() and ns.Scheduler.Status().state == "stopped")
end

for _, suffix in ipairs({ "", "_Camelot" }) do review(suffix) end
print("PASS: both manifests, alternate arrival, external 155 before 166, separate entry gate and partial dungeon scope")

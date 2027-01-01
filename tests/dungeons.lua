-- Verified membership and gates (verify_instances.py, verify_dungeons.py).
-- Player facts, completeness, entry, party agreement and save are simulated.
local fixture = dofile("tests/fixtures/character.lua")
local function task(q, kind, data)
    local w = data or {}
    w.quest, w.kind, w.slot = q, kind, w.slot or 1
    return w
end

local function scope(map, work)
    return { map = map, work = work, gates = {}, wings = {}, covered = true }
end

local stock = scope(34, {
    task(391, "outside", { pickupNPC = 1719, actor = 1716, encounter = 2760 }),
    task(389, "delivery", { pickupNPC = 1646 }),
    task(388, "outside", { pickupNPC = 1721 }),
    task(387, "outside", { pickupNPC = 1719, actor = 1706 }),
    task(387, "outside", { pickupNPC = 1719, actor = 1711, slot = 2 }),
    task(387, "outside", { pickupNPC = 1719, actor = 1715, slot = 3 }),
    task(386, "outside", { pickupNPC = 859, pickupMap = 1433, actor = 1696, encounter = 2756 }),
    task(378, "outside", { pickupNPC = 1074, pickupMap = 1437, actor = 1666, encounter = 2757 }),
    task(377, "outside", { pickupNPC = 270, pickupMap = 1431, finishNPC = 270, finishMap = 1431, actor = 1663, encounter = 2759 }),
})
local mines = scope(36, {
    task(166, "outside", { pickupNPC = 234, actor = 639, encounter = 2747 }),
    task(214, "outside", { pickupNPC = 820 }),
    task(167, "exterior", { pickupNPC = 656 }), task(168, "exterior", { pickupNPC = 656 }),
    task(373, "starter", { actor = 639, encounter = 2747, item = 2874 }),
    task(1654, "outside", { pickupNPC = 6181, actor = 641 }),
    task(1806, "followup", { pickupNPC = 6181 }),
    task(95036, "outside", { pickupNPC = 259620, actor = 641, slot = 2 }),
    task(2040, "outside", { pickupNPC = 6579, actor = 642, optional = true }),
    task(92753, "unknown"), task(7938, "unknown"),
})
local levels = { [377] = 22, [378] = 22, [386] = 22, [387] = 22, [388] = 22,
    [389] = 16, [391] = 16, [166] = 14, [214] = 14, [167] = 15, [168] = 14, [373] = 16,
    [1654] = 20, [1806] = 20, [95036] = 20, [2040] = 15, [92753] = 9, [7938] = 10,
    [2200] = 37, [2201] = 37, [4081] = 48, [4082] = 50, [4083] = 40, [5305] = 50, [5307] = 50 }
local pre = { [166] = 155, [214] = 155, [378] = 303, [389] = 373, [391] = 389,
    [1654] = 1653, [1806] = 1654, [95036] = 95034, [92753] = 92752,
    [2200] = 2199, [2201] = 2200, [4082] = 4081 }
-- The optional source replay reads these exact fixtures, so changing a
-- slot, actor, level or prerequisite cannot silently detach the traces.
if arg[2] == "--facts" then
    for _, dungeon in ipairs({ stock, mines }) do
        for _, w in ipairs(dungeon.work) do
            print(dungeon.map, w.quest, w.slot, levels[w.quest], pre[w.quest] or 0, w.pickupNPC or 0,
                w.pickupMap or 0, w.actor or 0, w.encounter or 0, w.item or 0)
        end
    end
    return
end

local function ids(rows)
    local out = {}
    for _, row in ipairs(rows) do out[#out + 1] = row.quest end
    return table.concat(out, ",")
end
local function get(rows, q)
    for _, row in ipairs(rows) do if row.quest == q then return row end end
end

local function setup(suffix, dungeon)
    local c, f, e, ledger, ns = fixture(suffix)
    f:login()
    f.settings = e.SlashCmdList.POLESTARCOMPANIONSETTINGS
    f.level, f.class, f.race, f.items, f.finished = 60, 2, 1, {}, {}
    e.C_QuestLog.IsOnQuest = function(q) return f.log[q] == true end
    e.C_QuestLog.IsQuestDisabledForSession = function() return false end
    e.C_QuestLog.ReadyForTurnIn = function(q) return f.finished[q] == true end
    e.C_QuestLog.IsComplete = function(q) return f.finished[q] == true and not f.conflict end
    e.C_QuestLog.GetQuestObjectives = function(q)
        local result = {}
        local count = ({ [387] = 3, [4081] = 3, [1654] = 4, [95036] = 4,
                         [373] = 0, [389] = 0, [1806] = 0, [2200] = 0 })[q] or 1
        for i = 1, count do
            result[i] = { type = (q == 387 or q == 4081) and "monster" or "item", finished = f.finished[q] == true,
                numFulfilled = f.finished[q] and 1 or 0, numRequired = 1 }
        end
        return result
    end
    e.C_Item.GetItemCount = function(item, bank)
        assert(not bank)
        return f.items[item] or 0
    end
    e.C_SkillInfo = { GetSkillLineInfoByID = function(id)
        return { isHeader = false, skillID = id, rank = f.skillRank, maxRank = 300 }
    end }
    ns.QuestData.Bits = function() return f.class, f.race end
    e.UnitFactionGroup = function() return f.side or "Alliance" end
    -- Only the tested restrictions are varied. Other conditions, including
    -- spell specialization and server rules, are assumed clear in fixtures.
    ledger.Rules = function(q)
        if not levels[q] then return end
        local r = { complete = true, minLevel = levels[q], any = pre[q] and { pre[q] } }
        if q == 1654 or q == 1806 then r.classes, r.races, r.side = 2, 5, "A"
        elseif q == 95036 then r.classes, r.races, r.side = 2, 16, "H"
        elseif q == 4083 then r.skill, r.skillRank = 186, 230
        elseif q == 5305 or q == 5307 then r.skill, r.skillRank = 164, 250
        elseif q == 4081 or q == 4082 then r.side = "H"
        elseif dungeon.map == 34 or dungeon.map == 36 and q ~= 7938 then r.side = "A" end
        return r
    end
    local function inspect(q, slot)
        local site = { current = true, matches = true, access = true, lossClear = true, nearby = false,
            canPrepare = q ~= 378 or f.canVisitWetlands == true }
        if q == 2040 and not f.flags[2041] then site.lossClear, site.risk = false, 2041 end
        if q == 92753 or q == 7938 then site.matches = nil end
        if f.change then f.change(site, q, slot) end
        return ns.Readiness.Observe(q, site)
    end
    local run = { map = dungeon.map, difficulty = 1, group = true, safe = true, access = true, mode = "plan",
        joint = true, freeLogSlots = 12, partyKeys = {}, save = { map = dungeon.map, difficulty = 1,
        observed = f.now, expires = f.now + 30, locked = false, compatible = true, resetAt = f.now + 90,
        encounters = { [2747] = false, [2756] = false, [2757] = false, [2759] = false, [2760] = false } } }
    local function plan(provider)
        run.serial, run.at = c.Stamp()
        if run.save then run.save.serial = run.serial end -- simulate a fresh save review
        return ns.Dungeons.Plan(dungeon, run, provider or inspect)
    end
    function f:accept(q)
        self.log[q] = true
        self:fire("QUEST_ACCEPTED", q)
    end
    function f:finish(q)
        self.log[q], self.flags[q] = nil, true
        self:fire("QUEST_TURNED_IN", q)
    end
    return f, run, plan, ns, e
end

local function stockade(suffix, emit)
    local f, run, plan = setup(suffix, stock)
    f.level, f.flags[373] = 21, true
    local early = plan()
    assert(table.concat(early.pickups, ",") == "389" and get(early.before, 391).trigger.key == 389)
    assert(get(early.returns, 377).trigger.key == 22 and #early.inside == 0)
    run.deferred = { [389] = true }
    assert(get(plan().returns, 391).hold == "deferredPrerequisite" and #plan().before == 0)
    run.deferred = nil
    f.change = function(site, q) if q == 389 then site.lossClear = false end end
    assert(get(plan().returns, 391).hold == "prerequisite" and #plan().before == 0)
    f.change = nil
    f:accept(389)
    f.finished[389] = true
    assert(get(plan().before, 389).step == "handIn")
    f:finish(389)
    assert(table.concat(plan().pickups, ",") == "391")
    f:accept(391)
    f.level = 27
    f:fire("PLAYER_LEVEL_UP", 27)
    f.canVisitWetlands = true
    local partial = plan()
    assert(partial.decision == "prepare" and ids(partial.inside) == "391")
    assert(get(partial.before, 378).trigger.key == 303)
    local dusk = get(partial.before, 377).work
    assert(dusk.pickupMap == 1431 and dusk.pickupNPC == 270 and dusk.actor == 1663)
    assert(table.concat(partial.pickups, ",") == "377,386,387,388" and partial.slots == 5)
    f.settings("group defer")
    local deferred = plan()
    assert(deferred.decision == "defer" and deferred.reason == "groupDeferred" and #deferred.rows == #partial.rows)
    f.settings("group allow")
    run.mode = "defer"
    assert(plan().decision == "defer")
    run.mode, run.group = "opportunity", false
    assert(plan().decision == "blocked" and plan().blockers[1].reason == "groupUnavailable")
    run.group = true
    local earlyGroup = plan()
    assert(earlyGroup.decision == "opportunity" and ids(earlyGroup.inside) == "391")
    assert(get(earlyGroup.warnings, 377).hold == "skippedPreparation")
    assert(get(earlyGroup.returns, 378).trigger.key == 303 and not f.log[377])
    run.mode, run.freeLogSlots = "plan", 4
    assert(plan().decision == "review")
    f:finish(303)
    run.freeLogSlots = 5
    local all = plan()
    assert(table.concat(all.pickups, ",") == "377,378,386,387,388" and all.decision == "prepare")
    for _, q in ipairs(all.pickups) do f:accept(q) end
    local full = plan()
    assert(full.decision == "ready" and #full.before == 0 and #full.returns == 0)
    assert(ids(full.inside) == "377,378,386,387,387,387,388,391")
    f.finished[377] = true
    f:fire("QUEST_LOG_UPDATE")
    local returnTrip = plan()
    local back = get(returnTrip.after, 377)
    assert(not get(returnTrip.inside, 377) and back.step == "checkHandIn" and back.trigger.kind == "ready")
    assert(back.work.finishMap == dusk.pickupMap and back.work.finishNPC == dusk.pickupNPC)
    f:finish(377)
    assert(not get(plan().after, 377))
    if emit then
        emit("dungeon", "stockade-prep", ("%s pickups=%s inside=%s needs=%d"):format(
            partial.decision, table.concat(partial.pickups, ","), ids(partial.inside), get(partial.before, 378).trigger.key))
        emit("dungeon", "early-group", ("%s inside=%s warning377=%s returns=%s"):format(
            earlyGroup.decision, ids(earlyGroup.inside), get(earlyGroup.warnings, 377).hold, ids(earlyGroup.returns)))
        emit("dungeon", "prepared", full.decision .. " inside=" .. ids(full.inside))
        emit("dungeon", "return", ("%d=%s map=%d npc=%d"):format(
            back.quest, back.step, back.work.finishMap, back.work.finishNPC))
    elseif suffix == "" then
        print("Stockade | 373 done -> 389 -> 391 | 377 in Duskwood at level 22 | 378 after 303")
        print("Stockade | early group with " .. ids(earlyGroup.inside) .. " | skipped Duskwood pickup warned")
        print("Stockade | after pickups " .. table.concat(all.pickups, ",") .. " | six quests, eight objectives")
        print("Stockade | 377 finished -> check hand-in at NPC " .. back.work.finishNPC .. " in Duskwood")
    end
end

local function deadmines(suffix)
    local f, run, plan = setup(suffix, mines)
    f.level, f.flags[155], f.flags[1653] = 19, true, true
    local early = plan()
    assert(table.concat(early.pickups, ",") == "166,167,168,214")
    assert(get(early.review, 2040).risk == 2041 and get(early.returns, 1654).trigger.key == 20)
    assert(get(early.review, 7938) and get(early.review, 92753) and get(early.rows, 95036).state == "excluded")
    assert(ids(early.inside) == "373" and early.inside[1].step == "findStarter")
    f.level = 21
    f:fire("PLAYER_LEVEL_UP", 21)
    f:finish(2041)
    local ready = plan()
    assert(table.concat(ready.pickups, ",") == "166,167,168,214,1654,2040")
    for _, q in ipairs(ready.pickups) do f:accept(q) end
    local prepared = plan()
    assert(ids(prepared.before) == "167,168" and prepared.before[1].step == "exterior")
    assert(ids(prepared.inside) == "166,214,373,1654,2040" and #prepared.followups == 0)
    assert(ids(prepared.after) == "1806" and get(prepared.after, 1806).trigger.key == 1654)
    local letter = get(prepared.inside, 373)
    assert(letter.work.actor == get(prepared.inside, 166).work.actor and letter.work.item == 2874)
    f.finished[167], f.finished[168] = true, true
    f:fire("QUEST_LOG_UPDATE")
    assert(plan().decision == "partial")
    run.skipOptional = true
    assert(get(plan().returns, 2040).hold == "deferred" and not get(plan().inside, 2040))
    run.skipOptional, run.deferred = false, { [1654] = true }
    assert(get(plan().returns, 1654).hold == "deferred")
    run.deferred, run.save.locked, run.save.encounters[2747] = nil, true, true
    local saved = plan()
    assert(saved.lockout == "saved" and get(saved.returns, 166).hold == "encounterDone")
    assert(get(saved.returns, 373).trigger.key == 2747 and not get(saved.inside, 373))
    f.items[2874] = 1
    f:fire("BAG_UPDATE_DELAYED")
    assert(get(plan().before, 373).step == "itemHeld")
    f:accept(373)
    f.items[2874], f.finished[373] = 0, true
    local carried = plan()
    assert(get(carried.after, 373).step == "handIn" and not get(carried.returns, 373))
    assert(not get(carried.inside, 373) and get(carried.returns, 166))
    f:finish(373)
    assert(get(plan().rows, 373).state == "resolved")
    if suffix == "" then
        print("Deadmines | 1654 at level 20 | review 2041 before 2040 | 167,168 outside")
        print("Deadmines | " .. ids(prepared.inside) .. " | 166 and starter 373 share encounter 2747")
        print("Deadmines | 2874 held -> 373 accepted | no repeat for the letter")
    end
    local h, _, horde = setup(suffix, mines)
    h.side, h.race, h.flags[95034] = "Horde", 16, true
    assert(table.concat(horde().pickups, ",") == "95036" and get(horde().rows, 1654).state == "excluded")
    h.class = 1
    assert(#horde().pickups == 0)
end

local function visits(suffix)
    -- Same NPC 6912, inside Uldaman. Quest 2200 is a delivery, no objective.
    local uldaman = scope(70, { task(2201, "inside", { pickupNPC = 6912, after = 2200, order = 1 }),
        task(2200, "turnin", { actor = 6912, order = 2 }) })
    local f, run, plan = setup(suffix, uldaman)
    f.flags[2199] = true
    f:accept(2200)
    assert(#plan().followups == 0)
    f.finished[2200], f.conflict = true, true
    assert(plan().review[1].reason == "turnIn" and #plan().followups == 0)
    f.conflict = false
    local handoff = plan()
    assert(ids(handoff.inside) == "2200" and handoff.inside[1].step == "handIn")
    assert(ids(handoff.followups) == "2201" and handoff.followups[1].trigger.key == 2200)
    assert(#handoff.before == 0 and not f.log[2201])
    run.freeLogSlots = 0
    assert(plan().decision == "review")
    run.mode = "opportunity"
    assert(plan().decision == "opportunity" and #plan().followups == 0 and plan().returns[1].hold == "capacity")
    f:finish(2200)
    run.mode, run.freeLogSlots = "plan", 1
    assert(plan().inside[1].step == "acceptInside")
    f:accept(2201)
    assert(plan().inside[1].step == "objective")

    -- A mandatory exterior hand-in in Blackrock Depths requires re-entry,
    -- but only while both verified interior stops still lie ahead.
    local depths = scope(230, { task(4081, "outside", { actor = 8891 }),
        task(4082, "inside", { after = 4081, exitNPC = 9077, actor = 8894 }), task(4083, "inside") })
    depths.gates = { { id = "shadowforge-key", need = "one", item = 11000, goal = { 3802 }, any = false } }
    local h, group, review = setup(suffix, depths)
    h.side, h.skillRank = "Horde", 229
    h:accept(4081)
    assert(review().gates[1].state == "unknown")
    group.partyKeys[11000] = false
    h:finish(3802)
    assert(review().gates[1].state == "missing" and review().gates[1].progress == "met")
    assert(review().decision == "blocked")
    group.partyKeys[11000] = true
    local trip = review()
    assert(trip.decision == "partial" and ids(trip.inside) == "4081")
    local back = get(trip.returns, 4082)
    assert(back.required and back.hold == "reentry" and back.work.exitNPC == 9077 and back.trigger.key == 4081)
    assert(get(trip.returns, 4083).trigger.key == 186 and get(trip.returns, 4083).reason == "rank/186")
    group.deferred = { [4081] = true }
    assert(not get(review().returns, 4082).required)
    group.deferred, h.skillRank = nil, 230
    h:fire("SKILL_LINES_CHANGED")
    assert(get(review().inside, 4083).step == "acceptInside")
    h:finish(4081)
    assert(ids(review().inside) == "4082,4083" and #review().returns == 0)
    group.freeLogSlots = 0
    assert(review().decision == "review")
    group.mode = "opportunity"
    assert(review().decision == "review" and #review().inside == 0)
end

local function gates(suffix)
    local strat = scope(329, { task(5307, "outside", { wing = "undead" }),
        task(5305, "outside", { wing = "live" }) })
    strat.wings = { "undead", "live" }
    strat.gates = { { id = "key-to-the-city", need = "one", item = 12382, goal = {}, any = false,
                       optional = true, door = "undead" } }
    local f, run, plan = setup(suffix, strat)
    run.door, run.partyKeys[12382] = "undead", true
    f.skillRank = 0
    assert(plan().decision == "blocked" and get(plan().returns, 5305).reason == "profession/164")
    f.skillRank = 250
    f:fire("SKILL_LINES_CHANGED")
    assert(plan().gates[1].state == "missing" and table.concat(plan().pickups, ",") == "5305,5307")
    run.mode = "opportunity"
    f:accept(5305)
    assert(plan().decision == "blocked")
    f.items[12382] = 1
    f:fire("BAG_UPDATE_DELAYED")
    assert(plan().decision == "opportunity" and table.concat(plan().wings) == "live")
    f:accept(5307)
    assert(ids(plan().inside) == "5307,5305" and table.concat(plan().wings, ",") == "undead,live")
    run.door, f.items[12382], strat.wings = "live", 0, { "live", "undead" }
    assert(plan().gates[1].optional and ids(plan().inside) == "5305,5307")
    run.partyKeys[12382] = false
    assert(plan().warnings[1].item == 12382 and #plan().blockers == 0)
    -- Synthetic mix of an indoor acceptance and carried work tests ordering
    -- independently of the actual Stratholme pickup locations.
    strat.work[2].kind, f.log[5305], run.mode = "inside", nil, "plan"
    assert(ids(plan().inside) == "5305,5307" and plan().inside[1].step == "acceptInside")

    local sewer = scope(2959, {})
    sewer.gates = { { id = "sewer-key", need = "one", item = 277507, goal = { 96984 }, any = false, onAccept = true } }
    local h, party, check = setup(suffix, sewer)
    h.side, party.partyKeys[277507] = "Horde", false
    h:accept(96984)
    assert(check().gates[1].progress == "met" and check().gates[1].state == "missing")
    h.items[277507] = 1
    assert(check().gates[1].state == "met")

    -- Exercise the same gate evaluator against pinned non-dungeon rules.
    local attune = scope(533, {})
    attune.gates = { { id = "dread-citadel", need = "each", goal = { 9121, 9122, 9123 }, any = true, open = false } }
    local a, evidence, status = setup(suffix, attune)
    assert(status().gates[1].state == "missing" and status().gates[1].reportedOpen == false)
    a:finish(9122)
    evidence.access = nil
    assert(status().gates[1].state == "met" and status().decision == "blocked")
end

local function guard(suffix)
    local dungeon = scope(36, { task(166, "outside", { encounter = 2747 }) })
    local f, run, plan, ns = setup(suffix, dungeon)
    f.flags[155] = true
    f:accept(166)
    assert(plan().decision == "ready")
    dungeon.covered = nil
    assert(plan().decision == "partial")
    dungeon.covered, run.mode, run.group = true, "opportunity", nil
    assert(plan().blockers[1].reason == "groupUnknown")
    run.group, run.safe = true, false
    assert(plan().decision == "blocked")
    run.safe, run.save.compatible = true, false
    assert(plan().decision == "blocked")
    run.save.compatible, run.save.encounters[2747] = true, nil
    assert(plan().decision == "defer" and plan().returns[1].hold == "encounterUnknown")
    run.save.encounters[2747] = false
    local save = run.save
    for _, key in ipairs({ "map", "difficulty", "observed", "expires", "resetAt" }) do
        local prior = save[key]
        save[key] = key == "observed" and f.now + 1 or f.now
        local held = plan()
        assert(held.decision == "blocked" and not held.resetAt and #held.inside == 0)
        save[key] = prior
    end
    run.save = nil
    assert(plan().decision == "blocked" and plan().lockout == "unknown")
    run.save = save
    assert(plan(function() error("unavailable") end).review[1].reason == "evidence")
    f.change = function() f:fire("GROUP_ROSTER_UPDATE") end
    local result, reason = plan()
    assert(not result and reason == "changed")
    f.change = nil
    f:fire("UPDATE_INSTANCE_INFO")
    local stale, why = ns.Dungeons.Plan(dungeon, run)
    assert(not stale and why == "stale")
    f:fire("ENCOUNTER_END")
    run.serial, run.at = ns.Character.Stamp()
    assert(ns.Dungeons.Plan(dungeon, run).lockout == "stale")
    assert(plan().decision == "ready")
    f.now = f.now + 1
    assert(not ns.Dungeons.Plan(dungeon, run))
    run.partyKeys = 3
    assert(not plan())
    run.partyKeys = {}
    dungeon.gates = { { id = "invalid", need = "one", goal = {}, any = false } }
    assert(not plan())
    dungeon.gates = {}
    dungeon.work[2] = dungeon.work[1]
    assert(not plan())
    dungeon.work[2] = nil
    dungeon.work[65] = task(214, "outside")
    assert(not plan())
end

if ... == "baseline" then return stockade end
if ... == "alpha" then return setup, mines end

for _, suffix in ipairs({ "", "_Camelot" }) do
    stockade(suffix)
    deadmines(suffix)
    visits(suffix)
    gates(suffix)
    guard(suffix)
end
print("PASS: both manifests, dungeon preparation, later unlocks, handoffs, returns, wings, gates and partial groups")

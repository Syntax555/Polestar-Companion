-- One requested observation at a time. Never return mutable client tables.
local _, ns = ...
local inputs = ns.CharacterInputs
ns.CharacterInputs = nil
local clean, integer, id, register = inputs.readable, inputs.integer, inputs.id, inputs.register

local function flag(v)
    v = clean(v)
    if type(v) == "boolean" then return v end
end

local function number(v)
    v = clean(v)
    if type(v) == "number" and v > -math.huge and v < math.huge then return v end
end

local function text(v)
    v = clean(v)
    if type(v) == "string" and v ~= "" then return v end
end

-- Failed and restricted results never become false, zero or chat text.
local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return clean(value) end
end

local function tuple(fn, ...)
    if type(fn) ~= "function" then return {} end
    local ok, values = pcall(function(...) return { fn(...) } end, ...)
    if ok then return values end
    return {}
end

local function unknown(r, reason)
    r.state, r.reason = "unknown", reason or "unreadable"
end

local function requireFields(r, ...)
    local missing = 0
    for i = 1, select("#", ...) do
        if r[select(i, ...)] == nil then missing = missing + 1 end
    end
    if missing == select("#", ...) then return unknown(r) end
    if missing > 0 then r.state, r.reason = "partial", "unreadable" end
end

register("identity", "identity", false, function(r)
    local class, race = tuple(_G.UnitClass, "player"), tuple(_G.UnitRace, "player")
    r.classID, r.classToken = id(class[3]), text(class[2])
    r.raceID, r.raceToken = id(race[3]), text(race[2])
    r.faction = text(call(_G.UnitFactionGroup, "player"))
    r.level = id(call(_G.UnitLevel, "player"))
    requireFields(r, "classID", "raceID", "faction", "level")
end)

register("money", "money", false, function(r)
    r.copper = integer(call(_G.GetMoney))
    requireFields(r, "copper")
end)

-- A resurrection or connection event requests another read. Neither the
-- event name nor an invitation proves the character can resume.
register("condition", "condition", false, function(r)
    r.connected = flag(call(_G.UnitIsConnected, "player"))
    r.dead = flag(call(_G.UnitIsDeadOrGhost, "player"))
    r.pvp = flag(call(_G.UnitIsPVP, "player"))
    r.invite, r.summon = inputs.pending()
    requireFields(r, "connected", "dead", "pvp")
end, 0)

register("timer", "quest", true, function(r, q)
    local log = _G.C_QuestLog or {}
    if call(log.IsOnQuest, q) ~= true then return unknown(r, "inactive") end
    local pair = tuple(log.GetTimeAllowed, q)
    local total, elapsed = number(pair[1]), number(pair[2])
    if not total or total <= 0 or total > 2147483647 then return unknown(r, "timer") end
    r.total = total
    if not elapsed or elapsed < 0 then return unknown(r, "timer") end
    r.elapsed = elapsed
    r.deadline = r.at + math.max(0, total - elapsed)
end, 0)

register("log", "log", false, function(r)
    local q = _G.C_QuestLog
    local counts = tuple(q.GetNumQuestLogEntries)
    r.shown, r.quests = integer(counts[1]), integer(counts[2])
    r.overallCap, r.standardCap = id(call(q.GetMaxNumQuests)), id(call(q.GetMaxNumQuestsCanAccept))
    requireFields(r, "shown", "quests", "overallCap", "standardCap")
end)

register("entry", "log", true, function(r, index)
    local row = call(_G.C_QuestLog.GetInfo, index)
    if type(row) ~= "table" then return unknown(r) end
    r.header = flag(row.isHeader)
    if r.header == nil then return unknown(r) end
    if r.header then return end
    r.questID, r.hidden = id(row.questID), flag(row.isHidden)
    if not r.questID then return unknown(r) end
    requireFields(r, "questID", "hidden")
end)

-- Keep the returned native array private. Bound each copy, including the first,
-- and refuse to continue an old cursor after an intervening history change.
register("history", "history", false, function(r)
    if call(_G.UnitAffectingCombat, "player") ~= false then return unknown(r, "deferred") end
    local list = call(_G.C_QuestLog.GetAllCompletedQuestIDs)
    if type(list) ~= "table" then return unknown(r) end
    local cursor, done
    local function page()
        if done then return nil, "end" end
        local ids = {}
        for _ = 1, 64 do
            local index, value = next(list, cursor)
            if index == nil then done = true break end
            if not id(index) or not id(value) then done = true return nil, "invalid" end
            ids[#ids + 1], cursor = value, index
        end
        return ids
    end
    r.ids, r.reason = page()
    if not r.ids then return unknown(r, r.reason) end
    r.Next = function()
        if not ns.Character.Current(r) then return nil, "stale" end
        if call(_G.UnitAffectingCombat, "player") ~= false then return nil, "deferred" end
        local ok, ids, why = pcall(page)
        if ok then return ids, why end
        return nil, "unreadable"
    end
end)

local function hostFlags(q)
    local host = _G.Polestar
    if not host or not host.API or host.API.version ~= 1 or not host.Compat then return end
    local c, positives = host.Compat, {}
    -- Public Compat functions can return false for missing values.
    if call(c.IsOnQuest, q) == true then positives.active = true end
    if call(c.IsQuestCompleted, q) == true then positives.completed = true end
    if call(c.IsQuestReadyForTurnIn, q) == true then positives.ready = true end
    if next(positives) then return positives end
end

local function objectives(fn, q)
    local list = call(fn, q)
    if type(list) ~= "table" then return end
    local out, n, short = {}, 0, false
    for index, row in pairs(list) do
        n = n + 1
        if n > 64 or not id(index) or index > 64 or type(clean(row)) ~= "table" then return end
        local kind, finished = text(row.type), flag(row.finished)
        local have, need = integer(row.numFulfilled), integer(row.numRequired)
        if not kind or finished == nil or not have or not need then return end
        if (kind == "item" or kind == "monster") and not finished and have < need then short = true end
        out[index] = { type = kind, finished = finished, have = have, need = need }
    end
    for i = 1, n do if not out[i] then return end end
    return out, short
end

-- Point checks for the ledger skip objective, account and host reads.
local function flags(r, q)
    local log = _G.C_QuestLog or {}
    r.active = flag(call(log.IsOnQuest, q))
    r.completed = flag(call(log.IsQuestFlaggedCompleted, q))
    r.repeatable = flag(call(log.IsRepeatableQuest, q))
    r.turnedInAt = inputs.handIn(q, r.at)
    return log
end

register("flags", "quest", true, function(r, q)
    local log = flags(r, q)
    r.sessionDisabled = flag(call(log.IsQuestDisabledForSession, q))
    requireFields(r, "active", "completed", "repeatable", "sessionDisabled")
    if r.turnedInAt and r.state == "unknown" then r.state = "partial" end
end)

-- A positive ID in the open NPC list is current evidence only. Absence
-- says nothing about another NPC, a different start or a later visit.
register("offer", "offer", true, function(r, q)
    if not inputs.gossipOpen() then return unknown(r, "closed") end
    local list = call(_G.C_GossipInfo.GetAvailableQuests)
    if type(list) ~= "table" then return unknown(r) end
    local count = 0
    for _, row in pairs(list) do
        count = count + 1
        if count > 64 or type(clean(row)) ~= "table" then return unknown(r) end
        if id(row.questID) == q then r.offered = true return end
    end
    unknown(r, "unseen")
end, 0)

register("quest", "quest", true, function(r, q)
    local log = flags(r, q)
    r.accountCompleted = flag(call(log.IsQuestFlaggedCompletedOnAccount, q))
    local ok, host = pcall(hostFlags, q)
    if ok then r.polestar = host end
    if r.active then
        local rows, short = objectives(log.GetQuestObjectives, q)
        r.objectives = rows
        r.ready = flag(call(log.ReadyForTurnIn, q))
        r.failed = flag(call(log.IsFailed, q))
        r.complete = flag(call(log.IsComplete, q))
        requireFields(r, "completed", "accountCompleted", "repeatable", "active", "ready", "complete", "failed", "objectives")
        if r.ready and short then r.state, r.reason = "conflict", "counts" end
    else
        requireFields(r, "active", "completed", "accountCompleted", "repeatable")
    end
end)

register("skills", "skills", false, function(r)
    r.count = integer(call(_G.C_SkillInfo.GetNumSkillLines))
    requireFields(r, "count")
end)

local function skill(r, row, expected)
    if type(row) ~= "table" then return unknown(r) end
    r.header = flag(row.isHeader)
    if r.header == nil then return unknown(r) end
    if r.header then
        if expected then return unknown(r, "header") end
        return
    end
    local key = id(row.skillID)
    if not key or (expected and key ~= expected) then return unknown(r, "skill") end
    r.skillID, r.rank, r.maxRank = key, integer(row.rank), integer(row.maxRank)
    requireFields(r, "skillID", "rank", "maxRank")
end

register("skillRow", "skills", true, function(r, index)
    skill(r, call(_G.C_SkillInfo.GetSkillLineInfo, index))
end)

register("skill", "skills", true, function(r, key)
    skill(r, call(_G.C_SkillInfo.GetSkillLineInfoByID, key), key)
end)

-- Profession indexes are transient. Preserve the native slots and resolve each
-- to the skill line in this same observation. No profession names are keys.
register("professions", "skills", false, function(r)
    local ok, a, b, c, d, e, f = pcall(_G.GetProfessions)
    if not ok then return unknown(r) end
    local slots = { a, b, c, d, e, f }
    r.lines = {}
    for i = 1, 6 do
        local index = id(slots[i])
        if index then
            local info = tuple(_G.GetProfessionInfo, index)
            local key = id(info[7])
            if key then r.lines[i] = { skillID = key, rank = integer(info[3]), maxRank = integer(info[4]) } end
            if not key or not r.lines[i].rank or not r.lines[i].maxRank then r.state = "partial" end
        elseif clean(slots[i]) ~= nil or (_G.issecretvalue and _G.issecretvalue(slots[i])) then
            r.state = "partial"
        end
    end
    if not next(r.lines) then return unknown(r, "noVisibleLines") end
end)

register("recipe", "recipes", true, function(r, key)
    local ui = _G.C_TradeSkillUI or {}
    local info = call(ui.GetRecipeInfo, key)
    r.spellKnown = flag(call((_G.C_SpellBook or {}).IsSpellKnown, key))
    r.professionLearned = flag(call(ui.IsRecipeProfessionLearned, key))
    -- The export omits the recipe shape. Keep Polestar's learned field as a
    -- hint only, separate from the character's own spellbook.
    if type(info) == "table" then r.learnedHint = flag(info.learned) end
    requireFields(r, "spellKnown", "professionLearned")
end)

register("reputation", "reputation", true, function(r, key)
    local row = call(_G.C_Reputation.GetFactionDataByID, key)
    if type(row) ~= "table" or id(row.factionID) ~= key then return unknown(r) end
    if flag(row.isHeader) ~= false and flag(row.isHeaderWithRep) ~= true then return unknown(r, "header") end
    r.reaction, r.standing = integer(row.reaction), number(row.currentStanding)
    r.lower, r.upper = number(row.currentReactionThreshold), number(row.nextReactionThreshold)
    local account = flag(row.isAccountWide)
    if account == nil then r.scope = "unknown" elseif account then r.scope = "account" end
    r.accountWide = account
    requireFields(r, "reaction", "standing", "lower", "upper", "accountWide")
end)

local function quantity(item, bank)
    return integer(call(_G.C_Item and _G.C_Item.GetItemCount, item, bank, false, false, false))
end

register("item", "bags", true, function(r, item)
    r.count = quantity(item, false)
    requireFields(r, "count")
end)

register("bag", "bags", true, function(r, bag, slot)
    local container = _G.C_Container
    r.slots = integer(call(container.GetContainerNumSlots, bag))
    if not r.slots then return unknown(r) end
    if slot == nil then return end
    if not id(slot) or slot > r.slots then return unknown(r, "slot") end
    local row = call(container.GetContainerItemInfo, bag, slot)
    if type(row) ~= "table" then return unknown(r, "emptyOrUnreadable") end
    r.slot, r.itemID = slot, id(row.itemID)
    r.count, r.locked, r.bound = integer(row.stackCount), flag(row.isLocked), flag(row.isBound)
    requireFields(r, "itemID", "count", "locked", "bound")
end)

-- General-purpose space only. Specialty bags and partial stacks need
-- item-specific fit checks before any actual acquisition.
register("space", "bags", false, function(r)
    local free = 0
    for bag = 0, 4 do
        local result = tuple(_G.C_Container.GetContainerNumFreeSlots, bag)
        local slots, family = integer(result[1]), integer(result[2])
        if not slots or (slots > 0 and not family) then return unknown(r) end
        if family == 0 then free = free + slots end
    end
    r.free = free
end)

register("bank", "bank", true, function(r, item)
    local bank, types = _G.C_Bank or {}, (_G.Enum or {}).BankType or {}
    local kind = integer(types.Character)
    if inputs.bankOpen() and kind and call(bank.CanViewBank, kind) == true then
        r.usable = flag(call(bank.CanUseBank, kind))
        local bags, total = quantity(item, false), quantity(item, true)
        if bags and total and total >= bags then return inputs.bank(r, item, total - bags) end
        r.reason = "counts"
    else
        r.reason = "access"
    end
    inputs.bank(r, item)
end)

register("map", "map", false, function(r)
    local map = _G.C_Map or {}
    r.uiMapID = id(call(map.GetBestMapForUnit, "player"))
    local pos = r.uiMapID and call(map.GetPlayerMapPosition, r.uiMapID, "player")
    if type(pos) == "table" then
        local x, y = number(pos.x), number(pos.y)
        if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 and x + y > 0 then r.x, r.y = x, y end
    end
    local world = tuple(_G.UnitPosition, "player")
    local x, y, z, key = number(world[1]), number(world[2]), number(world[3]), integer(world[4])
    if x and y and z and key and (x ~= 0 or y ~= 0) then r.world = { x = x, y = y, z = z, mapID = key } end
    requireFields(r, "uiMapID", "x", "y", "world")
end, 0)

register("travel", "travel", false, function(r)
    r.onTaxi = flag(call(_G.UnitOnTaxi, "player"))
    r.bind = text(call(_G.GetBindLocation))
    r.combat = flag(call(_G.UnitAffectingCombat, "player"))
    requireFields(r, "onTaxi", "bind")
end)

-- Sample capabilities only for shortlisted legs. Cooldowns use the client
-- clock, never the server timestamp used by the surrounding snapshot.
register("hearth", "travel", false, function(r)
    local cd = tuple((_G.C_Item or {}).GetItemCooldown, 6948)
    local start, duration, now = number(cd[1]), number(cd[2]), number(call(_G.GetTime))
    if not start or not duration or not now or start < 0 or duration < 0 or now < start
        or flag(cd[3]) ~= true or (start == 0 and duration > 0) then return unknown(r, "cooldown") end
    r.wait = math.max(0, start + duration - now)
end, 0)

register("mount", "travel", true, function(r, key)
    local info = tuple((_G.C_MountJournal or {}).GetMountInfoByID, key)
    if id(info[12]) ~= key then return unknown(r, "mount") end
    r.usable, r.collected = flag(info[5]), flag(info[11])
    requireFields(r, "usable", "collected")
end, 0)

register("teleport", "travel", true, function(r, key)
    r.known = flag(call((_G.C_SpellBook or {}).IsSpellKnown, key))
    r.usable = flag(call((_G.C_Spell or {}).IsSpellUsable, key))
    requireFields(r, "known", "usable")
end, 0)

register("taxi", "travel", true, function(r, uiMapID)
    if call(_G.UnitAffectingCombat, "player") ~= false then return unknown(r, "deferred") end
    local nodes = call(_G.C_TaxiMap.GetTaxiNodesForMap, uiMapID)
    if type(nodes) ~= "table" then return unknown(r) end
    local seen, count = {}, 0
    for _, node in pairs(nodes) do
        count = count + 1
        if count > 256 or type(clean(node)) ~= "table" then return unknown(r, "nodes") end
        local key, missing = id(node.nodeID), flag(node.isUndiscovered)
        if not key or missing == nil or seen[key] ~= nil then return unknown(r, "node") end
        seen[key] = not missing
    end
    r.discovered = seen
end)

register("group", "group", false, function(r)
    r.party = flag(call(_G.UnitInParty, "player"))
    r.raidIndex = id(call(_G.UnitInRaid, "player"))
    r.size = integer(call(_G.GetNumGroupMembers))
    r.raid = flag(call(_G.IsInRaid))
    if r.raidIndex then r.raid = true end
    requireFields(r, "party", "raid", "size")
end)

register("instance", "instance", false, function(r)
    local where = tuple(_G.IsInInstance)
    r.inside, r.instanceType = flag(where[1]), text(where[2])
    if r.inside == nil then return unknown(r) end
    if r.inside then
        local info = tuple(_G.GetInstanceInfo)
        r.difficulty, r.instanceID = integer(info[3]), id(info[8])
        requireFields(r, "inside", "instanceType", "difficulty", "instanceID")
    end
end)

local function freshLocks(r)
    local at = inputs.savesAt()
    if not at or at > r.at or r.at - at > 30 then
        unknown(r, "awaitUpdate")
        return false
    end
    r.at = at
    return true
end

register("lockouts", "locks", false, function(r)
    if not freshLocks(r) then return end
    r.count = integer(call(_G.GetNumSavedInstances))
    requireFields(r, "count")
end)

register("save", "locks", true, function(r, index)
    if not freshLocks(r) then return end
    local row = tuple(_G.GetSavedInstanceInfo, index)
    if not text(row[1]) or not integer(row[2], 1) then return unknown(r) end
    r.saveID, r.resetSeconds, r.difficulty = row[2], integer(row[3]), integer(row[4])
    r.locked, r.extended, r.raid = flag(row[5]), flag(row[6]), flag(row[8])
    r.total, r.done = integer(row[11]), integer(row[12])
    requireFields(r, "saveID", "resetSeconds", "difficulty", "locked", "extended", "raid", "total", "done")
end)

register("encounter", "locks", true, function(r, mapID, encounterID, difficulty)
    if not id(encounterID) or not integer(difficulty) then return unknown(r, "id") end
    if not freshLocks(r) then return end
    r.encounterID, r.difficulty = encounterID, difficulty
    r.complete = flag(call(_G.C_RaidLocks.IsEncounterComplete, mapID, encounterID, difficulty))
    requireFields(r, "complete")
end)

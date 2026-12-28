-- Packaged Lua 5.1 simulation. Quest IDs come from the Phase 05 ledger.
-- Counts, identities, professions, objective progress and dates are synthetic.
local addon, folder = "PolestarCompletionist", arg[1] .. "/"
local function constant(v) return function() return v end end
local function private() error("private fixture") end

local function fixture(suffix, db, guid, declined)
    local f = { guid = guid or "private-player", build = "70790", now = 1800000000, events = {},
        level = 1, skillID = 164, skillRank = 0, bags = 0, total = 0, visible = true, reads = 0,
        history = {}, log = {}, captures = {}, flags = {}, objectives = {}, bankReads = 0 }
    local env = {
        assert = assert, error = error, pcall = pcall, ipairs = ipairs, next = next, pairs = pairs, select = select,
        math = math, table = table, type = type, tonumber = tonumber, SlashCmdList = {},
        print = function(line)
            assert(not line:find("private"))
            f.captures[#f.captures + 1] = line
        end,
        GetLocale = function() return f.locale or "enUS" end,
        GetBuildInfo = function() return "1.60.1", f.build, nil, 16001 end,
        issecretvalue = function(value) return value == "secret" end,
        UnitGUID = function(unit) assert(unit == "player") return f.guid end,
        UnitLevel = function() return f.level end,
        UnitClass = function() return "Krieger", "WARRIOR", 1 end,
        UnitRace = function() return "Mensch", "Human", 1 end,
        UnitFactionGroup = constant("Alliance"),
        UnitAffectingCombat = function() return f.combat == true end,
        GetMoney = constant(0),
        GetServerTime = function() return f.now end,
        IsLoggedIn = function() return f.online == true end,
        CreateFrame = function(kind) assert(kind == "Frame" and not f.created) f.created = true return f end,
        PolestarCompletionistCharDB = db,
        C_QuestLog = {
            GetNumQuestLogEntries = function() return #f.log, f.quests or 0 end,
            GetMaxNumQuestsCanAccept = constant(40), GetMaxNumQuests = constant(100),
            GetInfo = function(i) return f.log[i] end,
            GetAllCompletedQuestIDs = function() f.reads = f.reads + 1 return f.history end,
            IsOnQuest = function(q) return f.active == q end,
            IsQuestFlaggedCompleted = function(q) f.reads = f.reads + 1 return f.flags[q] == true end,
            IsQuestFlaggedCompletedOnAccount = function(q) return q == 555 end,
            IsRepeatableQuest = constant(false), IsFailed = constant(false),
            GetQuestObjectives = function(q) assert(f.active == q) return f.objectives end,
            ReadyForTurnIn = function() return f.ready end, IsComplete = constant(true),
        },
        C_Item = { GetItemCount = function(item, bank, uses, reagent, account)
            assert(item > 0 and uses == false and reagent == false and account == false)
            if bank then f.bankReads = f.bankReads + 1 return f.total end
            return f.bags
        end },
        Enum = { BankType = { Character = 0 } },
        C_Bank = { CanViewBank = function(k) assert(k == 0) return f.visible end, CanUseBank = constant(false) },
        C_Container = { GetContainerNumSlots = constant(16), GetContainerItemInfo = function(bag, slot)
            if bag == 0 and slot == 1 then return { itemID = 733, stackCount = 3, isLocked = true, isBound = false } end
        end },
    }
    function f:RegisterEvent(event)
        if event == declined then return false end
        self.events[event] = true
        return true
    end
    function f:SetScript(name, fn) assert(name == "OnEvent") self.callback = fn end
    function f:fire(event, ...)
        assert(self.events[event], event)
        self:callback(event, ...)
    end
    function f:login()
        self.online = true
        self:fire("PLAYER_LOGIN")
    end
    local ns = {}
    env._G = env
    for file in io.lines(folder .. addon .. suffix .. ".toc") do
        if file:match("%.lua$") then setfenv(assert(loadfile(folder .. file)), env)(addon, ns) end
    end
    assert(f.created and f.reads == 0 and ns.Scheduler.Status().state == "stopped")
    f:fire("ADDON_LOADED", "Polestar")
    f:fire("ADDON_LOADED", addon)
    assert(ns.Character.Read("identity").reason == "offline" and env.PolestarCompletionistCharDB == db)
    return ns.Character, f, env, ns.Ledger
end

local function fresh(suffix)
    local c, f, e = fixture(suffix)
    f:login()
    local who, log = c.Read("identity"), c.Read("log")
    assert(who.state == "known" and who.level == 1 and who.classID == 1 and who.raceID == 1)
    assert(who.faction == "Alliance" and who.storage == "ready" and who.events and c.Current(who))
    assert(log.shown == 0 and log.quests == 0 and log.standardCap == 40 and log.overallCap == 100)
    assert(e.PolestarCompletionistCharDB.version == 2 and f.reads == 0)
    f.combat = true
    assert(c.Read("history").reason == "deferred" and f.reads == 0)
    f.combat = false
    local history = c.Read("history")
    assert(#history.ids == 0 and history.Next() == nil)
    local q = c.Read("quest", 555)
    assert(q.active == false and q.completed == false and q.accountCompleted and not q.turnedInAt)
    assert(c.Read("quest", 0).reason == "id" and c.Read("quest", "secret").state == "unknown")
    assert(c.Read("world").reason == "field" and c.Read("item", 733).count == 0)
    local cash = c.Read("money")
    assert(cash.copper == 0 and c.Current(cash))
    e.GetMoney = constant(250)
    f:fire("PLAYER_MONEY")
    assert(not c.Current(cash) and c.Read("money").copper == 250 and c.Current(q))
    f.level = 2
    f:fire("PLAYER_LEVEL_UP", 2)
    assert(not c.Current(who) and c.Read("identity").level == 2 and c.Current(log))
    e.C_QuestLog.GetMaxNumQuestsCanAccept = constant(0)
    assert(not c.Read("log").standardCap and c.Read("log").state == "partial")
    e.GetMoney, e.UnitRace, f.level = private, nil, "secret"
    assert(c.Read("money").state == "unknown" and not c.Read("identity").level)
    assert(c.Read("identity").state == "partial" and not c.Read("identity").raceID)
    e.SlashCmdList.POLESTARCOMPLETIONIST("character")
    assert(f.captures[1]:find("Level ?", 1, true))
    local reads = f.reads
    for _ = 1, 2000 do
        f:fire("PLAYER_STARTED_MOVING")
        f:fire("PLAYER_STOPPED_MOVING")
        f:fire("QUEST_WATCH_UPDATE", 282)
    end
    assert(f.reads == reads and c.Current(q) and not f.events.PARTY_KILL)
    f:fire("QUEST_WATCH_UPDATE", "secret")
    assert(not c.Current(q))
    f.now = "secret"
    assert(c.Read("log").reason == "time")
end

local function middle(suffix)
    local c, f, e = fixture(suffix)
    f.level, f.active, f.quests, f.ready = 31, 555, 1, true
    f.log = { { isHeader = true }, { isHeader = false, questID = 555, isHidden = true } }
    f.history = { 282, 535 }
    f.objectives = { { type = "item", finished = false, numFulfilled = 1, numRequired = 2 } }
    f:login()
    local log = c.Read("log")
    assert(log.quests == 1 and log.shown == 2 and c.Read("identity").level == 31)
    assert(c.Read("entry", 1).header and not c.Read("entry", 1).questID)
    assert(c.Read("entry", 2).hidden and c.Read("entry", 2).questID == 555)
    assert(c.Read("entry", 3).state == "unknown")
    local initial = c.Read("history")
    assert(#initial.ids == 2 and initial.ids[1] == 282)
    initial.ids[1] = nil
    assert(f.history[1] == 282)
    local q = c.Read("quest", 555)
    assert(q.state == "conflict" and q.reason == "counts" and not c.Current(q))
    q.objectives[1].have = 2
    assert(f.objectives[1].numFulfilled == 1)
    f.objectives[1].numFulfilled, f.objectives[1].finished = 2, true
    f:fire("QUEST_WATCH_UPDATE", 555)
    local changed, other = c.Read("quest", 555), c.Read("quest", 287)
    assert(changed.state == "known" and changed.ready and changed.complete and changed.completed == false)
    f:fire("QUEST_WATCH_UPDATE", 555)
    assert(not c.Current(changed) and c.Current(other) and c.Current(log))
    f.active = nil
    f:fire("QUEST_REMOVED", 555, false)
    assert(not c.Current(log) and not c.Read("quest", 555).turnedInAt)
    f:fire("QUEST_TURNED_IN", 555, 0, 0)
    local _, reason = initial.Next()
    assert(reason == "stale" and c.Read("quest", 555).turnedInAt == f.now)
    assert(c.Read("quest", 555).completed == false)
    f.flags[555] = true
    f:fire("QUEST_LOG_UPDATE")
    assert(not c.Current(other) and c.Read("quest", 555).completed)
    e.Polestar = { API = { version = 1 }, Compat = {
        IsOnQuest = private, IsQuestReadyForTurnIn = constant(false), IsQuestCompleted = constant(true) } }
    e.C_QuestLog.IsQuestFlaggedCompleted = private
    local hint = c.Read("quest", 555)
    assert(hint.completed == nil and hint.polestar.completed and hint.polestar.ready == nil and hint.state == "partial")
    e.Polestar.API.version = 2
    assert(not c.Read("quest", 555).polestar)
    f.history = { 555, "secret" }
    assert(c.Read("history").state == "unknown")
    f.active, f.ready = 555, nil
    f.objectives[1].numFulfilled = "secret"
    local bad = c.Read("quest", 555)
    assert(not bad.objectives and bad.ready == nil and bad.active and bad.state == "partial")
    e.C_QuestLog.IsOnQuest = function() f:fire("QUEST_LOG_UPDATE") return false end
    assert(c.Read("quest", 555).reason == "changed")
end

local function professions(suffix)
    local c, f, e = fixture(suffix)
    f:login()
    local function row()
        return { isHeader = false, skillID = f.skillID, rank = f.skillRank, maxRank = 300 }
    end
    e.C_SkillInfo = { GetNumSkillLines = constant(2), GetSkillLineInfo = function(index)
        if index == 1 then return { isHeader = true } end
        return row()
    end, GetSkillLineInfoByID = function(key) if f.skillID == key then return row() end end }
    e.GetProfessions = function() return nil, 9 end
    e.GetProfessionInfo = function(index) assert(index == 9) return "localized", nil, f.skillRank, 300, nil, nil, f.skillID end
    e.C_SpellBook = { IsSpellKnown = function() return f.skillID == 164 end }
    e.C_TradeSkillUI = { GetRecipeInfo = constant({ learned = true }), IsRecipeProfessionLearned = constant(true) }
    assert(c.Read("skills").count == 2 and c.Read("skillRow", 1).header)
    assert(c.Read("skillRow", 2).skillID == 164 and c.Read("skill", 164).rank == 0)
    local skill, jobs, recipe = c.Read("skill", 164), c.Read("professions"), c.Read("recipe", 2660)
    assert(jobs.lines[2].skillID == 164 and recipe.spellKnown and recipe.learnedHint)
    f.skillID, f.skillRank = 171, 75
    f:fire("SKILL_LINES_CHANGED")
    assert(not c.Current(skill) and not c.Current(jobs) and not c.Current(recipe))
    assert(c.Read("skill", 164).state == "unknown" and c.Read("skill", 171).rank == 75)
    assert(c.Read("professions").lines[2].skillID == 171)
    local after = c.Read("recipe", 2660)
    assert(after.spellKnown == false and after.learnedHint and after.professionLearned)
    f:fire("NEW_RECIPE_LEARNED", 2660)
    assert(not c.Current(after))
    e.C_SpellBook = nil
    assert(c.Read("recipe", 2660).state == "partial")
    e.C_Reputation = { GetFactionDataByID = function(key)
        return { factionID = key, isHeader = true, isHeaderWithRep = true, reaction = 3,
            currentStanding = -5, currentReactionThreshold = -3000, nextReactionThreshold = 0, isAccountWide = true }
    end }
    local rep, other = c.Read("reputation", 72), c.Read("reputation", 47)
    assert(rep.scope == "account" and rep.standing == -5 and rep.upper == 0 and rep.reaction == 3)
    f:fire("FACTION_STANDING_CHANGED", 72, 0)
    assert(not c.Current(rep) and c.Current(other))
    e.C_Reputation.GetFactionDataByID = constant(nil)
    assert(c.Read("reputation", 72).state == "unknown")
end

local function endgame(suffix)
    local c, f, e = fixture(suffix)
    f.level = 60
    e.UnitRace = function() return "Orc", "Orc", 2 end
    e.UnitClass = function() return "Shaman", "SHAMAN", 7 end
    e.UnitFactionGroup = constant("Horde")
    f:login()
    local who = c.Read("identity")
    assert(who.level == 60 and who.raceID == 2 and who.classID == 7 and who.faction == "Horde")
    e.C_Map = { GetBestMapForUnit = constant(1429), GetPlayerMapPosition = constant({ x = 0.25, y = 0.8 }) }
    e.UnitPosition = function() return -120, 310, 18, 0 end
    e.UnitOnTaxi, e.GetBindLocation = constant(false), constant("Inn")
    e.C_TaxiMap = { GetTaxiNodesForMap = constant({ { nodeID = 2, isUndiscovered = false },
        { nodeID = 4, isUndiscovered = true } }) }
    local pos, travel, taxi = c.Read("map"), c.Read("travel"), c.Read("taxi", 1429)
    assert(pos.world.mapID == 0 and pos.x == 0.25 and pos.world.x == -120)
    assert(not travel.onTaxi and travel.bind == "Inn" and taxi.discovered[2] and taxi.discovered[4] == false)
    f:fire("TAXI_NODE_STATUS_CHANGED")
    assert(not c.Current(taxi) and c.Current(pos))
    f:fire("ZONE_CHANGED_NEW_AREA")
    e.C_Map.GetPlayerMapPosition = constant({ x = 0, y = 0 })
    assert(not c.Current(pos) and c.Read("map").state == "partial")
    e.UnitInParty, e.UnitInRaid, e.IsInRaid, e.GetNumGroupMembers = constant(false), constant(3), constant(true), constant(20)
    local group = c.Read("group")
    assert(group.raidIndex == 3 and group.size == 20 and group.raid)
    f:fire("GROUP_ROSTER_UPDATE")
    e.GetNumGroupMembers, e.UnitInRaid, e.IsInRaid = nil, private, nil
    assert(not c.Current(group) and c.Read("group").size == nil and c.Read("group").raid == nil)
    e.IsInInstance = function() return true, "raid" end
    e.GetInstanceInfo = function() return "test", "raid", 1, nil, 40, nil, nil, 249 end
    assert(c.Read("instance").instanceID == 249)
    e.GetNumSavedInstances = constant(1)
    e.GetSavedInstanceInfo = function()
        return "mock", 12345678901, 3600, 1, true, false, nil, true, 40, "test", 1, 0
    end
    e.C_RaidLocks = { IsEncounterComplete = function(map, encounter, diff)
        assert(map == 249 and encounter == 1084 and diff == 1)
        return false
    end }
    assert(c.Read("lockouts").reason == "awaitUpdate")
    f:fire("UPDATE_INSTANCE_INFO")
    local save = c.Read("save", 1)
    assert(c.Read("lockouts").count == 1 and save.locked and save.resetSeconds == 3600 and save.done == 0)
    assert(save.extended == false and save.saveID ~= c.Read("instance").instanceID)
    assert(c.Read("encounter", 249, 1084, 1).complete == false)
    assert(c.Read("encounter", 249, nil, 1).reason == "id")
    f:fire("ENCOUNTER_END")
    assert(not c.Current(save) and c.Read("save", 1).state == "unknown")
    f:fire("UPDATE_INSTANCE_INFO")
    f.now = f.now + 31
    assert(c.Read("lockouts").reason == "awaitUpdate")
    e.GetNumSavedInstances = nil
    f:fire("UPDATE_INSTANCE_INFO")
    assert(c.Read("lockouts").state == "unknown")
end

local function relog(suffix)
    local c, f, e = fixture(suffix)
    f:login()
    f.bags, f.total = 3, 10
    assert(c.Read("bag", 0).slots == 16 and c.Read("bag", 0, 17).reason == "slot")
    local slot = c.Read("bag", 0, 1)
    assert(slot.locked and slot.bound == false and slot.itemID == 733 and slot.count == 3)
    assert(c.Read("bag", 0, 2).state == "unknown")
    assert(c.Read("bank", 733).state == "unknown" and f.bankReads == 0)
    f:fire("BANKFRAME_OPENED")
    local types = e.Enum.BankType
    e.Enum.BankType = nil
    assert(c.Read("bank", 733).state == "unknown" and f.bankReads == 0)
    e.Enum.BankType = types
    local bank, held = c.Read("bank", 733), c.Read("item", 733)
    assert(held.count == 3 and bank.count == 7 and bank.usable == false and c.Current(bank))
    f.bags, f.total = 5, 10
    f:fire("BAG_UPDATE_DELAYED")
    assert(not c.Current(bank) and not c.Current(held) and not c.Current(slot))
    assert(c.Read("bank", 733).count == 5)
    f.total = 1
    f:fire("PLAYERBANKSLOTS_CHANGED", 1)
    assert(c.Read("bank", 733).state == "stale" and c.Read("bank", 733).count == 5)
    f.visible = false
    assert(c.Read("bank", 733).reason == "access")
    f.visible, f.total = true, 5
    assert(c.Read("bank", 734).count == 0)
    f:fire("BANKFRAME_CLOSED")
    local reads = f.bankReads
    local old = c.Read("bank", 733)
    assert(old.count == 5 and old.at == f.now and old.state == "stale" and not c.Current(old))
    e.SlashCmdList.POLESTARCOMPLETIONIST("item 733")
    f.locale = "deDE"
    e.SlashCmdList.POLESTARCOMPLETIONIST("item 733")
    assert(f.captures[1]:find("historical") and f.captures[2]:find("früherer Stand") and f.bankReads == reads)
    f:fire("QUEST_TURNED_IN", 555)
    local db = e.PolestarCompletionistCharDB
    local identity = c.Read("identity")
    f:fire("PLAYER_LOGOUT")
    assert(not c.Current(identity) and c.Read("bank", 733).reason == "offline")
    local nextChar, nextFrame = fixture(suffix, db)
    nextFrame.now = f.now + 600
    nextFrame:login()
    assert(not nextChar.Current(identity))
    assert(nextChar.Read("bank", 733).state == "stale" and nextChar.Read("bank", 734).count == 0)
    assert(nextChar.Read("quest", 555).turnedInAt == f.now and not nextChar.Read("quest", 555).completed)
    nextFrame.guid = "private-other"
    assert(nextChar.Read("bank", 733).state == "unknown" and nextChar.Read("identity").storage == "owner")
    nextFrame:fire("QUEST_TURNED_IN", 287)
    assert(not db.turnedIn[287] and not nextChar.Read("quest", 555).turnedInAt)
end

local function migration(suffix)
    local v1 = { owner = "private-player", version = 1, bankAt = 1700000000, bank = { [733] = 4 } }
    local c, f, e = fixture(suffix, v1)
    f.guid = "secret"
    f:login()
    assert(c.Read("identity").reason == "identity" and e.PolestarCompletionistCharDB == v1)
    f.guid = v1.owner
    f:fire("PLAYER_ENTERING_WORLD")
    local db = e.PolestarCompletionistCharDB
    assert(db ~= v1 and db.version == 2 and v1.bank[733] == 4)
    assert(c.Read("bank", 733).at == v1.bankAt and c.Read("bank", 733).state == "stale")
    f:fire("PLAYER_ENTERING_WORLD")
    assert(e.PolestarCompletionistCharDB == db)
    for _, old in ipairs({
        { owner = f.guid, version = 3, bank = {} },
        { owner = f.guid, version = 1, bank = { [733] = -1 }, bankAt = f.now },
        { owner = f.guid, version = 1, bank = {}, extra = true },
        { owner = f.guid, version = 2, bank = { [733] = { count = 5, at = f.now + 1 } }, turnedIn = {} },
        { owner = "private-alt", version = 2, bank = {}, turnedIn = {} },
    }) do
        local other, frame, env = fixture(suffix, old)
        frame:login()
        frame:fire("QUEST_TURNED_IN", 555)
        frame:fire("BANKFRAME_OPENED")
        local result = other.Read("bank", 734)
        assert(result.storage ~= "ready" and result.count == 0 and not old.bank[734])
        assert(env.PolestarCompletionistCharDB == old and not (old.turnedIn and old.turnedIn[555]))
    end
    local blocked, frame, env = fixture(suffix)
    frame.build = "70791"
    frame:login()
    assert(blocked.Read("money").reason == "build" and not env.PolestarCompletionistCharDB)
    local limited, fail = fixture(suffix, nil, nil, "BANKFRAME_OPENED")
    fail:login()
    local result = limited.Read("bank", 733)
    assert(not result.events and not limited.Current(result) and limited.Current(limited.Read("identity")))
    local noExit, bad = fixture(suffix, nil, nil, "BANKFRAME_CLOSED")
    bad:login()
    bad:fire("BANKFRAME_OPENED")
    assert(not noExit.Current(noExit.Read("bank", 733)))
    f:fire("BANKFRAME_OPENED")
    for item = 1, 127 do assert(c.Read("bank", item).storage == "ready") end
    assert(c.Read("bank", 734).storage == "full" and not db.bank[734])
    assert(c.Read("bank", 733).storage == "ready")
end

local function eligibility(suffix)
    local _, f, e, ledger = fixture(suffix)
    f:login()
    local command = e.SlashCmdList.POLESTARCOMPLETIONISTLEDGER
    local disabled, offers = false, 0
    e.C_QuestLog.IsQuestDisabledForSession = function() return disabled end
    e.C_GossipInfo = { GetAvailableQuests = function()
        offers = offers + 1
        return { { questID = 555, isTrivial = true } }
    end }
    local db = e.PolestarCompletionistCharDB
    assert(ledger.Lookup(555).current == "unknown" and not db.completedAt and offers == 0)
    f:fire("GOSSIP_SHOW")
    local offered = ledger.Lookup(555)
    assert(offered.current == "available" and offered.reason == "offer" and not offered.ever)
    assert(ledger.Lookup(287).current == "unknown")
    command("555")
    assert(f.captures[1]:find("offered by this NPC"))
    f:fire("GOSSIP_CLOSED")
    assert(ledger.Lookup(555).current == "unknown" and offers == 3)
    disabled = true
    local session = ledger.Lookup(555)
    assert(session.current == "disabled" and session.lifetime == "unknown" and session.reason == "session")
    disabled, f.flags[555] = false, true
    f:fire("QUEST_LOG_UPDATE")
    assert(ledger.Lookup(555).current == "completed" and db.completedAt[555] == f.now and not db.turnedIn[555])
    f.locale = "deDE"
    command("555")
    assert(f.captures[2]:find("abgeschlossen"))
    f.flags[555] = false
    f:fire("SKILL_LINES_CHANGED")
    local prior = ledger.Lookup(555)
    assert(prior.ever and prior.current == "unknown" and prior.lifetime == "completed")
    f:fire("PLAYER_LOGOUT")
    local _, back, _, reloaded = fixture(suffix, db)
    back:login()
    assert(reloaded.Lookup(555).ever)
    back.guid = "private-other"
    assert(not reloaded.Lookup(555).ever)
    local blocked, bad = fixture(suffix, { version = 2, owner = f.guid, bank = {}, turnedIn = {}, completedAt = true })
    bad:login()
    assert(blocked.Read("identity").storage == "invalid" and not ledger.Lookup(-1))
end

local function bulk(suffix, path)
    local c, f = fixture(suffix)
    f:login()
    local expected = {}
    for row in io.lines(path) do
        local key = assert(tonumber(row:match("^(%d+)")))
        f.history[#f.history + 1], expected[key] = key, true
    end
    assert(#f.history == 6197)
    local history = c.Read("history")
    f.combat = true
    local _, deferred = history.Next()
    assert(deferred == "deferred")
    f.combat = false
    local page, count, pages, reason = history.ids, 0, 0
    while page do
        assert(#page <= 64)
        pages = pages + 1
        for _, key in ipairs(page) do
            assert(expected[key])
            expected[key], count = nil, count + 1
        end
        page, reason = history.Next()
    end
    assert(not next(expected) and count == 6197 and pages == 97 and reason == "end" and f.reads == 1)
    local first = c.Read("quest", f.history[1])
    for i = 2, 129 do f:fire("QUEST_WATCH_UPDATE", f.history[i]) end
    assert(c.Current(first))
    f:fire("QUEST_WATCH_UPDATE", f.history[130])
    assert(not c.Current(first) and f.reads == 2)
    print("PASS: 6,197 simulated history IDs, 97 bounded pages, 129-key invalidation fallback")
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    fresh(suffix)
    middle(suffix)
    professions(suffix)
    endgame(suffix)
    relog(suffix)
    migration(suffix)
    eligibility(suffix)
    if arg[2] then bulk(suffix, arg[2]) end
end
print("PASS: character reads, fresh/mid/endgame, event deltas, profession swap, bank, relog and migrations (mock)")

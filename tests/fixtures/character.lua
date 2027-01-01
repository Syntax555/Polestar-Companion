-- Packaged Lua 5.1 simulation. Quest IDs come from the Phase 05 ledger.
-- Counts, identities, professions, objective progress and dates are synthetic.
local addon, folder = "PolestarCompanion", arg[1] .. "/"
local function constant(v) return function() return v end end

local function fixture(suffix, db, guid, declined)
    local f = { guid = guid or "private-player", build = "70790", now = 1800000000, events = {},
        level = 1, skillID = 164, skillRank = 0, bags = 0, total = 0, visible = true, reads = 0,
        connected = true, dead = false, pvp = false,
        history = {}, log = {}, captures = {}, flags = {}, objectives = {}, bankReads = 0 }
    local env = {
        assert = assert, error = error, pcall = pcall, ipairs = ipairs, next = next, pairs = pairs, select = select,
        math = math, table = table, type = type, getmetatable = getmetatable, tonumber = tonumber, SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(),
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
        UnitIsConnected = function(unit) assert(unit == "player") return f.connected end,
        UnitIsDeadOrGhost = function(unit) assert(unit == "player") return f.dead end,
        UnitIsPVP = function(unit) assert(unit == "player") return f.pvp end,
        GetMoney = constant(0),
        GetServerTime = function() return f.now end,
        IsLoggedIn = function() return f.online == true end,
        CreateFrame = function(kind) assert(kind == "Frame" and not f.created) f.created = true return f end,
        PolestarCompanionCharDB = db,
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
    assert(ns.Character.Read("identity").reason == "offline" and env.PolestarCompanionCharDB == db)
    return ns.Character, f, env, ns.Ledger, ns
end

return fixture

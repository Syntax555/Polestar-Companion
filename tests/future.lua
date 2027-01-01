-- IDs and quantities replayed separately against the released pack.
-- The client, inventory, rank, gates and hook dispatch here are simulated.
local fixture = dofile("tests/fixtures/character.lua")
local function run(suffix)
    local _, f, e, _, ns = fixture(suffix)
    local command = e.SlashCmdList.POLESTARCOMPANIONMATERIALS
    local function review(mode, ids) return assert(ns.Future.Review(mode, ids)) end
    local function output(input, text)
        f.captures = {}
        command(input)
        local result = table.concat(f.captures, "\n")
        assert(result:find(text, 1, true), result)
    end
    local function forbidden() f.automated = true error("unexpected inventory operation") end
    e.DeleteCursorItem, e.SellCursorItem, e.C_Container.UseContainerItem = forbidden, forbidden, forbidden
    f:login()
    local pending = {}
    e.debugprofilestop = function() return 0 end
    e.C_Timer = { After = function(delay, fn) assert(delay == 0) pending[#pending + 1] = fn end }
    output("tips on", "unavailable")
    output("2318", "Index pending")
    for _, bad in ipairs({ "0", "1.5", "-1", "quest", "2147483648", "2318 2318 2318 2318 2318 2318 2318 2318 2318" }) do
        output(bad, "unavailable")
    end
    local meta = { schema = 2, quests = 6197, npcs = 5864, objects = 1231, items = 3146 }
    local function yes() return true end
    local q = { ADDON = "Polestar_QuestDB", _data = { meta = meta }, IsEnabled = yes, IsLoaded = yes,
        F = { TITLE = 1, MIN = 3, RACES = 4, CLASSES = 5, FACTION = 6, START = 7, START_ITEM = 9,
            PRE = 10, EXCL = 11, OBJ = 12, ZONE = 13, SKILL = 15, HOLIDAY = 16, PRE_ALL = 17,
            RACE_HIGH = 18, ITEMS = 19, LIMIT = 20, DONE_BY = 21 } }
    local reverse = { [2318] = { 769, 768 }, [2320] = { 769 }, [271882] = { 96018 } }
    local records = { [768] = { "a", [12] = { 2, 2318, 12 }, [15] = 393 },
        [769] = { "b", [12] = { 2, 2318, 4, 2, 2320, 4 }, [15] = 165 },
        [96018] = { "c", [19] = 271882 } }
    function q.ItemQuests(id) return reverse[id] end
    function q.QuestRecord(id) return records[id] end
    local function objective(id, count) return { type = "item", id = id, count = count } end
    local function spend() return { type = "event", useItem = 271882, reagent = { item = 255667, count = 4 } } end
    local quests = { [768] = { objective(2318, 12) }, [769] = { objective(2318, 4), objective(2320, 4) },
        [96018] = { objective(255662, 1), spend(), spend() } }
    local codex = { IsLoaded = yes, Meta = function()
        return { schema = 1, build = "1.60.1.70888", builtAt = "2026-12-21T10:01:28.000Z",
            counts = { quest = 6197 }, localExtras = false }
    end }
    function codex.Quest(id)
        return { id = id, objectives = quests[id], start = {}, ["end"] = {}, skill = records[id][15], skillRank = 1 }
    end
    function codex.Item(id)
        local s = {}
        if id == 2318 then s[1] = { type = "craft", spell = 2881, skillLine = 165, skill = 1 }
        elseif id == 2320 then s[1] = { type = "vendor", npc = 66 } end
        return { id = id, sources = s }
    end
    local draw, calls = nil, 0
    e.Polestar = { API = { version = 1 }, version = "0.5.1", QuestDB = q, Codex = codex, Hooks = {
        AddLine = function(tip, line) tip.line = line end,
        ItemLines = function(owner, fn) assert(owner == ns) calls, draw = calls + 1, fn return true end } }
    e.C_AddOns = dofile("tests/fixtures/loader.lua")({
        IsAddOnLoaded = function() return true, true end, GetAddOnMetadata = function() return "0.5.1" end })
    e.C_SkillInfo = { GetSkillLineInfoByID = function(id)
        return { skillID = id, rank = id ~= 165 and 50 or f.skillRank, maxRank = 300, isHeader = false }
    end }
    e.C_SpellBook, e.C_TradeSkillUI = { IsSpellKnown = yes }, { IsRecipeProfessionLearned = yes }
    e.C_Container.GetContainerNumFreeSlots = function(bag)
        if bag == 0 then return f.free, 0 end
        return 12, 32
    end
    f.free, f.skillRank, f.bags, f.total = 1, 50, 5, 9
    local function leather() return review("item", { 2318 }).items[2318] end
    local r = leather()
    assert(r.total == 16 and r.spent == 0 and r.bagGap == 11 and not r.short and r.advice == "tight")
    assert(r.options[1].gate == "learned" and reverse[2318][1] == 769 and r.links[1].quest == 768)
    local report = review("quest", { 769, 768, 769 })
    assert(#report.order == 2 and report.items[2318].total == 16 and report.items[2320].total == 4)
    assert(report.items[2320].short == 0 and report.items[2320].options[1].id == 66)
    assert(review("item", { 271882 }).items[271882].total == 0)
    report = review("quest", { 96018 })
    assert(report.items[255667].spent == 8 and report.items[255667].total == 8 and report.items[271882].total == 0)
    f.active, f.ready = 96018, false
    local function event(done) return { type = "event", finished = done, numFulfilled = done and 1 or 0, numRequired = 1 } end
    f.objectives = { event(true), event(true), event(false) }
    assert(review("quest", { 96018 }).items[255667].spent == 4)
    f.active = nil
    f:fire("BANKFRAME_OPENED")
    assert(leather().bank == 4 and not leather().short)
    e.C_Bank.CanUseBank = yes
    assert(leather().short == 7)
    f:fire("BANKFRAME_CLOSED")
    r = leather()
    assert(not r.bank and r.stale == 4 and not r.short and r.bagGap == 11)
    assert(not draw)
    local clock = 0
    e.debugprofilestop = function() clock = clock + 1 return clock end
    f.captures = {}
    command("2318")
    assert(#pending == 1 and #f.captures == 0)
    f:fire("BAG_UPDATE_DELAYED")
    table.remove(pending, 1)()
    assert(#pending == 0 and #f.captures == 1 and f.captures[1]:find("unavailable"))
    local function latest()
        local ticks = 0
        while #pending > 0 do
            ticks = ticks + 1
            assert(ticks <= 8 and #pending == 1)
            table.remove(pending, 1)()
        end
        local shown = table.concat(f.captures)
        assert(shown:find("Item 2320") and not shown:find("Item 2318") and not shown:find("unavailable"))
    end
    f.captures = {}
    for i = 1, 1000 do
        command(i == 1000 and "2320" or "2318")
        assert(#pending == 1 and #f.captures == 0)
    end
    latest()

    local diag = e.SlashCmdList.POLESTARCOMPANIONDIAG
    command("2318")
    diag("disable")
    local before, lines = clock, #f.captures
    table.remove(pending, 1)()
    assert(#pending == 0 and clock == before and #f.captures == lines)
    diag("enable")

    -- A wake surviving isolation cannot consume work started after re-enabling.
    command("2318")
    diag("disable")
    diag("enable")
    f.captures = {}
    command("2320")
    local stale = table.remove(pending, 1)
    before = clock
    stale()
    stale()
    assert(#pending == 1 and clock == before)
    latest()

    local after, rejected = e.C_Timer.After
    e.C_Timer.After = function(_, fn) rejected = fn error("timer refused") end
    output("2318", "unavailable")
    e.C_Timer.After = after
    f.captures = {}
    command("2320")
    before = clock
    rejected()
    assert(#pending == 1 and clock == before)
    latest()

    -- A host lookup can replace the request before the outer slice returns.
    e.debugprofilestop = function() return 0 end
    local lookup = q.ItemQuests
    q.ItemQuests = function(id)
        q.ItemQuests = lookup
        command("2320")
        return lookup(id)
    end
    f.captures = {}
    command("2318")
    latest()
    f.combat = true
    output("2318", "unavailable")
    f.combat = false
    output("tips on", "Tooltips on")
    output("tips on", "Tooltips on")
    output("2318 2318", "4 last seen")
    local tip = {}
    draw(tip, nil, 2320)
    assert(not tip.line and calls == 1)
    draw(tip, nil, 2318)
    assert(tip.line:find("Polestar Companion • ", 1, true) == 1)
    assert(tip.line:find("forecast 16", 1, true))
    f.skillRank = 0
    f:fire("SKILL_LINES_CHANGED")
    draw(tip, nil, 2318)
    assert(tip.line:find("Refresh"))
    r = leather()
    assert(r.total == 12 and r.conditional == 4 and r.options[1].gate == "blocked" and r.advice == "scarce")
    assert(review("item", { 2320 }).items[2320].options[1].id == 66)
    f.skillRank = nil
    r = leather()
    assert(r.options[1].gate == "uncertain" and r.conditional == 4)
    f.skillRank = 0
    f.flags[768] = true
    f:fire("QUEST_LOG_UPDATE")
    assert(leather().total == 0)
    f.flags[768], f.skillRank, f.free = false, 50, 8
    f:fire("SKILL_LINES_CHANGED")
    r = leather()
    assert(r.total == 4 and r.links[1].state == "credited" and r.advice == "keep")
    f.locale = "deDE"
    output("2318", "Bedarf 4")
    output("tips off", "aus")
    assert(not draw and calls == 2)
    f.bags = "secret"
    assert(not leather().short and not leather().bags)
    f.bags = 5
    records[769][12][3] = nil
    assert(leather().unknown and not leather().short)
    reverse[2318] = { 768, 768 }
    assert(leather().pending)
    reverse[2318] = { 769 }
    e.C_Item.GetItemCount = function() f:fire("BAG_UPDATE_DELAYED") return 3 end
    assert(not ns.Future.Review("item", { 2318 }))
    assert(not f.automated)
end
run("")
run("_Camelot")
print("PASS: shared stock, credit, stale bank, profession changes, reagent spending and opt-in tooltips")

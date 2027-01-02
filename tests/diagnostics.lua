-- Failure injection under both packaged manifests. Character state, host
-- failures, times and UI methods are simulated. No live report is sent.
local fixture = dofile("tests/fixtures/character.lua")
local function yes() return true end
local function fail() error("private-player 987654321 |Hitem:733|h") end
local function has(s, expected)
    assert(s:find(expected, 1, true), expected .. " missing in " .. s)
end

local function setup(suffix, db, declined)
    local c, f, e, _, ns = fixture(suffix, db, nil, declined)
    local cmd = assert(e.SlashCmdList.POLESTARCOMPANIONDIAG)
    assert(e.SLASH_POLESTARCOMPANIONDIAG1 == "/pcdiag")
    local function run(arg)
        f.captures = {}
        cmd(arg or "")
        local output = table.concat(f.captures, "\n")
        assert(not output:find("987654321") and not output:find("|") and #output < 1400)
        return output
    end
    f:login()
    return c, f, e, ns, run
end

local function failures(suffix)
    local c, f, e, ns, run = setup(suffix, nil, "BAG_UPDATE_DELAYED")
    local initial = run()
    has(initial, "phase=37B")
    has(initial, "alpha=blocked field=no")
    has(initial, "client=match")
    has(initial, "events=partial")
    has(initial, "QuestDB=missing Codex=missing")
    has(initial, "lastReview=notRun reason=none scheduler=stopped")
    has(initial, "pinnedGap=396/6593")
    has(initial, "registration")
    has(run("private-player"), "/pcdiag")
    assert(c.Stamp())
    f.build = "70791"
    has(run(), "client=different build=70791 interface=16001")
    f.build = "secret"
    has(run(), "client=unknown build=? interface=?")
    e.GetBuildInfo, e.GetLocale = fail, fail
    e.Polestar = setmetatable({}, { __index = fail })
    has(run(), "guideV1=unknown estimateV1=unknown")
    e.Polestar = { API = { version = 2 }, version = "private-player", Codex = {}, QuestDB = {},
        Nav = { API = { version = 1 } } }
    has(run(), "guideV1=unsupported estimateV1=incomplete")
    has(run(), "QuestDB=incompatible Codex=incompatible")
    local real = ns.Scheduler.Status
    ns.Scheduler.Status = function() return { refusal = "private-player", state = "private", count = 0/0 } end
    ns.Diagnostics.Decision("private", "private")
    has(run(), "lastReview=unknown reason=unknown scheduler=unknown refusal=unknown")
    ns.Scheduler.Status = fail
    has(run(), "scheduler=unknown")
    ns.Scheduler.Status = real
    assert(f.reads == 0 and f.bankReads == 0)
end

local function readers(suffix)
    local c, f, e, ns, run = setup(suffix)
    local q = { ADDON = "Polestar_QuestDB", IsEnabled = yes, IsLoaded = yes, QuestRecord = fail,
        F = { TITLE = 1, PRE = 10, PRE_ALL = 17, EXCL = 11, DONE_BY = 21 },
        _data = { meta = { schema = 2, quests = 6197, npcs = 5864, objects = 1231, items = 3146 } } }
    local codex = { IsLoaded = yes, Quest = fail, Meta = function()
        return { schema = 1, build = "1.60.1.70888", builtAt = "2026-12-21T10:01:28.000Z",
            counts = { quest = 6197 }, localExtras = false }
    end }
    local touched = 0
    local function forbidden() touched = touched + 1 fail() end
    q.QuestIds, q.ItemQuests, q.Load, codex.Load = forbidden, forbidden, forbidden, forbidden
    e.C_AddOns = dofile("tests/fixtures/loader.lua")({
        IsAddOnLoaded = function() return true, true end, GetAddOnMetadata = function() return "0.5.1" end })
    e.Polestar = { API = { version = 1 }, QuestDB = q, version = "0.5.1", Codex = codex }
    local access = ns.QuestData
    has(run(), "QuestDB=ready Codex=ready")
    has(run(), "catalog=yes itemIndex=no tips=no sources=no")
    assert(not access.Lookup(555))
    q.QuestRecord = function() return nil end
    assert(not access.Lookup(2955))
    has(run(), "lookupMiss=1 lookupError=1")
    e.Polestar.Names = { Ready = function() return false end }
    has(run(), "Codex=loading")
    e.Polestar.Names = nil
    codex.IsLoaded = function() return false end
    has(run(), "Codex=unloaded")
    codex.IsLoaded = yes
    q.FollowUpsReady = yes
    has(run(), "QuestDB=incompatible")
    q.FollowUpsReady = nil
    local serial = c.Stamp()
    has(run("disable"), "readers and material tips off")
    assert(c.Stamp() ~= serial)
    q.IsLoaded, codex.IsLoaded = forbidden, forbidden
    has(run(), "QuestDB=disabled Codex=disabled")
    assert(not ns.CodexGates(555) and not ns.CodexSource() and not access.Lookup(555))
    assert(not access.ItemLinks(2318) and not ns.CodexNeeds(768))
    assert(ns.Character.Current(c.Read("money")) and ns.Scheduler.Status().state == "stopped")
    q.IsLoaded, codex.IsLoaded = yes, yes
    has(run("enable"), "Readers enabled")
    has(run(), "QuestDB=ready Codex=ready")
    assert(touched == 0 and f.reads == 0 and f.bankReads == 0)
end

local function recovery(suffix)
    local owner, at = "private-player", 1700000000
    local original = { owner = owner, version = 2, turnedIn = { [27] = at }, completedAt = { [90] = at },
        bank = { [733] = { at = at, count = 4 }, [2318] = { at = at, count = -1 } } }
    local c, f, e, ns, run = setup(suffix, original)
    has(run(), "storage=invalid")
    has(run(), "/pcdiag repair")
    assert(e.PolestarCompanionCharDB == original and c.Read("bank", 733).state == "unknown")
    f.combat = true
    has(run("repair"), "skipped")
    assert(e.PolestarCompanionCharDB == original)
    f.combat = false
    f.build = "70791"
    has(run("repair"), "skipped")
    assert(e.PolestarCompanionCharDB == original)
    f.build = "70790"
    local swapped = { owner = owner, version = 2, bank = {}, turnedIn = {} }
    e.PolestarCompanionCharDB = swapped
    has(run("repair"), "skipped")
    assert(e.PolestarCompanionCharDB == swapped)
    e.PolestarCompanionCharDB = original
    local before = c.Stamp()
    has(run("repair"), "Storage repaired")
    local db = e.PolestarCompanionCharDB
    assert(before ~= c.Stamp() and db ~= original and db.bank[733].count == 4 and not db.bank[2318])
    assert(original.bank[2318].count == -1 and ns.Ledger.Lookup(27).ever and ns.Ledger.Lookup(90).ever)
    has(run(), "storage=ready settings=ready")
    has(run("repair"), "skipped")
    db.settings.budget = -1
    f:fire("PLAYER_ENTERING_WORLD")
    has(run(), "/pcsettings reset")
    e.SlashCmdList.POLESTARCOMPANIONSETTINGS("reset")
    has(run(), "settings=ready")
    assert(db.bank[733].count == 4 and db.turnedIn[27] == at)
    db.completedAt = false
    f:fire("PLAYER_ENTERING_WORLD")
    has(run("repair"), "Storage repaired")
    assert(ns.Ledger.Lookup(27).ever and not ns.Ledger.Lookup(90).ever)
    local legacy = { version = 1, owner = owner, bankAt = at, bank = { [733] = 4, [2318] = -1 } }
    local _, _, migrated, _, fix = setup(suffix, legacy)
    has(fix("repair"), "Storage repaired")
    assert(migrated.PolestarCompanionCharDB.version == 2 and migrated.PolestarCompanionCharDB.bank[733].count == 4)
    local oversized = { owner = owner, version = 2, turnedIn = {}, bank = {} }
    for i = 1, 129 do oversized.bank[i] = { at = at, count = 1 } end
    for _, old in ipairs({ "private", oversized, { owner = "private-alt", version = 2 }, { owner = owner, version = 3 },
        { owner = owner, version = 2, bank = false, settings = { version = 2 } },
        { owner = owner, version = 1, bank = {}, extra = true } }) do
        local _, _, env, _, check = setup(suffix, old)
        has(check("repair"), "skipped")
        assert(env.PolestarCompanionCharDB == old)
    end
    local _, swappedPlayer, env, _, attempt = setup(suffix, original)
    swappedPlayer.guid = "private-alt"
    has(attempt("repair"), "skipped")
    assert(env.PolestarCompanionCharDB == original)
end

local function perf(suffix)
    local _, _, e, ns, run = setup(suffix)
    local p = assert(ns.Planner.New(1, function() return { complete = true } end, function(kind)
        if kind == "flags" then return { active = false, completed = false, repeatable = false, sessionDisabled = false } end
    end))
    assert(not p:Review())
    has(run(), "lastReview=refused reason=coverage")
    assert(p:Refresh(298, { current = true, safe = false }))
    assert(p:Review().state == "held")
    has(run(), "lastReview=held reason=noCandidate")
    assert(p:Explain(298).reason == "safety")
    has(run(), "lastExplain=safety")
    ns.Diagnostics.Explained("held/987654321")
    has(run(), "lastExplain=held ")
    assert(p:Refresh(298, { current = true, feasible = true, safe = true, urgent = true, region = 0, zone = 1432,
        area = 1105, cost = { travel = 1, combat = 0, waiting = 0, group = 0, revisit = 0 } }))
    assert(p:Review().selected.quest == 298)
    has(run(), "lastReview=feasible reason=protect")
    local frame, clock = {}, 0
    function frame:SetScript(name, fn) self[name] = fn end
    frame.RegisterEvent, frame.UnregisterAllEvents = yes, yes
    e.CreateFrame = function() return frame end
    e.debugprofilestop = function() return clock end
    local s = ns.Scheduler
    assert(s.Start(function() clock = clock + 1.25 return true end))
    s.Invalidate("quest", 298)
    frame.OnUpdate()
    has(run(), "steps=1 slices=1 peakMs=1.250 over=1")
    s.Stop()
    assert(s.Start(fail))
    s.Invalidate("log")
    frame.OnUpdate()
    has(run(), "scheduler=workerError")
    s.Stop()
    assert(s.Start(function(_, draft) draft.action = { kind = "private" } return true end))
    s.Invalidate("log")
    frame.OnUpdate()
    has(run(), "scheduler=invalidAction refusal=shape")
    -- An interrupted draft must stay stopped until an explicit re-enable.
    s.Stop()
    assert(s.Start(function() clock = clock + 1 return false end))
    s.Invalidate("quest", 298)
    local stale = assert(frame.OnUpdate)
    stale()
    run(" disable ")
    stale()
    assert(s.Status().state == "stopped" and not frame.OnUpdate and not frame.OnEvent)
    assert(not s.Start(yes) and not s.Resume() and not s.Plan())
    run(" enable ")
    assert(s.Start(yes))
    s.Invalidate("quest", 298)
    stale()
    assert(not s.Plan())
    frame.OnUpdate()
    assert(s.Plan())
    s.Stop()
    e.debugprofilestop = fail
    assert(not ns.Diagnostics.Measure("materials", fail))
    has(run(), "materials slices=1 peakMs=? over=0 errors=1")
    e.debugprofilestop = function() return 0/0 end
    assert(ns.Diagnostics.Measure("dashboard", yes))
    has(run(), "dashboard slices=1 peakMs=?")
end

local function copy(suffix)
    local _, f, e, ns, run = setup(suffix)
    e.CreateFrame = fail
    local fallback = run(" export ")
    has(fallback, "Copy window unavailable")
    has(fallback, "expected result and actual result")
    local ui = dofile("tests/fixtures/dashboard.lua")(e)
    local create, focused, selected = e.CreateFrame
    e.GameFontHighlight = {}
    e.CreateFrame = function(kind, name, parent, template)
        local w = create(kind, name, parent, kind == "EditBox" and "InputBoxTemplate" or template)
        if kind == "EditBox" then
            function w.SetFontObject(_, font) assert(font == e.GameFontHighlight) end
            function w.SetMultiLine(_, value) assert(value) end
            function w.SetFocus() focused = true end
            function w:HighlightText() selected = self.text end
        end
        return w
    end
    local reads = 0
    local function private() reads = reads + 1 fail() end
    e.GetMoney, e.UnitGUID, e.UnitName, e.C_QuestLog.GetAllCompletedQuestIDs = private, private, private, private
    e.C_Item.GetItemCount, e.SendChatMessage = private, private
    e.PolestarCompanionCharDB.settings.budget = 987654321
    assert(run("export") == "" and focused and ui.frame.visible and selected == ui.find.text)
    assert(fallback:sub(#fallback - #selected + 1) == selected)
    assert(#selected < 1200 and not selected:find("private") and not selected:find("987654321"))
    has(selected, "Polestar Companion 0.22.0-dev  report=1  phase=37B")
    has(selected, "QuestDB=missing Codex=missing")
    if arg[2] == "--sample" and suffix == "" then print(selected) end
    local original, made = selected, ui.made
    ui.find:SetText("private")
    ui.find.scripts.OnTextChanged(ui.find, true)
    assert(ui.find.text == original)
    ui.find.scripts.OnEscapePressed()
    assert(not ui.frame.visible)
    assert(run("export") == "" and selected == original and ui.made == made)
    f.combat = true
    assert(run("export") == fallback and not ui.frame.visible)
    f.build, f.combat = "70791", false
    has(run("export"), "client=different")
    assert(not ui.frame.visible)
    f.build, f.locale = "70790", "deDE"
    has(run(), "Sprachpaketen")
    assert(reads == 0 and f.reads == 0 and ns.Scheduler.Status().state == "stopped")
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    failures(suffix)
    readers(suffix)
    recovery(suffix)
    perf(suffix)
    copy(suffix)
end
print("PASS: fault injection, safe reader fallback, repair boundaries, reasons, timing and sanitized copy export")

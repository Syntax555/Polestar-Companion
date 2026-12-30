-- Packaged per-character settings. Source IDs follow the planner, ledger and
-- guide replays. All player state, classifications and prices are synthetic.
local fixture = dofile("tests/fixtures/character.lua")
local function setup(suffix, db, owner, locale)
    local c, f, e, _, ns = fixture(suffix, db, owner)
    f.locale = locale or "enUS"
    assert(e.SLASH_POLESTARCOMPLETIONISTSETTINGS1 == "/pcsettings")
    local function run(input, expected)
        local before = #f.captures
        e.SlashCmdList.POLESTARCOMPLETIONISTSETTINGS(input)
        local result = table.concat(f.captures, "\n", before + 1)
        if expected then assert(result:find(expected, 1, true), result .. " missing " .. expected) end
        return result
    end
    run("ah on", locale == "deDE" and "fehlen" or "unavailable")
    assert(e.PolestarCompletionistCharDB == db)
    f:login()
    return ns, run, e.PolestarCompletionistCharDB, f, e, c
end

local function behavior(suffix)
    local ns, run, db, f, e, c = setup(suffix)
    local s = ns.Settings
    run("", "Auction House off")
    run("help", "destination")
    assert(s.Hold({ ah = true }) == "auctionDisabled")
    assert(db.version == 2 and db.settings.version == 1 and not s.Get("ah") and s.Cap(300) == 300)
    f.locale = "deDE"
    run("budget 120", "120 Kupfer")
    run("ah on", "Auktionshaus an")
    run("pvp defer", "PvP zurückgestellt")
    run("group defer", "Gruppe zurückgestellt")
    run("scope 1429", "Bereich Karte 1429")
    run("stability steady", "Routenstabilität stabil")
    run("performance low", "Leistung niedrig")
    run("destination 1429 0,3 0.8", "/pcguide destination")
    local point = s.Get("destination")
    assert(point.map == 1429 and point.x == 0.3 and point.y == 0.8)
    point.x = 1
    assert(s.Get("destination").x == 0.3 and db.settings.destination.x == 0.3)
    assert(s.Get("scope") == 1429 and s.Get("budget") == 120 and s.Cap(130) == 120 and s.Cap(119) == 119)
    assert(s.Hold({ zone = 1429, copper = 0 }) == "pvpDeferred")
    assert(s.Hold({ zone = 1429, pvp = false, copper = 0 }) == "groupDeferred")
    assert(s.Hold({ zone = 1429, group = false, pvp = false }) == "budget")
    assert(s.Keep(45, 100, 50) and not s.Keep(60, 100, 50))
    local serial, config = c.Stamp(), db.settings
    for _, bad in ipairs({ "budget", "budget -1", "budget 1.5", "budget 2147483648", "budget 1e4", "budget 0x20",
            "ah yes", "ah 1", "ah on extra", "scope 0", "scope Elwynn", "scope 2147483648", "group off",
            "pvp on", "stability NaN", "performance fast", "destination", "destination 1429 1.1 0",
            "destination 0 0 0", "destination 1429 0..5 1", "destination 1429 0,1.1 0", "destination 1429 0",
            "destination 1429 0 0 extra", "reset all", "version 2", "owner alt", "show extra", {}, false,
            "ah on" .. (" "):rep(128), "|Hitem:733|h" }) do
        run(bad, "Ungültige")
        assert(config == db.settings and c.Stamp() == serial and s.Get("ah"))
    end
    f.locale = "frFR"
    run("show", "Auction House on")
    e.GetLocale = function() error("private") end
    run("scope 0", "Invalid setting")
    f:fire("PLAYER_LOGOUT")
    run("reset", "unavailable")
    assert(not s.Get("ah") and not s.Get("destination") and db.settings == config)

    local other, _, alt = setup(suffix, nil, "private-second")
    assert(alt ~= db and other.Settings.Get("scope") == "world" and not other.Settings.Get("ah"))
    local loaded, edit, saved = setup(suffix, db, nil, "deDE")
    assert(saved == db and loaded.Settings.Get("destination").map == 1429)
    edit("show", "120 Kupfer")
    edit("destination clear", "Ziel keins")
    edit("ah off", "Auktionshaus aus")
    edit("scope world", "Bereich Welt")
    edit("budget 0", "0 Kupfer")
    assert(loaded.Settings.Cap(40) == 0)
    edit("budget wallet", "verfügbares Geld")
    edit("stability flexible", "flexibel")
    assert(not loaded.Settings.Keep(10, 100, 10))
    edit("reset", "zurückgesetzt")
    assert(loaded.Settings.Get("performance") == "normal" and not loaded.Settings.Get("destination"))
end

local function migration(suffix)
    local old = { version = 1, owner = "private-player", bankAt = 1700000000, bank = { [733] = 4 } }
    local _, _, migrated = setup(suffix, old)
    assert(migrated ~= old and not old.settings and migrated.settings.version == 1 and migrated.bank[733].count == 4)
    local db = { version = 2, owner = old.owner, bank = migrated.bank, turnedIn = { [27] = old.bankAt },
        completedAt = { [90] = old.bankAt } }
    local ns, run = setup(suffix, db)
    run("ah on")
    run("reset", "history")
    assert(ns.Ledger.Lookup(27).ever and ns.Ledger.Lookup(90).ever and db.bank == migrated.bank)
    local function corrupt()
        local before = db.settings
        local bad, edit = setup(suffix, db)
        edit("ah on", "Invalid saved")
        assert(db.settings == before and not bad.Settings.Get("ah") and bad.Settings.Cap(1) == 0)
        edit("reset", "history")
        assert(db.settings ~= before and db.settings.ah == false and db.turnedIn[27] == old.bankAt)
    end
    db.settings = false
    corrupt()
    for _, field in ipairs({ "budget", "ah", "scope", "group", "pvp", "performance", "stability", "extra" }) do
        db.settings.ah = true
        db.settings[field] = 0 / 0
        corrupt()
    end
    db.settings.destination = { kind = "travel", map = 1429, x = math.huge, y = 0.8 }
    corrupt()
    db.settings.destination = { kind = "wait", seconds = 5 }
    corrupt()
    db.settings.version = 2
    local _, future = setup(suffix, db)
    future("reset", "Unsupported")
    assert(db.settings.version == 2)
    local _, wrong = setup(suffix, db, "private-different")
    wrong("reset", "unavailable")
    local _, change, _, f = setup(suffix)
    f.guid = "private-changed"
    change("ah on", "unavailable")
end

local function policies(suffix)
    local ns, run, _, _, e = setup(suffix)
    local rules = { [2041] = { complete = true, closedBy = { 2040 } }, [2040] = { complete = true }, [298] = { complete = true } }
    local function observe(kind)
        if kind == "flags" then return { active = false, completed = false, repeatable = false } end
    end
    local function build()
        local p = ns.Planner.New(3, function(q) return rules[q] end, observe)
        for _, q in ipairs({ 2040, 2041, 298 }) do
            local row = p:Refresh(q, { current = true, safe = true, feasible = true, pvp = q == 2041, group = q == 298,
                region = 0, zone = q == 298 and 1432 or 1453, area = 1, copper = 10,
                cost = { travel = 1, combat = 0, waiting = 0, group = 0, revisit = 0 } })
            assert(row.lifetime == "potential")
        end
        return p
    end
    local p = build()
    local first = p:Review()
    assert(first.available == 2)
    run("pvp defer")
    assert(not p:Acknowledge(first) and not p:Review() and not p:Refresh(298))
    p = build()
    assert(p:Review().selected.quest == 298 and p:Explain(2041).reason == "pvpDeferred")
    assert(p:Explain(2040).risk == 2041)
    run("group defer")
    p = build()
    assert(p:Review().held == 3 and p:Explain(298).reason == "groupDeferred")
    assert(p:Explain(298).lifetime == "potential" and p:Explain(2041).lifetime == "potential")
    run("pvp allow")
    run("group allow")
    run("scope 1432")
    p = build()
    assert(p:Review().selected.quest == 298 and p:Explain(2041).reason == "scope" and p:Explain(2040).risk == 2041)
    run("budget 9")
    assert(build():Review().held == 3)
    run("reset")
    assert(build():Review().available == 2)
    -- Low mode bounds a real scheduler slice. A preference edit cancels it
    -- and requires explicit reconciliation without spinning up another worker.
    local frame = {}
    function frame:SetScript(name, fn) self[name] = fn end
    function frame.RegisterEvent() return true end
    function frame.UnregisterAllEvents() end
    e.CreateFrame = function() return frame end
    e.debugprofilestop = function() return 0 end
    local scheduler, count = ns.Scheduler, 0
    run("performance low")
    assert(scheduler.Status().state == "stopped")
    assert(scheduler.Start(function(changes)
        if changes.settings then assert(changes.reconcile) return "reconciled" end
        count = count + 1
        return false
    end))
    scheduler.Invalidate("log")
    frame:OnUpdate()
    assert(count == 16 and ns.Settings.Limits() == 0.35)
    local obsolete = frame.OnUpdate
    run("performance normal")
    obsolete()
    assert(count == 16 and ns.Settings.Limits() == 0.75)
    frame:OnUpdate()
    assert(scheduler.Plan() and not frame.OnUpdate)
    scheduler.Stop()
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    behavior(suffix)
    migration(suffix)
    policies(suffix)
end
print("PASS: localized settings, owner isolation, migration, reset, invalid data, lifetime safeguards and performance controls")

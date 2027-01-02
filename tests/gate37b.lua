-- Simulated drift after an initially valid mount. Never inspect real saves.
local fixture = dofile("tests/fixtures/character.lua")
local function prior()
    return { version = 2, owner = "private-player", bank = { [734] = { at = 1700000000, count = 4 } },
        completedAt = { [90] = 1700000000 }, turnedIn = { [27] = 1700000000 } }
end

local function drift(suffix, change)
    local db = prior()
    local c, f, e, _, ns = fixture(suffix, db)
    f:login()
    f:fire("BANKFRAME_OPENED")
    f.flags[7], f.total = true, 5
    local money = c.Read("money")
    local draft, revision = ns.Settings.Draft()
    draft.ah = true
    local settings, bank, flags, turns = db.settings, db.bank, db.completedAt, db.turnedIn
    assert(c.Current(money) and c.Session())
    change(f, e, db)
    local destination = db.settings
    f:fire("QUEST_TURNED_IN", 7)
    c.Read("flags", 7)
    c.Read("quest", 7)
    c.Read("bank", 733)
    assert(not c.SaveSettings(draft, revision) and not c.Session() and not c.Current(money))
    assert(not c.Repair() and not settings.ah and db.settings == destination)
    assert(not flags[7] and not turns[7] and not bank[733])
    assert(flags[90] == 1700000000 and turns[27] == 1700000000 and bank[734].count == 4)
    for _, root in ipairs({ db, e.PolestarCompanionCharDB }) do
        assert(not root.bank[733] and not root.completedAt[7] and not root.turnedIn[7])
    end
end

local function during(suffix)
    local db = prior()
    local c, f, e = fixture(suffix, db)
    f:login()
    e.C_QuestLog.IsQuestFlaggedCompleted = function() f.build = "71619" return true end
    assert(c.Read("flags", 7).reason == "changed" and not db.completedAt[7])
    f.build = "70790"
    f:fire("BANKFRAME_OPENED")
    local other = prior()
    e.C_Item.GetItemCount = function(_, bank)
        if bank then e.PolestarCompanionCharDB = other return 8 end
        return 2
    end
    assert(c.Read("bank", 733).reason == "changed" and not db.bank[733] and not other.bank[733])

    -- During a valid migration, even a same-owner replacement is a different
    -- destination. The initial caller must never overwrite that newer root.
    local v1 = { owner = f.guid, version = 1, bankAt = f.now, bank = { [733] = 3 } }
    local adapter, frame, env = fixture(suffix, v1)
    env.issecretvalue = function(value)
        if value == 733 then env.PolestarCompanionCharDB = other end
        return false
    end
    frame:login()
    assert(env.PolestarCompanionCharDB == other and not other.settings and not adapter.Session())
    assert(v1.bank[733] == 3 and not v1.settings)

    -- A repair must not downgrade a root whose schema changed during validation.
    local invalid = prior()
    invalid.bank[733] = { at = f.now, count = -1 }
    adapter, frame, env = fixture(suffix, invalid)
    frame:login()
    env.issecretvalue = function(value)
        if value == 733 then invalid.version = 3 end
        return false
    end
    assert(not adapter.Repair() and invalid.version == 3 and env.PolestarCompanionCharDB == invalid)

    db = prior()
    adapter, frame, env = fixture(suffix, db)
    frame:login()
    env.GetServerTime = function() frame.guid = "other" return frame.now end
    frame:fire("QUEST_TURNED_IN", 7)
    assert(not db.turnedIn[7] and not adapter.Session())
end

local function mismatch(suffix)
    local db = prior()
    local c, f, e = fixture(suffix, db)
    f.build = "71619" -- public version signal, reference interface is simulated
    f:login()
    f:fire("QUEST_TURNED_IN", 7)
    assert(not c.Session() and c.Read("flags", 7).reason == "build")
    assert(not db.turnedIn[7] and not db.settings and e.PolestarCompanionCharDB == db)
    assert(f.reads == 0)
end

local setup = assert(loadfile("tests/alpha.lua"))("helper")
local function pending(suffix)
    for _, driftSettings in ipairs({
        function(db) db.settings.version = 2 end,
        function(db) db.settings = { version = 1 } end,
        function(db) db.settings.scope = 1426 end,
    }) do
        local d = setup(suffix)
        d.start()
        d.accept()
        d.drain()
        d.progress(10)
        d.drain("delivering")
        driftSettings(d.env.PolestarCompanionCharDB)
        d.drain()
        assert(not d.ns.Character.Session() and not d.status().follow and d.replacements == 1)
    end
    -- A successful level and cost refresh updates the comparison baseline.
    local d = setup(suffix)
    d.start()
    d.accept()
    d.drain()
    d.f.level, d.source.cost = 2, 14
    d.f:fire("PLAYER_LEVEL_UP")
    d.drain()
    for i = 1, 3 do
        d.progress(i)
        d.drain()
        assert(d.status().follow and d.reviews == 3 and d.replacements == 1)
    end
    -- A changed target count in both inputs still invalidates the commitment.
    d.ns.CodexSource().Quest(7).objectives[1].count = 11
    d.f.objectives[1].numRequired = 11
    d.progress(3)
    d.drain()
    assert(not d.status().follow and d.replacements == 1 and not d.credit())

    -- Host calls may reenter the controller while delivery checks ownership.
    for _, restart in ipairs({ false, true }) do
        d = setup(suffix)
        local interrupt = false
        function d.api.Active()
            if interrupt then
                interrupt = false
                if restart then
                    d.ns.Alpha.Stop()
                    assert(d.ns.Alpha.Start())
                else
                    assert(d.ns.Alpha.Pause())
                end
            end
            return false
        end
        d.start()
        d.accept()
        d.drain("delivering")
        interrupt = true
        d.drain()
        assert(not interrupt and d.status().state == (restart and "ready" or "paused"), d.status().state)
        assert(not d.status().follow and not d.frame.OnUpdate)
        assert(d.replacements == (restart and 1 or 0) and d.switches == 1)
    end

    -- Follow needs a refresh if the Start action expired. Refuse an unavailable frame.
    d = setup(suffix)
    d.ui:click("Start")
    d.drain()
    d.f.now = d.f.now + 1
    local set = d.frame.SetScript
    function d.frame:SetScript(key, fn)
        if key == "OnUpdate" and fn then error("unavailable") end
        set(self, key, fn)
    end
    d.ui:click("Follow")
    assert(d.status().state == "held" and not d.status().follow and not d.frame.OnUpdate)
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    pending(suffix)
    for _, change in ipairs({
        function(f) f.build = "71619" end,
        function(f) f.build = "secret" end,
        function(_, e) e.GetBuildInfo = nil end,
        function(_, e) e.C_AddOns.IsAddOnLoaded = function() return false end end,
        function(_, _, db) db.owner = "other" end,
        function(_, _, db) db.version = 3 end,
        function(_, e) e.PolestarCompanionCharDB = prior() end,
        function(_, _, db) db.bank = {} end,
        function(_, _, db) db.completedAt = {} end,
        function(_, _, db) db.turnedIn = {} end,
        function(_, _, db) db.settings = { version = 1 } end,
        function(_, _, db) db.settings.version = 2 end,
        function(_, _, db) db.settings.scope = 1429 end,
    }) do drift(suffix, change) end
    during(suffix)
    mismatch(suffix)
end
print("PASS: both manifests, 71619 refusal, client, loader, save and in-flight observation drift")

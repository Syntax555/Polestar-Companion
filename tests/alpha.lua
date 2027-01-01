-- Packaged session through real controls, event bridge, planner and guide.
-- No injected plans. Only the game, host and explicitly missing proof are doubles.
local fixture = dofile("tests/fixtures/character.lua")
local host = dofile("tests/fixtures/guide.lua")
local inject = dofile("tests/fixtures/alpha.lua")
local attach = assert(loadfile("tests/controls.lua"))("helper")
local normal = "example/guide"
local function cpu() return os.clock() * 1000 end

local function setup(suffix, declined, proof)
    local c, f, env, ledger, ns = fixture(suffix, nil, nil, declined)
    local d = host(f, env, ns)
    local frame = {}
    local created, clock = false, 0
    function env.CreateFrame(kind)
        assert(kind == "Frame" and not created)
        created = true
        return frame
    end
    function frame:SetScript(name, fn)
        assert(name == "OnUpdate" or (name == "OnEvent" and not fn))
        self[name] = fn
    end
    function frame.UnregisterAllEvents() end
    function env.debugprofilestop()
        if not d.force then return cpu() end
        clock = clock + 1
        return clock
    end
    d.map, d.ui = 1429, attach(env)
    env.UnitOnTaxi = function() return false end
    env.GetBindLocation = function() return "Test" end
    env.C_Map = {
        GetBestMapForUnit = function() return d.map end,
        GetPlayerMapPosition = function() return { x = 0.3, y = 0.6 } end,
    }
    env.UnitPosition = function() return 1, 2, 3, 0 end
    env.C_QuestLog.IsQuestDisabledForSession = function() return false end
    env.C_QuestLog.IsComplete = function() return f.ready end
    env.C_GossipInfo = { GetAvailableQuests = function() return { { questID = 7 }, { questID = 183 } } end }
    f.flags[783], f.ready = true, false
    f:login()
    f:fire("GOSSIP_SHOW")
    d.ui:open()
    d.ui:click("Start")
    assert(ns.Alpha.Status().reason == "pending" and not created and not d.listener)
    assert(not ns.Guide.Begin() and d.listener)
    d.select(normal)
    d.source, d.frame, d.status = (proof or inject)(ns, env), frame, ns.Alpha.Status
    local new = ns.Planner.New
    d.plans, d.refresh, d.reviews, d.rows = 0, 0, 0, {}
    function ns.Planner.New(...)
        local since = cpu()
        local p = assert(new(...))
        d.indexCPU = cpu() - since
        local refresh, review = p.Refresh, p.Review
        d.plans = d.plans + 1
        function p:Refresh(q, ...)
            d.rows[q], d.refresh = true, d.refresh + 1
            local before = cpu()
            local row = refresh(self, q, ...)
            d.indexCPU = d.indexCPU + cpu() - before
            return row
        end
        function p:Review(...)
            d.reviews = d.reviews + 1
            local r = assert(review(self, ...))
            assert(r.policy == "completionist" and r.total == 3)
            return r
        end
        return p
    end
    function d.drain(untilState)
        local n = 0
        while frame.OnUpdate and ns.Scheduler.Status().state ~= untilState do
            n = n + 1
            assert(n < 150)
            local phase = ns.Scheduler.Status().state
            local before = cpu()
            frame:OnUpdate()
            if d.sample then d.sample(cpu() - before, phase) end
        end
        assert(d.forbidden == 0)
        if untilState then assert(frame.OnUpdate, d.status().reason) end
        return n
    end
    function d.start()
        d.ui:click("Start")
        assert(d.registrations == 0 and frame.OnUpdate)
        d.drain()
        local status = d.status()
        assert(status.state == "ready" and status.kind == "accept", status.reason)
        assert(status.available == 1 and status.held == 2 and not status.follow)
        assert(d.switches == 1 and d.registrations == 1 and d.plans == 1 and d.refresh == 3)
        assert(d.rows[2955] and ledger.Lookup(2955).bucket == "unknown")
        assert(ledger.Lookup(status.quest).bucket == "unknown") -- no certificate leaked
        d.ui:click("Follow")
        assert(d.status().follow)
    end
    function d.accept()
        f.active, f.quests = 7, 1
        f.log = { { isHeader = false, questID = 7, isHidden = false } }
        f.objectives = { { type = "monster", numFulfilled = 0, numRequired = 10, finished = false } }
        f:fire("GOSSIP_CLOSED")
        f:fire("QUEST_ACCEPTED", 7)
    end
    function d.progress(count)
        f.ready = count == 10
        local obj = f.objectives[1]
        obj.numFulfilled, obj.finished = count, f.ready
        f:fire("QUEST_WATCH_UPDATE", 7)
    end
    function d.credit()
        local flags = c.Read("flags", 7)
        return flags.turnedInAt or flags.completedAt or flags.completed
    end
    return d
end

if ... == "helper" then return setup end

local function journey(suffix)
    local d = setup(suffix)
    local f, ui = d.f, d.ui
    d.start()
    ui:has("Review the offer")
    ui:hide()
    local paints = ui.draws
    d.accept()
    assert(d.replacements == 0 and d.status().stale)
    d.drain()
    assert(d.replacements == 1 and d.status().kind == "kill", d.status().reason)
    assert(d.plans == 1 and d.refresh == 6 and not d.credit())
    local refreshed = d.refresh
    for _, n in ipairs({ 1, 1, 4, 3, 9 }) do
        d.progress(n)
        d.drain()
        assert(d.replacements == 1 and not d.credit() and d.status().follow)
    end
    assert(d.plans == 1 and d.refresh == refreshed and d.reviews == 2)
    d.progress(10)
    d.drain()
    assert(d.status().kind == "turnIn" and d.replacements == 2, d.status().reason)
    assert(d.refresh == refreshed + 1 and not d.credit())
    f.active, f.quests, f.log, f.flags[7] = nil, 0, {}, true
    f:fire("QUEST_TURNED_IN", 7)
    d.drain()
    assert(d.credit() and d.status().state == "held" and d.status().stale)
    assert(ui.draws == paints and d.replacements == 2 and d.switches == 1)
    f.flags[7] = false
    f:fire("QUEST_ACCEPTED", 7)
    assert(d.credit() and not d.frame.OnUpdate)
    ui:open()
    ui:has("Out of date")
    ui:click("Stop")
    ui:click("Return")
    assert(d.active == normal and d.switches == 2 and d.status().state == "off")
    f:fire("GOSSIP_SHOW")
    ui:click("Start")
    d.drain()
    assert(d.status().state == "held" and d.switches == 2 and d.replacements == 2)
end


local function safety(suffix)
    local cases = {
        function(d) d.map = nil end,
        function(d) d.f.flags[783] = false end,
        function(d) d.source.cost = nil end,
        function(d) d.source.access = false end,
        function(d) d.source.lossClear = false end,
        function(d) d.source.reader = false end,
        function(d) d.source.codex = false end,
        function(d) d.source.fail = true end,
        function(d) d.source.ids[2] = nil end,
        function(d) d.source.ids[4] = 7 end,
        function(d) d.host.API.version = 2 end,
        function(d) d.f.build = "70888" end,
        function(d) d.f.quests = 1 end,
        function(d) d.f.combat = true end,
        function(d) d.env.UnitAffectingCombat = function() end end,
        function(d) d.source.during = function() d.ns.Alpha.Stop() end end,
        function(d) d.api.Active = function() d.ns.Alpha.Stop() return false end end,
        function(d) d.source.Certified = function() return false end end,
    }
    for i, change in ipairs(cases) do
        local d = setup(suffix)
        change(d)
        d.ui:click("Start")
        d.drain()
        assert(d.registrations == 0 and d.switches == 0 and not d.status().kind, i)
        assert(d.ns.Scheduler.Status().state == "stopped")
    end
    local d = setup(suffix, "PLAYER_REGEN_DISABLED")
    assert(not d.ns.Alpha.Start() and d.status().reason == "owner")
    -- Same faction, same class, observed alternate arrival before first publication.
    d = setup(suffix)
    d.force = true
    d.ui:click("Start")
    local stale = assert(d.frame.OnUpdate)
    for _ = 1, 5 do stale() end
    d.map = 1426
    d.f:fire("PLAYER_MAP_CHANGED")
    stale()
    assert(d.registrations == 0 and d.frame.OnUpdate ~= stale)
    d.force = false
    d.drain()
    assert(d.status().quest == 183 and d.status().kind == "accept", d.status().reason)
    assert(d.switches == 1 and d.registrations == 1)
    d.f:fire("QUEST_LOG_UPDATE")
    assert(d.status().state == "paused" and not d.frame.OnUpdate) -- no Follow
end

local function save(d)
    local draft, revision = d.ns.Settings.Draft()
    draft.ah = not draft.ah
    assert(d.ns.Character.SaveSettings(draft, revision))
end

local function interruptions(suffix)
    local cases = {
        function(d) d.ui:click("Pause") end,
        function(d) d.ui:click("Stop") end,
        function(d) d.select("lookup/free/log") d.select(normal) end,
        function(d) d.select(nil) end,
        function(d) d.select(d.active) end,
        function(d) d.occupied, d.owner = true, "other" end,
        function(d) d.source.replaced = true end,
        function(d) d.env.Polestar = {} end,
        function(d) d.source.revision = 2 end,
        function(d) d.source.reader = false end,
        function(d) d.source.codex = false end,
        function(d) d.source.Certified = function() return false end end,
        function(d) d.f.flags[783] = false end,
        function(d) d.f.build = "70888" end,
        function(d) d.f.combat = true end,
        function(d) d.f.guid = "new-player" end,
        function(d) d.f.now = d.f.now + 1 end,
        function(d) d.f:fire("PLAYER_REGEN_DISABLED") end,
        function(d) d.f:fire("QUEST_REMOVED", 7) end,
        function(d) d.f:fire("PLAYER_LOGOUT") d.f:login() end,
        function(d) d.source.during = function() d.select("other/guide") end end,
        function(d) d.env.SlashCmdList.POLESTARCOMPANIONDIAG("disable") end,
        save,
    }
    for i, change in ipairs(cases) do
        local d = setup(suffix)
        d.start()
        d.accept()
        d.drain("delivering")
        local callback = d.frame.OnUpdate
        change(d)
        callback()
        d.drain()
        assert(d.switches == 1 and d.registrations == 1 and d.replacements == 0, i)
        assert(not d.status().follow and not d.frame.OnUpdate, i)
    end
    local d = setup(suffix)
    d.start()
    d.f:fire("PLAYER_LEAVING_WORLD")
    d.f:fire("PLAYER_ENTERING_WORLD")
    assert(not d.ns.Alpha.Return() and not d.ns.Alpha.Start() and d.switches == 1)
    d = setup(suffix)
    d.start()
    d.ui:click("Pause")
    save(d)
    d.ui:click("Resume")
    d.drain()
    assert(d.status().state == "ready" and not d.status().follow)
    d.ui:click("Follow")
    d.accept()
    d.drain()
    d.progress(10)
    d.drain()
    assert(d.replacements == 2 and d.status().kind == "turnIn")
    d.ui:click("Pause")
    d.progress(2)
    d.ui:click("Resume")
    d.drain()
    assert(d.replacements == 2 and d.status().stale and not d.credit())
    -- A busy host gets at most one deferred retry on the same selection.
    d = setup(suffix)
    d.start()
    d.reason = "busy"
    d.accept()
    d.drain()
    assert(d.status().reason == "busy" and d.replacements == 2 and not d.frame.OnUpdate)
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    journey(suffix)
    safety(suffix)
    interruptions(suffix)
end
print("PASS: both manifests, click-only worker, alternate arrival, retained history, no stale or protected writes")

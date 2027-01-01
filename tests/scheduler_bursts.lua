-- Both packaged TOCs. Synthetic events and deterministic elapsed milliseconds.
local addon, folder = "PolestarCompanion", arg[1] .. "/"

local function exercise(suffix)
    local ns, frame, events = {}, {}, {}
    local created, attached, calls, scans, now = 0, 0, 0, 0, 0
    function frame.RegisterEvent(_, event)
        events[event] = true
        return true
    end
    function frame.UnregisterAllEvents() events = {} end
    function frame:SetScript(name, callback)
        if name == "OnUpdate" and callback and not self.OnUpdate then attached = attached + 1 end
        self[name] = callback
    end
    local env = {
        assert = assert, type = type, pairs = pairs, ipairs = ipairs, next = next, pcall = pcall,
        math = math, table = table, SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(),
        CreateFrame = function(kind)
            assert(kind == "Frame")
            created = created + 1
            return frame
        end,
        issecretvalue = function() return false end,
        UnitAffectingCombat = function(unit) assert(unit == "player") return false end,
        debugprofilestop = function() return now end,
    }
    env._G = env
    for file in io.lines(folder .. addon .. suffix .. ".toc") do
        if file:match("%.lua$") then setfenv(assert(loadfile(folder .. file)), env)(addon, ns) end
    end
    assert(created == 0 and not next(events) and not frame.OnUpdate)
    local function forbidden() scans = scans + 1 error("unexpected catalog work") end
    env.Polestar = { QuestDB = { QuestIds = forbidden, ClosedBy = forbidden, FollowUps = forbidden } }
    env.C_QuestLog = { GetAllCompletedQuestIDs = forbidden }
    ns.QuestData.Lookup = forbidden

    local scheduler = ns.Scheduler
    local function step(changes, draft, token)
        calls = calls + 1
        assert(type(token) == "number" and token % 1 == 0)
        if draft.token == nil then draft.token, draft.count = token, 0 end
        assert(draft.token == token)
        draft.count = draft.count + 1
        assert(changes.position and changes.kills)
        if changes.zone then
            assert(changes.log and changes.bags)
            assert(table.concat(changes.quests, ",") == "282,287,555,7321")
            now = now + 0.25
            return draft.count == 7
        end
        assert(not changes.log and not changes.bags and #changes.quests == 0)
        return draft.count == 65 -- Frozen clock exercises the independent work cap.
    end
    assert(scheduler.Start(step))
    assert(created == 1 and frame.OnEvent and not frame.OnUpdate)
    local eventCount = 0
    for _ in pairs(events) do eventCount = eventCount + 1 end
    assert(eventCount == 35 and events.ZONE_CHANGED_INDOORS and events.ZONE_CHANGED_NEW_AREA)
    assert(events.PLAYER_DEAD and events.CONFIRM_SUMMON and events.PARTY_INVITE_CANCEL and events.UNIT_CONNECTION)
    assert(events.PLAYER_REGEN_DISABLED and events.PLAYER_REGEN_ENABLED)
    local function fire(event, ...)
        assert(events[event], event)
        frame:OnEvent(event, ...)
    end
    for _ = 1, 2000 do
        fire("QUEST_ACCEPTED", 7321)
        fire("QUEST_WATCH_UPDATE", 555)
        fire("QUEST_REMOVED", 287, false)
        fire("QUEST_TURNED_IN", 282, 0, 0)
        fire("QUEST_LOG_UPDATE")
        fire("BAG_UPDATE_DELAYED")
        fire("PLAYER_STARTED_MOVING")
        fire("PLAYER_STOPPED_MOVING")
        fire("ZONE_CHANGED")
        fire("PARTY_KILL", "attacker", "target")
    end
    assert(calls == 0 and attached == 1)
    for i = 1, 2 do
        frame:OnUpdate(0.016)
        assert(calls == i * 3 and scheduler.Plan() == nil)
    end
    frame:OnUpdate(0.016)
    local first, revision, current = scheduler.Plan()
    assert(current and first.token == revision and first.count == 7 and not frame.OnUpdate)

    fire("PLAYER_STOPPED_MOVING")
    fire("PARTY_KILL", "attacker", "target")
    frame:OnUpdate(0.016)
    local previous, old, fresh = scheduler.Plan()
    assert(calls == 7 + 64 and previous == first and old == revision and not fresh)
    frame:OnUpdate(0.016)
    local second, latest, ready = scheduler.Plan()
    assert(ready and latest > revision and second.token == latest and second.count == 65)
    assert(first.count == 7 and second ~= first and not frame.OnUpdate and scans == 0)
    scheduler.Stop()
    assert(not next(events) and not frame.OnUpdate)
end

exercise("")
exercise("_Camelot")
print("PASS: 20,000 simulated events per TOC, local dirty sets, slice limits and idle shutdown")

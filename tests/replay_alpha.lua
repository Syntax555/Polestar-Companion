-- Isolated client stub process. Use the actual pinned guide, engine, quest
-- flags and navigation. Private host reads below are test observations only.
local ns, host, stub, normal, active, normalProgress, report, pin, tests, startFree = ...
local engine, nav, world = host.Engine, host.Nav.API, stub.world
local alpha, scheduler = ns.Alpha, ns.Scheduler
local chapter = "lookup/polestarcompletionistroute/alpha-7"
local function advance() stub.advance(0.08, 0.01) end
local function flags() return ns.Character.Read("flags", 7) end

-- Public v1 cannot certify private readers. Both actual QuestDB modules
-- have the same mocked version label. Neither has a loaded data pack.
local release = pin:match("^release/") ~= nil
assert(host.API.version == 1 and (host.API.GetProgressSnapshot == nil) == release)
assert((host.QuestDB.FollowUpsReady == nil) == release)
assert(ns.QuestData.Status() == (release and "unloaded" or "incompatible"))
assert(ns.CodexStatus() ~= "ready" and not host.Guides.Get(chapter) and not host.UI.Picker.FolderOf(chapter))
local started, reason = alpha.Start()
assert(not started and reason == "pending")
-- Supply only the test profile. The real private reader checks must
-- independently refuse activation before any reader double is installed.
local inject = dofile(tests .. "/fixtures/alpha.lua")
local profile = { QuestData = {} }
inject(profile, _G)
ns.AlphaProfile = profile.AlphaProfile
started, reason = alpha.Start()
assert(not started and reason == "reader")
advance()
normalProgress()
assert(scheduler.Status().state == "stopped" and not host.Guides.Get(chapter))
report(pin, "PASS: real host public API present, missing or incompatible private reader, no activation")

-- Supply synthetic log capacities and visibility. Leave bulk history
-- unavailable and count requests for it. Per-ID observations suffice.
local log = _G.C_QuestLog
local bulkReads = 0
assert(log.GetMaxNumQuestsCanAccept() == 0)
log.GetMaxNumQuestsCanAccept = function() return 40 end
log.GetMaxNumQuests = function() return 100 end
log.GetAllCompletedQuestIDs = function() bulkReads = bulkReads + 1 end
local info = log.GetInfo
log.GetInfo = function(index)
    local row = info(index)
    if row then row.isHidden = false end
    return row
end
world.moveTo(1429, 20, 80, 10)
world.complete({ 783 })
stub.fire("QUEST_LOG_UPDATE")
world.gossip(197, { available = { { questID = 7 } } })
assert(ns.Character.Read("offer", 7).offered and ns.Character.Read("flags", 783).completed)
assert(ns.Character.Read("map").state == "known")
local source = inject(ns, _G)
local revisions = 0
local handle = host.On("GUIDE_CHANGED", function(id)
    if id == chapter then revisions = revisions + 1 end
end)

local function withheld(why)
    advance()
    normalProgress()
    assert(alpha.Status().reason == why and scheduler.Status().state == "stopped")
    assert(not host.Guides.Get(chapter) and revisions == 0 and #world.calls == 0)
end
stub.clientBuild = "70338"
assert(not alpha.Start())
withheld("client")
stub.clientBuild = "70790"
stub.inCombat = true
assert(not alpha.Start())
withheld("paused")
stub.inCombat = false
source.fail = true
assert(alpha.Start())
withheld("provider")
source.fail = false
assert(nav.Navigate("Example", 1429, 0.3, 0.8, "Example"))
advance()
local pins = stub.serialize(assert(host.Pins.GetLayer("nav.target")))
assert(not alpha.Start())
withheld("occupied")
assert(select(2, nav.Active()) == "Example" and pins == stub.serialize(host.Pins.GetLayer("nav.target")))
assert(nav.Cancel("Example"))
advance()

-- A newer selection between Start and publication retires the pending
-- generation. Navigating back never grants permission to resume it.
local foreign = "example/alternate"
assert(host.RegisterGuide({
    id = foreign, pack = "example", title = "Other guide",
    steps = { { goals = { { t = "task", text = "Different selection" } } } },
}))
assert(alpha.Start())
assert(engine.SetGuide(foreign))
advance()
assert(active() == foreign and not alpha.Return() and not alpha.Resume())
assert(engine.SetGuide(normal))
withheld("selection")
report(pin, "PASS: mismatched build, combat, provider error, foreign pin and newer selection withheld publication")

-- Simulate the player's close and reopen using the pinned engine in this
-- harness only. A second Start needs another observed ordinary selection.
stub.advance(1.02 - stub.now % 1)
assert(alpha.Start())
advance()
assert(alpha.Follow() and active() == chapter and revisions == 1)
local registered = assert(host.Guides.Get(chapter))
stub.fire("QUEST_LOG_UPDATE")
local tabs, tabIndex = engine.GetTabs()
assert(#tabs == 1 and tabIndex == 1)
engine.CloseTab(tabIndex)
advance()
assert(not active() and alpha.Status().reason == "selection" and scheduler.Status().state == "stopped")
assert(revisions == 1 and not alpha.Return() and not alpha.Resume())
assert(engine.ReopenClosedTab(chapter))
advance()
assert(active() == chapter and revisions == 2 and not alpha.Follow() and not alpha.Return() and not alpha.Start())
assert(host.Guides.Get(chapter) == registered and engine.SetGuide(normal))
advance()
normalProgress()
report(pin, "PASS: closing the last tab retired the queued job, manual reopen did not resume it")

local prior = revisions
local function checked(kind, index)
    local plan, _, current = scheduler.Plan()
    local status = alpha.Status()
    assert(current and plan and plan.policy == "completionist", status.reason or status.state)
    assert(status.quest == 7 and status.kind == kind and status.available == 1 and status.held == 2)
    local action = plan.action
    assert(action.state == "feasible" and action.mode == "advisory" and action.outcome == "unconfirmed")
    assert(action.request.quest == 7 and action.request.kind == kind)
    assert(active() == chapter and engine.GetLiveStep() == index and not nav.Active())
    local def = host.Guides.Get(chapter)
    assert(def.pack == "lookup" and #def.steps == index and revisions == prior + index)
    for i, step in ipairs(def.steps) do
        assert(engine.GetStepView(i).status == (i == index and "current" or "done"))
        for _, goal in ipairs(step.goals) do
            assert(goal.t ~= "accept" and goal.t ~= "turnin")
        end
    end
    if not release then
        local snapshot = host.API.GetProgressSnapshot()
        assert(snapshot.schemaVersion == 1 and snapshot.state == "active" and snapshot.guide.id == chapter)
        assert(snapshot.live.index == index and not snapshot.live.goals[1].manualTick)
    end
    assert(not flags().completed and not flags().turnedInAt and #world.calls == 0)
    return def, def.steps[index].goals
end
-- Keep this rapid sequence within one server second. A plan from the
-- prior second may still be visible, but it cannot authorize a new write.
stub.advance(1.02 - stub.now % 1)
assert(alpha.Start())
advance()
local pickup, offer = checked("accept", 1)
assert(pickup == registered)
assert(#offer == 1 and offer[1].t == "task" and offer[1].text:find("7"))
local first = engine.GetStepView(1)
assert(first.note:find("checklist") and first.goals[1].manual and not first.goals[1].ticked)
-- The test queries the pinned selector's model. Companion never touches
-- the private picker and the stub never draws a menu.
local listed = 0
for _, entry in ipairs(host.UI.Picker.Entries("", "All")) do
    if entry.kind == "guide" and entry.guide.id == chapter then
        assert(entry.title == pickup.title)
        listed = listed + 1
    end
end
assert(listed == 1 and not alpha.Status().follow)
assert(alpha.Follow())
assert(alpha.Pause() and alpha.Status().state == "paused")
local slices = scheduler.Status().slices
stub.fire("QUEST_LOG_UPDATE")
advance()
assert(scheduler.Status().slices == slices and revisions == prior + 1)
assert(alpha.Resume())
advance()
assert(alpha.Status().follow and host.Guides.Get(chapter) == pickup and revisions == prior + 1)

-- The player checks off the suggestion. No quest was actually accepted.
engine.ToggleGoal(1, 1)
advance()
assert(engine.GetStepView(1).status == "done" and not flags().active and not flags().completed)
world.close()
world.accept(7, { 10 })
advance()
local objective, goals = checked("kill", 2)
assert(pickup ~= objective and #goals == 1)
local target = goals[1]
assert(target.t == "kill" and target.quest == 7 and target.oi == 1 and target.npc == 6 and target.count == 10)
assert(objective.steps[1].goals[1].text == offer[1].text)
world.progress(7, 1, 3)
for _ = 1, 5 do stub.fire("QUEST_WATCH_UPDATE", 7) end
advance()
assert(ns.Character.Read("quest", 7).objectives[1].have == 3)
local progress = engine.GetStepView(2).goals[1].progress
assert(progress.kind == "count" and progress.cur == 3 and progress.max == 10)
assert(host.Guides.Get(chapter) == objective and revisions == prior + 2)
world.finish(7)
advance()
local delivery, tasks = checked("turnIn", 3)
assert(delivery ~= objective and #tasks == 2 and tasks[1].t == "task" and tasks[1].text ~= offer[1].text)
assert(tasks[2].t == "complete" and tasks[2].quest == 7 and host.Compat.IsQuestReadyForTurnIn(7))
local last = engine.GetStepView(3)
assert(engine.GetStepView(1).goals[1].ticked and last.note == first.note)
assert(last.goals[1].manual and not last.goals[1].ticked and last.goals[2].status == "done")
engine.ToggleGoal(3, 1)
advance()
assert(engine.GetStepView(3).status == "done" and flags().active and not flags().completed and not flags().turnedInAt)
world.turnIn(7)
advance()
assert(flags().completed and flags().turnedInAt and not flags().active and revisions == prior + 3)
assert(host.Guides.Get(chapter) == delivery and #world.calls == 0)
assert(alpha.Stop())
assert(alpha.Return())
advance()
normalProgress()
host.Off(handle)
assert(active() == normal and not nav.Active() and scheduler.Status().state == "stopped" and bulkReads == 0)
report(pin, "PASS: packaged worker, stub evidence, picker entry, pause, native revisions, retained tick, credit and return")
local free, state, plan = startFree()
assert(not alpha.Start() and not alpha.Return())
advance()
assert(active() == free.GUIDE and host.Guides.Get(free.GUIDE) == plan and stub.serialize(free.State()) == state)
assert(host.Guides.Get(chapter) == delivery and #world.calls == 0)
report(pin, "PASS: packaged worker left Free Mode selection, chapter and exclusions intact")

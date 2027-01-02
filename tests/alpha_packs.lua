-- Reuse the packaged client simulation. Mount the release packs in the
-- simulated host. Supply only the private profile, leaving readers intact.
local function sessions(toc, env)
    local setup = assert(loadfile("tests/alpha.lua"))("helper")
    local suffix = assert(toc:match("^PolestarCompanion(.*)%.toc$"))
    local function proof(worker, client)
        client.C_AddOns = env.C_AddOns
        for _, name in ipairs({ "version", "QuestDB", "Codex", "Names" }) do
            client.Polestar[name] = assert(env.Polestar[name])
        end
        local double = { Character = worker.Character, QuestData = {} }
        local source = dofile("tests/fixtures/alpha.lua")(double, client)
        worker.AlphaProfile = double.AlphaProfile
        assert(worker.QuestData.Status() == "ready" and worker.CodexStatus() == "ready")
        return source
    end
    return function(q, zone, actor, count)
        local d = setup(suffix, nil, proof)
        d.map = zone
        d.start()
        local f, guide = d.f, d.defs[d.active]
        assert(d.status().quest == q and guide.steps[1].goals[1].t == "task")
        f.active, f.quests = q, 1
        f.log = { { isHeader = false, questID = q, isHidden = false } }
        local obj = { type = "monster", numFulfilled = 0, numRequired = count, finished = false }
        f.objectives = { obj }
        f:fire("GOSSIP_CLOSED")
        f:fire("QUEST_ACCEPTED", q)
        d.drain()
        local goal = guide.steps[1].goals[1]
        assert(goal.t == "kill" and goal.npc == actor and goal.count == count and goal.quest == q)
        obj.numFulfilled, obj.finished, f.ready = count, true, true
        f:fire("QUEST_WATCH_UPDATE", q)
        d.drain()
        local goals = guide.steps[1].goals
        assert(goals[1].t == "task" and goals[2].t == "complete" and goals[2].quest == q)
        assert(d.replacements == 2 and d.switches == 1 and not d.ns.Character.Read("flags", q).completed)
        d.ui:click("Stop")
        d.ui:click("Return")
        assert(d.status().state == "off" and d.active == "example/guide" and d.forbidden == 0)
    end
end

-- Exercise the isolated diagnostic ZIP in its own command environment,
-- using the same already-loaded QuestDB and Codex as the worker test.
local function field(folder, toc, env)
    local name, ns, lines = "PolestarCompanion", {}, {}
    local root = folder .. "field/" .. name .. "/"
    local client = setmetatable({
        SlashCmdList = {}, GetBuildInfo = function() return "1.60.1", "70790", nil, 16001 end,
        print = function(line) lines[#lines + 1] = line end,
    }, { __index = env })
    client._G = client
    -- Do not inherit the full package's existing slash binding.
    client.SLASH_POLESTARCOMPANIONDIAG1 = false
    for file in io.lines(root .. toc) do
        if file:match("%.lua$") then setfenv(assert(loadfile(root .. file)), client)(name, ns) end
    end
    client.SlashCmdList.POLESTARCOMPANIONDIAG("")
    local report = table.concat(lines, "\n")
    local variant = toc:find("Camelot") and "Camelot" or "standard"
    assert(report:find("alpha=blocked field=yes variant=" .. variant, 1, true), report)
    assert(report:find("QuestDB=ready Codex=ready", 1, true), report)
    assert(report:find("storage=omitted scheduler=omitted", 1, true), report)
    print("PASS Phase 37B diagnostic ZIP with both loaded release readers", variant)
end

-- verify_alpha.py supplies the independent inventory projection.
return function(ns, folder, toc, env)
    assert(ns.AlphaProfile() == nil and ns.QuestData.Status() == "ready" and ns.CodexStatus() == "ready")
    field(folder, toc, env)
    local play = sessions(toc, env)
    local mock = { QuestData = {}, Character = { Stamp = function() return 1, 1 end } }
    local profile = dofile("tests/fixtures/alpha.lua")(mock, {})
    assert(table.concat(profile.ids, ",") == "7,183,2955")
    local who = { faction = "Alliance", raceToken = "Human", classToken = "WARRIOR", level = 1 }
    local class, race = ns.QuestData.Bits(who)
    local expectedClass, expectedRace = mock.QuestData.Bits(who)
    assert(class == 1 and race == 1 and class == expectedClass and race == expectedRace)
    local function gates(row, q, zone, prior)
        assert(row.id == q and row.side == "A" and row.races == 4294967373 and not row.classes)
        assert(row.zone == zone and row.minLevel == 1 and not row.skill and not row.holiday)
        assert(#row.all == 0 and #row.closedBy == 0 and not row.parent and not row.active)
        assert(table.concat(row.any, ",") == (prior == 0 and "" or tostring(prior)))
        assert(not row.choice and not row.disputed and not row.repeatable)
    end
    local function check(q, zone, area, prior, actor, count)
        assert(profile.Certified(q))
        for _, readers in ipairs({ ns, mock }) do
            local db = assert(readers.QuestData.Lookup(q, true))
            gates(db, q, zone, prior)
            assert(db.timeLimit == 0 and not db.itemOnly and #db.starterItems == 0 and #db.doneBy == 0)
            gates(readers.CodexGates(q), q, zone, prior)
        end
        local simulated = mock.CodexSource().Quest(q)
        local objective = simulated.objectives[1]
        assert(simulated.id == q and #simulated.objectives == 1 and objective.type == "kill")
        assert(objective.id == actor and objective.count == count)
        local npc, need = ns.CodexKill(q)
        assert(npc == actor and need == count)
        local rule = ns.Ledger.Rules(q, profile.Certified)
        gates(rule, q, zone, prior)
        assert(rule.complete and rule.timeLimit == 0 and not rule.itemOnly and #rule.starterItems == 0)
        assert(not ns.Ledger.Rules(q).complete)
        for _, kind in ipairs({ "accept", "kill", "turnIn" }) do
            local quote = profile.Quote(q, kind, zone, 0, 0)
            assert(quote.zone == zone and quote.area == area and quote.source == "simulation")
        end
        play(q, zone, actor, count)
    end
    local rows = 0
    for line in io.lines(folder .. "alpha.tsv") do
        local fields = {}
        for n in line:gmatch("%d+") do fields[#fields + 1] = tonumber(n) end
        assert(#fields == 6)
        check(unpack(fields))
        rows = rows + 1
    end
    assert(rows == 2 and not ns.Ledger.Rules(783, profile.Certified).complete)
    assert(not profile.Certified(2955) and not mock.QuestData.Lookup(2955) and not mock.CodexGates(2955))
    assert(not ns.Ledger.Rules(2955, profile.Certified))
    local disputed = assert(ns.Ledger.Rules(909, function() return true end))
    assert(disputed.disputed and not disputed.races and not disputed.complete)
    for _, q in ipairs({ 2955, 783, 12, 151 }) do assert(not ns.CodexKill(q)) end
    ns.PrivateDisabled = true
    assert(not ns.CodexKill(7) and not ns.Ledger.Rules(7, profile.Certified))
    assert(ns.AlphaProfile() == nil and ns.Scheduler.Status().state == "stopped")
    print("PASS Phase 37A release readers, 783 -> 7 and alternate 183 through hand-in advisory, 2955 unresolved")
end

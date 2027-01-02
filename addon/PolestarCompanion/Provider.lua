-- One small, reviewed scope. Character owns all client reads and history.
-- No catalog enumeration, UI, consent or guide calls in this module.
local _, ns = ...
local provider, character = {}, ns.Character
ns.Provider = provider

-- A supported build, reviewed local scope and current access/cost source
-- require Phase 37B evidence. No global, preference or command unlocks this.
-- Only the isolated Lua harness supplies a profile in its private namespace.
function ns.AlphaProfile() return nil end

local function positive(n)
    return type(n) == "number" and n > 0 and n <= 2147483647 and n % 1 == 0
end

local function observed(domain, key)
    local result = character.Read(domain, key)
    if character.Current(result) then return result end
end

-- Pin the independent capability decisions and session. A same-version
-- replacement host or changed profile cannot inherit a prior consent.
function provider.Gate(prior)
    if ns.PrivateDisabled then return nil, "disabled" end
    if not ns.Owned() then return nil, "owner" end
    if ns.ClientBuild() ~= "match" then return nil, "client" end
    local source = ns.AlphaProfile()
    if not source then return nil, "pending" end
    local host, owner = _G.Polestar, character.Session()
    if not owner or select(2, character.Status()) ~= "ready" then return nil, "owner" end
    if ns.Settings.Status() ~= "ready" then return nil, "settings" end
    if not host or source.host ~= host or source.Current() ~= true or not positive(source.revision)
        or ns.Inspect().guides ~= "present" then return nil, "host" end
    if ns.QuestData.Status() ~= "ready" or ns.CodexStatus() ~= "ready" then return nil, "reader" end
    local codex = ns.CodexSource()
    if not codex then return nil, "reader" end
    if prior then
        if prior.owner ~= owner then return nil, "owner" end
        if prior.host ~= host or prior.source ~= source or prior.revision ~= source.revision
            or prior.codex ~= codex or prior.db ~= host.QuestDB then return nil, "reader" end
        return prior
    end
    return { source = source, revision = source.revision, host = host, owner = owner, codex = codex, db = host.QuestDB }
end

local function location()
    local map, travel = observed("map"), observed("travel")
    if not map or not map.uiMapID or not map.x or not map.y then return nil, "map" end
    if not travel or travel.onTaxi ~= false then return nil, "access" end
    if travel.combat ~= false then return nil, "combat" end
    return map
end

-- Availability and costs are independent. Require a reviewed ordinary
-- no-spend, no-item, single-objective method and an exact current quote.
local function quote(source, snap, q, kind)
    local m = snap.map
    local v = source.Quote(q, kind, m.uiMapID, m.x, m.y)
    if not v or v.quest ~= q or v.kind ~= kind or v.serial ~= snap.serial or v.at ~= snap.at
        or v.current ~= true or type(v.source) ~= "string" or v.source == "" then return nil, "evidence" end
    if v.zone ~= m.uiMapID or not positive(v.area) or v.access ~= true then return nil, "access" end
    if v.safe ~= true or v.lossClear ~= true or v.ordinary ~= true or v.copper ~= 0 or v.slots ~= 0
        or (kind == "accept" and v.logComparable ~= true) then return nil, "manual" end
    local total = 0
    for _, name in ipairs({ "travel", "combat", "waiting", "group", "revisit" }) do
        local n = v.cost and v.cost[name]
        if type(n) ~= "number" or not (n >= 0 and n < math.huge) then return nil, "cost" end
        total = total + n
    end
    if total >= math.huge then return nil, "cost" end
    return { region = 0, zone = v.zone, area = v.area, current = true, safe = true, feasible = true,
        cost = v.cost, seconds = total, copper = 0, slots = 0, logComparable = v.logComparable, inputs = {},
        pvp = false, group = false, lossClear = true, matches = true, access = true, available = true,
        canPrepare = true, nearby = true, serial = snap.serial, at = snap.at, source = v.source,
        mechanics = { known = true, limit = 0 } }
end

-- Per-ID history uses the adapter's positive flags and observed hand-ins.
-- A negative flag after positive credit never opens the quest again.
local function candidate(source, snap, q, rule)
    if not rule or not rule.complete or rule.disputed or rule.choice or rule.repeatable
        or rule.timeLimit ~= 0 or rule.holiday or rule.itemOnly or #rule.starterItems > 0 then return nil, "manual" end
    if rule.zone ~= snap.map.uiMapID then return nil, "map" end
    local flags = observed("flags", q)
    if not flags or flags.completed == nil or flags.active == nil or flags.sessionDisabled ~= false
        or flags.repeatable ~= false then return nil, "evidence" end
    if flags.completed or flags.turnedInAt or flags.completedAt then return nil, "done" end
    if flags.active ~= (snap.inLog[q] == true) then return nil, "evidence" end
    local actor, count = ns.CodexKill(q)
    if not actor or not count then return nil, "manual" end
    local request, progress = { quest = q }
    if flags.active then
        progress = observed("quest", q)
        local obj = progress and progress.objectives and progress.objectives[1]
        if not obj or #progress.objectives ~= 1 or obj.type ~= "monster" or obj.need ~= count
            or progress.failed ~= false or not progress.active or progress.completed ~= false
            or progress.ready == nil or progress.ready ~= progress.complete then return nil, "evidence" end
        if progress.ready then
            if not obj.finished or obj.have < count then return nil, "evidence" end
            request.kind = "turnIn"
        else
            if obj.finished or obj.have >= count then return nil, "evidence" end
            request.kind, request.npc, request.objective = "kill", actor, 1
        end
    else
        local offer = observed("offer", q)
        if not offer or offer.offered ~= true or flags.removed then return nil, "access" end
        request.kind = "accept"
    end
    local facts, reason = quote(source, snap, q, request.kind)
    if not facts then return nil, reason end
    facts.pickupOnly = request.kind == "accept"
    return { request = request, progress = progress, facts = facts }
end

local function identity()
    local v = observed("identity")
    if not v or v.state ~= "known" then return end
    local class, race = ns.QuestData.Bits(v)
    local side = ({ Alliance = "A", Horde = "H" })[v.faction]
    if class and race and side and v.level then
        return { side = side, level = v.level, classBit = class, raceBit = race }
    end
end

local function held(draft, reason)
    draft.reason = reason or "evidence"
    return "held"
end

function provider.New(gate, activation)
    local source, ids, scope = gate.source, {}, {}
    local count = 0
    for i, id in next, source.ids do
        if not positive(i) or i > 8 or not positive(id) or scope[id] then return end
        ids[i], scope[id], count = id, true, count + 1
    end
    if count < 1 then return end
    for i = 1, count do if not ids[i] then return end end
    local policy = ns.Policies.Resolve()
    if policy.id ~= "completionist" then return end
    local settings, binding = ns.Settings.Revision(), {}
    local plan, snap, rules, reasons, actions = nil, nil, {}, {}, {}
    local partial, committed, prior
    local function rule(q) return rules[q] end
    local function observe(kind, key)
        local bucket = snap.observed[kind]
        if not bucket then bucket = {} snap.observed[kind] = bucket end
        key = key or 0
        if not bucket[key] then bucket[key] = observed(kind, key > 0 and key or nil) or {} end
        return bucket[key]
    end

    function binding.Begin(token)
        local serial, at = character.Stamp()
        snap = { serial = serial, at = at, token = token, observed = {}, inLog = {}, count = 0 }
    end
    function binding.Stamp()
        if not snap or ns.Policies.Resolve() ~= policy then return end
        return policy.id, policy.version, activation, snap.serial, snap.at, settings, snap.token
    end

    local function prepare(batch)
        local dirty = {}
        if partial or not plan or batch.log or batch.zone or batch.position or batch.bags or batch.recovery
            or batch.reconcile then
            for _, q in ipairs(ids) do dirty[q] = true end
        else
            for _, q in ipairs(batch.quests) do
                if scope[q] then dirty[q] = true end
                for _, other in ipairs(plan:Invalidate("flags", q)) do dirty[other] = true end
            end
        end
        if not plan or not plan:Advance(snap.who, dirty) then
            plan = assert(ns.Planner.New(#ids, rule, observe, "completionist", snap.who))
            for _, q in ipairs(ids) do dirty[q] = true end
        end
        partial, snap.dirty = true, dirty
    end

    function binding.Certified(q)
        return scope[q] == true and source.Certified(q) == true
    end

    local function refresh(q)
        local merged = ns.Ledger.Rules(q, binding.Certified)
        rules[q] = merged
        local row, why = candidate(source, snap, q, merged)
        local entry = assert(plan:Refresh(q, row and row.facts))
        if entry.current == "locked" then why = "prerequisite" end
        actions[q], reasons[q] = row and row.request, why
    end

    -- A counter change inside a committed objective needs a fresh action
    -- check, not another ranking. Keep only the prior bounded log membership,
    -- identity and decision. Never transfer a commitment across contexts.
    local function continuing(batch)
        if partial or not prior or prior.kind ~= "kill" or batch.zone or batch.position or batch.bags
            or batch.recovery or batch.reconcile or snap.count ~= prior.count then return end
        for _, q in ipairs(batch.quests) do if q ~= committed then return end end
        if snap.inLog ~= prior.inLog then
            for q in pairs(snap.inLog) do if not prior.inLog[q] then return end end
        end
        for _, key in ipairs({ "level", "raceBit", "classBit", "side" }) do
            if snap.who[key] ~= prior.who[key] then return end
        end
        if prior.map ~= snap.map.uiMapID then return end
        local row = candidate(source, snap, committed, rules[committed])
        if row and row.request.kind == "kill" and row.request.npc == actions[committed].npc
            and row.facts.seconds == prior.selected.cost.total then return true end
    end

    function binding.Step(batch, draft, token)
        if snap.token ~= token then return held(draft, "stale") end
        if not snap.who then
            if not provider.Gate(gate) then return held(draft, "reader") end
            snap.who = identity()
            if not snap.who then return held(draft, "evidence") end
            snap.who.serial, snap.who.at = snap.serial, snap.at
            return false
        end
        if not snap.map then
            local map, why = location()
            if not map then return held(draft, why) end
            snap.map = map
            return false
        end
        if not snap.log then
            local log = observed("log")
            if not log or log.state ~= "known" or log.shown > 128 then return held(draft, "evidence") end
            snap.log, snap.index = log, 1
            -- A watch counter alone cannot change membership. Borrow a
            -- current log only for the unchanged native goal. Every stage
            -- transition or new recommendation still walks the actual log.
            if prior and prior.kind == "kill" and not batch.log and #batch.quests == 1
                and batch.quests[1] == committed and log.shown == prior.log.shown
                and log.quests == prior.count and character.Current(prior.log) then
                if not provider.Gate(gate) then return held(draft, "reader") end
                snap.inLog, snap.count = prior.inLog, prior.count
                if continuing(batch) then
                    snap.review = { selected = prior.selected }
                    draft.action = actions[committed]
                    return "reconciled"
                end
                snap.inLog, snap.count = {}, 0
            end
            return false
        end
        if snap.index <= snap.log.shown then
            local e = observed("entry", snap.index)
            if not e or e.state ~= "known" then return held(draft, "evidence") end
            if not e.header then
                if not e.questID or snap.inLog[e.questID] or (scope[e.questID] and e.hidden) then return held(draft, "evidence") end
                snap.inLog[e.questID], snap.count = true, snap.count + 1
            end
            snap.index = snap.index + 1
            return false
        end
        if snap.count ~= snap.log.quests then return held(draft, "evidence") end
        if not snap.dirty then
            if not provider.Gate(gate) then return held(draft, "reader") end
            if continuing(batch) then
                snap.review = { selected = prior.selected }
                draft.action = actions[committed]
                return "reconciled"
            end
            prepare(batch)
            snap.row = 1
            return false
        end
        local q = ids[snap.row]
        if q then
            if snap.dirty[q] then
                if not provider.Gate(gate) then return held(draft, "reader") end
                refresh(q)
            end
            snap.row = snap.row + 1
            return false
        end
        if not snap.review then
            local result = assert(plan:Review())
            partial, snap.review = false, result
            binding.available, binding.held = result.available, result.held
            if not result.selected then
                for _, key in ipairs(ids) do
                    local why = reasons[key]
                    if why and why ~= "map" and why ~= "manual" then return held(draft, why) end
                end
                return held(draft, "noCandidate")
            end
            return false
        end
        local choice = snap.review.selected
        local request = actions[choice.quest]
        if not request or (committed and committed ~= choice.quest) then return held(draft, "chapter") end
        if prior and (prior.kind == "turnIn" and request.kind ~= "turnIn"
            or prior.kind == "kill" and request.kind == "accept") then return held(draft, "evidence") end
        binding.reason = choice.reason
        draft.action = request
        return "reconciled"
    end

    -- Check the selected task from fresh point observations immediately
    -- before Actions.Check, and once more before the native sink.
    function binding.Inspect(request, token)
        if not snap or snap.token ~= token or not provider.Gate(gate) then return end
        local q, selected = request.quest, snap.review.selected
        if not q or q ~= selected.quest then return end
        local m = location()
        if not m or m.uiMapID ~= snap.map.uiMapID or m.x ~= snap.map.x or m.y ~= snap.map.y then return end
        local current = candidate(source, snap, q, rules[q])
        if not current or current.request.kind ~= request.kind or current.request.npc ~= request.npc
            or selected.cost.total ~= current.facts.seconds then return end
        -- Even simultaneous changes to the pack and log cannot silently
        -- redefine a committed target within an approved revision.
        if prior and prior.kind == "kill" and (not current.progress
            or current.progress.objectives[1].need ~= prior.total
            or (request.kind == "kill" and request.npc ~= prior.npc)) then return end
        local progress = ns.Ledger.Lookup(q, binding.Certified)
        if not progress or progress.bucket ~= "goal" or not binding.Certified(q) then return end
        if request.kind ~= "accept" and (progress.current ~= "active" or #progress.reasons ~= 1
            or progress.reasons[1] ~= "log") then return end
        local review = ns.Readiness.Classify({ quest = q, slot = 1 }, { site = current.facts, ledger = progress,
            progress = current.progress, serial = snap.serial, at = snap.at }, request.kind == "turnIn")
        local wanted = ({ accept = "nearby", kill = "prepared", turnIn = "delivery" })[request.kind]
        if review and review.state == wanted then return current.facts end
    end

    function binding.Unchanged(action)
        local a = action.request
        local same = prior and committed == a.quest and prior.kind == a.kind and prior.npc == a.npc
            and prior.total == action.requires.objectiveTotal
        if same and snap.index > snap.log.shown then
            -- Only a full walk may renew the log receipt and its age.
            prior.log, prior.inLog, prior.count = snap.log, snap.inLog, snap.count
            prior.who, prior.selected, prior.map = snap.who, snap.review.selected, snap.map.uiMapID
        end
        return same
    end

    function binding.Commit(action)
        local quest = action.request.quest
        committed = quest
        prior = { kind = action.request.kind, npc = action.request.npc, total = action.requires.objectiveTotal,
            selected = snap.review.selected, who = snap.who,
            count = snap.count, inLog = snap.inLog, log = snap.log, map = snap.map.uiMapID }
        plan:Acknowledge(snap.review)
    end
    return binding
end

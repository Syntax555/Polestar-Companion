-- One in-memory planning index per character and catalog revision. No scan,
-- host call, event registration or action publication on a decision.
local _, ns = ...
local planner = {}
ns.Planner = planner

local function id(n)
    return type(n) == "number" and n > 0 and n <= 2147483647 and n % 1 == 0
end
local function plain(t) return type(t) == "table" and getmetatable(t) == nil end

local fields = { "travel", "combat", "waiting", "group", "revisit" }
local function cost(t)
    if not plain(t) then return end
    local out = { total = 0 }
    for _, key in ipairs(fields) do
        local n = t[key]
        if type(n) ~= "number" or not (n >= 0 and n < math.huge) then return end
        out[key], out.total = n, out.total + n
    end
    if out.total < math.huge then return out end
end

-- Indexed min heaps keep one live entry per key, including after relocation.
-- Parent heaps store the best descendant of each child. The best two are
-- the root and the better of its two children, independent of insertion order.
local function heap(before)
    return { before = before, positions = {} }
end

local function put(h, key, value)
    local pos = h.positions
    local i, last = pos[key], #h
    if not value and not i then return end
    local item
    if value then
        item = { key = key, value = value }
        i = i or last + 1
    else
        item, h[last], pos[key] = h[last], nil, nil
        if i == last then return end
    end
    while i > 1 do
        local parent = math.floor(i / 2)
        if not h.before(item.value, h[parent].value) then break end
        h[i], pos[h[parent].key] = h[parent], i
        i = parent
    end
    while h[2 * i] do
        local child = 2 * i
        if h[child + 1] and h.before(h[child + 1].value, h[child].value) then child = child + 1 end
        if not h.before(h[child].value, item.value) then break end
        h[i], pos[h[child].key] = h[child], i
        i = child
    end
    h[i], pos[item.key] = item, i
end

local function lower(a, b) return a < b end

local levels = { "region", "zone", "area" }
local function place(h, row, value, depth)
    local field = levels[depth]
    if not field then return put(h, row.quest, value) end
    local key = row[field]
    h.children = h.children or {}
    local child = h.children[key] or heap(h.before)
    place(child, row, value, depth + 1)
    h.children[key] = child[1] and child or nil
    put(h, key, child[1] and child[1].value)
end

local function shortlist(h, add)
    if not h[1] then return end
    local second = h[2]
    if h[3] and h.before(h[3].value, second.value) then second = h[3] end
    for _, item in ipairs({ h[1], second }) do
        if h.children then shortlist(h.children[item.key], add)
        else add(item.value) end
    end
end

local function evidence(row, ledger, rule, fact)
    local state = ledger.current
    if ledger.choice or state == "exclusive" then return "choice" end
    if state ~= "active" and state ~= "available" and state ~= "repeatable" and not row.parent then
        return ledger.reason
    end
    if not rule or rule.complete ~= true or rule.disputed or ledger.bucket == "unknown" then return "coverage" end
    -- An NPC offer can establish availability while leaving another
    -- observation unresolved (including a repeatable's reset window).
    if ledger.reason == "offer" or (state == "active" and (#ledger.reasons ~= 1 or ledger.reasons[1] ~= "log")) then
        return "conflict"
    end
    if not plain(fact) or fact.current ~= true then return "evidence" end
    if fact.safe ~= true then return "safety" end
    if fact.feasible ~= true then return "feasibility" end
    if not (fact.region == 0 or id(fact.region)) or not id(fact.zone) or not id(fact.area) then return "place" end
    row.region, row.zone, row.area = fact.region, fact.zone, fact.area
    local hold = ns.Settings.Hold(fact)
    if hold then return hold end
    if row.parent then
        -- Only a unique necessary predecessor can support a forecast.
        -- Its successor is never eligible on the basis of the forecast.
        if fact.afterQuest == row.parent then row.after = cost(fact.after) end
        return "prerequisite"
    end
    if state ~= "active" and ledger.canAccept ~= true then return "eligibility" end
    if fact.pickupOnly == true then
        if not ledger.canAccept then return "pickup" end
        row.pickupOnly = true
    end
    if fact.urgent == true then row.urgent = true end
    row.cost = cost(fact.cost)
    if not row.cost then return "cost" end
end

-- A reverse edge is conditional on actual character credit, not a queued
-- suggestion. Retain the smallest witness when multiple quests are at risk.
local function edges(index, key, q, value, before)
    local h = index[key] or heap(before)
    put(h, q, value)
    index[key] = h[1] and h or nil
end

-- Refine only with paired, independently cleared quotes for the SAME
-- two tasks. Never compare a single task against a two-task total.
local function quote(price, first, second)
    local ok, leg = pcall(price, first, second)
    if ok and plain(leg) and leg.current == true and leg.safe == true and leg.feasible == true then
        return cost(leg.cost)
    end
end

local function refine(choices, price)
    local best, saved, index = choices[1], 0
    if not best or not price or best.overdue or best.pickupOnly then return end
    for i = 2, math.min(5, #choices) do
        local other = choices[i]
        if best.tier == other.tier and not other.pickupOnly then
            local forward = quote(price, best.quest, other.quest)
            local reverse = quote(price, other.quest, best.quest)
            if forward and reverse then
                local first, second = best.cost.total + forward.total, other.cost.total + reverse.total
                if first < math.huge and first - second > saved then
                    saved, index = first - second, i
                end
            end
        end
    end
    if index then
        local winner = table.remove(choices, index)
        winner.reason, winner.against, winner.saved = "order", best.quest, saved
        table.insert(choices, 1, winner)
    end
end

-- Optional versioned identity supplied by the observation adapter. The
-- legacy simulator supplies scoped reads only and cannot bind a live job.
local function capture(who, observe)
    if who == nil then return function() end, observe end
    if not plain(who) or not id(who.serial) or not id(who.at)
        or (who.level ~= nil and not id(who.level))
        or (who.side ~= nil and who.side ~= "A" and who.side ~= "H")
        or (who.classBit ~= nil and type(who.classBit) ~= "number")
        or (who.raceBit ~= nil and type(who.raceBit) ~= "number") then return end
    local serial, at, level, side = who.serial, who.at, who.level, who.side
    local class, race = who.classBit, who.raceBit
    local identity = { level = level, side = side, classBit = class, raceBit = race }
    return function() return serial, at, level, side, class, race end, function(kind, key)
        if kind == "identity" then return identity end
        return observe(kind, key)
    end
end

function planner.New(expected, rules, observe, requested, who)
    if not id(expected) or expected > 8192 or type(rules) ~= "function" or type(observe) ~= "function" then
        return nil, "scope"
    end
    local read, provider = capture(who, observe)
    if not read then return nil, "snapshot" end
    local serial, at = read()
    local settingsRevision = ns.Settings.Revision()
    local book = ns.Ledger.New(rules, function(kind, key) return provider(kind, key) end)
    local policy, fallback = ns.Policies.Resolve(requested)
    local revision, rebuilding, cursor = 1
    local rows, risks, windows, following, dirty = {}, {}, {}, {}, {}
    local clock, version, pending, issued, broken = 0, 0, 0
    local owner = {}
    local plan = {}

    local function decide(a, b, before)
        if before ~= nil then return before end
        return policy.Tie(a.quest, b.quest)
    end
    local function immediate(a, b)
        return decide(a, b, policy.Retain(a.tier, a.cost.total, a.unlocks, b.tier, b.cost.total, b.unlocks))
    end
    local function oldest(a, b)
        return decide(a, b, policy.Rescue(a.tier, a.since, b.tier, b.since))
    end
    local function cheaper(a, b)
        if a.forecast ~= b.forecast then return a.forecast < b.forecast end
        return policy.Tie(a.quest, b.quest)
    end
    local function choose(a, b)
        return decide(a, b, policy.Prefer(a.tier, a.overdue and a.age or nil, a.mean, a.unlocks, a.cost.total,
            b.tier, b.overdue and b.age or nil, b.mean, b.unlocks, b.cost.total))
    end
    local tree, fair = heap(immediate), heap(oldest)

    local function forecast(child)
        local q = child.quest
        child.forecast = nil
        if child.after and not risks[q] and not windows[q] then
            child.forecast = policy.Forecast(read, q, book.rows[q].ever == true, child.after.total)
        end
        edges(following, child.parent, q, child.forecast and child or nil, cheaper)
    end

    -- An update touches the row, the completions it could be lost to,
    -- and their immediate predecessors. Never chase a cycle recursively.
    local function rank(q)
        local r = rows[q]
        if not r then return end
        local nexts, keep = following[q], windows[q]
        local unlocks = not r.pickupOnly and nexts and #nexts or 0
        r.tier, r.hold = nil, nil
        if r.cost and not risks[q] and (not keep or r.pickupOnly) then
            if policy.Guard(read, q, r.pickupOnly == true, keep and keep[1].value) == true then
                r.tier = policy.Evaluate(read, q, r.urgent == true, book.rows[q].ever == true, r.cost.total, unlocks)
                if not r.tier then r.hold = "deferred" end
            else
                r.hold = "guard"
            end
        end
        if r.tier then
            r.since, r.unlocks = r.since or clock, unlocks
            place(tree, r, r, 1)
            put(fair, q, r)
        else
            if r.unlocks then
                place(tree, r, nil, 1)
                put(fair, q, nil)
            end
            r.unlocks = nil
            -- A policy veto is temporary. Only lost eligibility clears age.
            if not r.hold then r.since = nil end
        end
    end

    local function update(q, fact)
        local old = rows[q]
        local entry, rule = book:Refresh(q)
        local r = { quest = q, parent = entry.prerequisite }
        r.reason = evidence(r, entry, rule, fact)
        local affected, parents = { [q] = true }, {}
        if old then
            r.since = old.since
            if old.unlocks then
                place(tree, old, nil, 1)
                put(fair, q, nil)
            end
            if old.parent then
                edges(following, old.parent, q, nil, cheaper)
                parents[old.parent] = true
            end
            for other, index in pairs(old.closers or {}) do
                edges(index, other, q, nil, lower)
                affected[other] = true
            end
        end
        rows[q] = r
        local function protect(other, index)
            assert(id(other))
            r.closers = r.closers or {}
            if r.closers[other] then return end
            r.closers[other], affected[other] = index, true
            edges(index, other, q, q, lower)
        end
        -- A confirmed character exclusion cannot be rescued by deferring
        -- a different quest. Unknowns and temporary locks keep their guards.
        local excluded = rule and rule.complete == true and not rule.disputed
            and (entry.current == "ineligible" or entry.current == "missed")
        if rule and not entry.ever and not excluded then
            for _, other in ipairs(rule.closedBy or {}) do protect(other, risks) end
            if rule.parent then protect(rule.parent, windows) end
            if rule.active then protect(rule.active, windows) end
        end
        for other in pairs(affected) do
            local child = rows[other]
            if child and child.parent then
                forecast(child)
                parents[child.parent] = true
            end
        end
        for other in pairs(affected) do rank(other) end
        for parent in pairs(parents) do if not affected[parent] then rank(parent) end end
        if dirty[q] then dirty[q], pending = nil, pending - 1 end
        return entry
    end

    function plan.Stamp()
        if broken then return end
        return policy.id, policy.version, revision, serial, at, settingsRevision, version
    end

    -- Move a bounded, same-owner scope to the next immutable observation.
    -- The adapter supplies the union of affected tasks and dependencies.
    -- A partial refresh cannot be reviewed or acknowledged.
    function plan.Advance(_, observation, affected)
        if not serial or broken or rebuilding or policy.id ~= "completionist"
            or ns.Settings.Revision() ~= settingsRevision or not plain(affected) then return false end
        local nextRead, nextProvider = capture(observation, observe)
        if not nextRead then return false end
        local newSerial, now, level, side, class, race = nextRead()
        local _, _, priorLevel, priorSide, priorClass, priorRace = read()
        if not newSerial or newSerial < serial or now < at or level ~= priorLevel
            or side ~= priorSide or class ~= priorClass or race ~= priorRace then return false end
        for q in pairs(affected) do if not rows[q] then return false end end
        read, provider, serial, at = nextRead, nextProvider, newSerial, now
        version, issued = version + 1, nil
        for q in pairs(affected) do
            if not dirty[q] then dirty[q], pending = true, pending + 1 end
        end
        return true
    end

    -- Drop the policy indexes in constant work. Retain the same observations,
    -- book, reverse guards and waiting ages. Never expose a partial rebuild.
    function plan.Switch(_, requestedID)
        if broken then return nil, "invalidated" end
        if ns.Settings.Revision() ~= settingsRevision then return nil, "settings" end
        local selected, why = ns.Policies.Resolve(requestedID)
        if selected.id ~= policy.id or selected.version ~= policy.version then
            policy, revision, version, issued = selected, revision + 1, version + 1, nil
            tree, fair, following = heap(immediate), heap(oldest), {}
            rebuilding, cursor = next(rows) and "forecast" or nil, nil
            if ns.Scheduler then ns.Scheduler.PolicyChanged(plan) end
        end
        return policy.id, why
    end

    -- One row per call, forecasts first so retention sees every unlock.
    -- No insertion/deletion in rows during either pass.
    function plan.Reindex()
        if broken then return nil, "invalidated" end
        if ns.Settings.Revision() ~= settingsRevision then return nil, "settings" end
        if not rebuilding then return true end
        local q, r = next(rows, cursor)
        if rebuilding == "forecast" then
            if r.parent then forecast(r) end
        else
            rank(q)
        end
        cursor = q
        if not next(rows, cursor) then
            rebuilding, cursor = rebuilding == "forecast" and "rank" or nil, nil
        end
        return rebuilding == nil
    end

    function plan.Refresh(_, q, fact)
        if rebuilding then return nil, "reindex" end
        if ns.Settings.Revision() ~= settingsRevision then return nil, "settings" end
        if broken then return nil, "invalidated" end
        if not id(q) or (not rows[q] and book.totals.total >= expected) then return nil, "scope" end
        version, issued = version + 1, nil
        local ok, entry = pcall(update, q, fact)
        if not ok then
            broken = true
            ns.Diagnostics.Decision("refused", "provider")
            return nil, "provider"
        end
        return entry
    end

    -- Call outside event handlers. A dirty batch cannot publish half of
    -- a change. The caller can process each returned ID on a separate step.
    function plan.Invalidate(_, kind, key)
        local ids
        if kind == "task" then
            if not rows[key] then return nil, "scope" end
            ids = { key }
        else
            ids = book:Affected(kind, key)
        end
        version, issued = version + 1, nil
        for _, q in ipairs(ids) do
            if not dirty[q] then dirty[q], pending = true, pending + 1 end
        end
        return ids
    end

    function plan.Explain(_, q)
        local r, entry = rows[q], book.rows[q]
        if not r or broken or rebuilding or ns.Settings.Revision() ~= settingsRevision then return nil end
        local risk = risks[q] and risks[q][1].value
        local keep = windows[q] and windows[q][1].value
        local explanation = { quest = q, current = entry.current, lifetime = entry.lifetime, gate = entry.reason,
            reason = dirty[q] and "stale" or risk and "loss"
                or keep and not r.pickupOnly and "keepActive" or r.reason or r.hold or "candidate",
            risk = risk, keep = keep, prerequisite = r.parent, region = r.region, zone = r.zone, area = r.area }
        ns.Diagnostics.Explained(explanation.reason)
        return explanation
    end

    local function review(price)
        if price ~= nil and type(price) ~= "function" then return nil, "scope" end
        local start = version
        if ns.Settings.Revision() ~= settingsRevision then return nil, "settings" end
        if broken then return nil, "invalidated" end
        if rebuilding then return nil, "reindex" end
        if book.totals.total ~= expected then return nil, "coverage" end
        if pending > 0 then return nil, "stale" end
        local terminal = policy.Terminal(read, expected, book.totals.credited)
        local choices, seen = {}, {}
        local function add(c)
            if seen[c.quest] then return end
            seen[c.quest] = true
            local age = clock - c.since
            local option = { quest = c.quest, region = c.region, zone = c.zone, area = c.area, tier = c.tier,
                age = age, overdue = age >= policy.rescueAfter, unlocks = c.unlocks, cost = cost(c.cost) }
            option.pickupOnly = c.pickupOnly
            local nexts = not c.pickupOnly and following[c.quest]
            if nexts then
                local step = nexts[1].value
                option.preview = { quest = step.quest, region = step.region, zone = step.zone,
                    area = step.area, cost = cost(step.after), conditional = true }
            end
            option.mean = policy.Lookahead(c.cost.total, option.preview and option.preview.cost.total)
            option.reason = policy.Explain(c.tier, option.overdue, option.preview ~= nil)
            choices[#choices + 1] = option
        end
        if not terminal then
            shortlist(tree, add)
            if fair[1] and clock - fair[1].value.since >= policy.rescueAfter then add(fair[1].value) end
            table.sort(choices, choose)
            if policy.comparePairs then refine(choices, price) end
        end
        if ns.Settings.Revision() ~= settingsRevision then return nil, "settings" end
        if start ~= version then return nil, "changed" end
        local selected = choices[1]
        issued = selected and selected.quest
        return { state = selected and "feasible" or "held", mode = "advisory", version = version, owner = owner,
            policy = policy.id, policyVersion = policy.version, policyRevision = revision, terminal = terminal,
            total = expected, available = #fair, held = expected - #fair, limited = #fair > #choices,
            selected = selected, candidates = choices }
    end

    function plan.Review(_, price)
        local result, reason = review(price)
        ns.Diagnostics.Decision(result and result.state or "refused",
            reason or (result.selected and result.selected.reason) or "noCandidate")
        return result, reason
    end

    -- Only an acknowledged recommendation advances fairness. It changes no
    -- eligibility, completion, profession, spend or character observations.
    function plan.Acknowledge(_, result)
        if ns.Settings.Revision() ~= settingsRevision then return false end
        if not issued or not plain(result) or result.owner ~= owner or result.version ~= version or not plain(result.selected)
            or result.selected.quest ~= issued then return false end
        local c = rows[issued]
        clock, version, issued = clock + 1, version + 1, nil
        c.since = clock
        put(fair, c.quest, c)
        return true
    end
    return plan, fallback
end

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

local function immediate(a, b)
    if a.tier ~= b.tier then return a.tier < b.tier end
    if a.cost.total ~= b.cost.total then return a.cost.total < b.cost.total end
    if a.unlocks ~= b.unlocks then return a.unlocks > b.unlocks end
    return a.quest < b.quest
end

local function oldest(a, b)
    if (a.tier == 3) ~= (b.tier == 3) then return a.tier ~= 3 end
    if a.since ~= b.since then return a.since < b.since end
    return a.quest < b.quest
end

local function cheaper(a, b)
    if a.after.total ~= b.after.total then return a.after.total < b.after.total end
    return a.quest < b.quest
end

local function lower(a, b) return a < b end

local levels = { "region", "zone", "area" }
local function place(h, row, value, depth)
    local field = levels[depth]
    if not field then return put(h, row.quest, value) end
    local key = row[field]
    h.children = h.children or {}
    local child = h.children[key] or heap(immediate)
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
    row.urgent = fact.urgent == true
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

local function choose(a, b)
    if (a.tier == 3) ~= (b.tier == 3) then return a.tier ~= 3 end
    if a.overdue ~= b.overdue then return a.overdue end
    if a.overdue and a.age ~= b.age then return a.age > b.age end
    if a.overdue then return a.quest < b.quest end
    if a.tier ~= b.tier then return a.tier < b.tier end
    if a.mean ~= b.mean then return a.mean < b.mean end
    if a.unlocks ~= b.unlocks then return a.unlocks > b.unlocks end
    return immediate(a, b)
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

function planner.New(expected, rules, observe)
    if not id(expected) or expected > 8192 or type(rules) ~= "function" or type(observe) ~= "function" then
        return nil, "scope"
    end
    local settingsRevision = ns.Settings.Revision()
    local book = ns.Ledger.New(rules, observe)
    local tree, fair = heap(immediate), heap(oldest)
    local rows, risks, windows, following, dirty = {}, {}, {}, {}, {}
    local clock, version, pending, issued, broken = 0, 0, 0
    local owner = {}
    local plan = {}

    -- An update touches the row, the completions it could be lost to,
    -- and their immediate predecessors. Never chase a cycle recursively.
    local function rank(q)
        local r = rows[q]
        if not r then return end
        local was, nexts = r.candidate, following[q]
        if r.cost and not risks[q] and (not windows[q] or r.pickupOnly) then
            local c = { quest = q, tier = r.tier, region = r.region, zone = r.zone, area = r.area,
                since = r.since or clock, cost = r.cost, pickupOnly = r.pickupOnly,
                unlocks = not r.pickupOnly and nexts and #nexts or 0 }
            r.candidate, r.since = c, c.since
            place(tree, c, c, 1)
            put(fair, q, c)
        else
            if was then
                place(tree, was, nil, 1)
                put(fair, q, nil)
            end
            r.candidate, r.since = nil, nil
        end
    end

    local function update(q, fact)
        local old = rows[q]
        local entry, rule = book:Refresh(q)
        local r = { quest = q, parent = entry.prerequisite }
        r.reason = evidence(r, entry, rule, fact)
        local affected, parents = { [q] = true }, {}
        if old then
            if old.candidate then
                place(tree, old.candidate, nil, 1)
                put(fair, q, nil)
                r.since = old.since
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
        -- A closure blocks its cause globally. Only actual urgency
        -- justifies rushing the protected quest ahead of other safe work.
        r.tier = entry.ever and 3 or r.urgent and 1 or 2
        for other in pairs(affected) do
            local child = rows[other]
            if child and child.parent then
                local eligible = child.after and not risks[other] and not windows[other] and child.tier ~= 3
                edges(following, child.parent, other, eligible and child or nil, cheaper)
                parents[child.parent] = true
            end
        end
        for other in pairs(affected) do rank(other) end
        for parent in pairs(parents) do if not affected[parent] then rank(parent) end end
        if dirty[q] then dirty[q], pending = nil, pending - 1 end
        return entry
    end

    function plan.Refresh(_, q, fact)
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
        if not r or broken or ns.Settings.Revision() ~= settingsRevision then return nil end
        local risk = risks[q] and risks[q][1].value
        local keep = windows[q] and windows[q][1].value
        local explanation = { quest = q, current = entry.current, lifetime = entry.lifetime, gate = entry.reason,
            reason = dirty[q] and "stale" or risk and "loss"
                or keep and not r.pickupOnly and "keepActive" or r.reason or "candidate",
            risk = risk, keep = keep, prerequisite = r.parent, region = r.region, zone = r.zone, area = r.area }
        ns.Diagnostics.Explained(explanation.reason)
        return explanation
    end

    local function review(price)
        if price ~= nil and type(price) ~= "function" then return nil, "scope" end
        local start = version
        if ns.Settings.Revision() ~= settingsRevision then return nil, "settings" end
        if broken then return nil, "invalidated" end
        if book.totals.total ~= expected then return nil, "coverage" end
        if pending > 0 then return nil, "stale" end
        local choices, seen = {}, {}
        local function add(c)
            if seen[c.quest] then return end
            seen[c.quest] = true
            local age = clock - c.since
            local option = { quest = c.quest, region = c.region, zone = c.zone, area = c.area, tier = c.tier,
                age = age, overdue = age >= 4, unlocks = c.unlocks, cost = cost(c.cost), mean = c.cost.total }
            option.pickupOnly = c.pickupOnly
            local nexts = not c.pickupOnly and following[c.quest]
            if nexts then
                local step = nexts[1].value
                option.preview = { quest = step.quest, region = step.region, zone = step.zone,
                    area = step.area, cost = cost(step.after), conditional = true }
                option.mean = option.mean / 2 + step.after.total / 2
            end
            option.reason = option.overdue and "age" or c.tier == 1 and "protect"
                or c.tier == 3 and "repeat" or nexts and "unlock" or "coverage"
            choices[#choices + 1] = option
        end
        shortlist(tree, add)
        if fair[1] and clock - fair[1].value.since >= 4 then add(fair[1].value) end
        table.sort(choices, choose)
        refine(choices, price)
        if ns.Settings.Revision() ~= settingsRevision then return nil, "settings" end
        if start ~= version then return nil, "changed" end
        local selected = choices[1]
        issued = selected and selected.quest
        return { state = selected and "feasible" or "held", mode = "advisory", version = version, owner = owner,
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
        local c = rows[issued].candidate
        clock, version, issued = clock + 1, version + 1, nil
        c.since, rows[c.quest].since = clock, clock
        put(fair, c.quest, c)
        return true
    end
    return plan
end

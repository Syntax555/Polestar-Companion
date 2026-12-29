-- Internal, advisory area review. No event registration, timers or action
-- publication. The caller owns a visit for one character and area revision.
local _, ns = ...
local readiness = {}
ns.Readiness = readiness

local function id(n)
    return type(n) == "number" and n > 0 and n <= 2147483647 and n % 1 == 0
end

local function seconds(n)
    return type(n) == "number" and n >= 0 and n < math.huge
end

local function valid(work)
    return type(work) == "table" and id(work.quest) and id(work.slot) and work.slot <= 64
end

-- Optional point adapter. The caller still has to verify area membership,
-- target identity, access and the exact preparation method independently.
function readiness.Observe(quest, site)
    if not id(quest) or type(site) ~= "table" or site.current ~= true then return end
    local serial, at = ns.Character.Stamp()
    if not serial then return end
    local entry = ns.Ledger.Lookup(quest)
    local progress
    if entry and entry.current == "active" then progress = ns.Character.Read("quest", quest) end
    return { ledger = entry, progress = progress, site = site, serial = serial, at = at }
end

-- A trigger asks for another observation. It never grants eligibility.
function readiness.Classify(work, facts, delivery)
    if not valid(work) then return nil, "invalid" end
    local quest, slot = work.quest, work.slot
    local function row(state, reason, event, key)
        return { quest = quest, slot = slot, state = state, reason = reason,
            trigger = event and { kind = event, key = key or quest } or nil }
    end
    local function uncertain(code) return row("uncertain", code, "evidence") end
    if work.conflict then return uncertain("conflict") end
    if type(facts) ~= "table" then return uncertain("evidence") end
    local site, entry = facts.site, facts.ledger
    local serial, at = ns.Character.Stamp()
    if not serial or serial ~= facts.serial or at ~= facts.at then return uncertain("stale") end
    if type(site) ~= "table" or site.current ~= true then return uncertain("stale") end
    if type(entry) ~= "table" or entry.id ~= quest then return uncertain("ledger") end
    local state, why = entry.current, entry.reason
    if state == "completed" then return row("resolved", "completed") end
    if state == "missed" or state == "ineligible" then return row("excluded", state) end
    if state == "disabled" then
        if why == "session" then return row("later", "session", "session") end
        return row("excluded", "disabled")
    end
    if site.matches ~= true then return uncertain("target") end
    if state == "active" then
        local q = facts.progress
        if type(q) ~= "table" or q.kind ~= "quest" or q.key ~= quest or not ns.Character.Current(q)
            or q.active ~= true then return uncertain("progress") end
        local objective = q.objectives and q.objectives[slot]
        if q.failed ~= false then return uncertain("failed") end
        -- A dungeon hand-in can have no objectives at all. Never invent
        -- progress for a slot. Require explicit readiness for that endpoint.
        if delivery then
            if q.ready ~= true or q.complete ~= true or not q.objectives then return uncertain("turnIn") end
            if site.access ~= true then return uncertain("access") end
            if site.lossClear ~= true then return uncertain("loss") end
            return row("delivery", "ready", "completed")
        end
        if not objective then return uncertain("objective") end
        if objective.finished then return row("resolved", "finished") end
        if objective.finished ~= false or q.ready ~= false or q.complete ~= false
            or (objective.need > 0 and objective.have >= objective.need) then return uncertain("progress") end
        if site.access == false then return row("later", "access", "access") end
        if site.access ~= true then return uncertain("access") end
        if site.lossClear ~= true then return uncertain("loss") end
        return row("prepared", "active")
    end

    local prerequisite
    if state == "locked" or state == "deferred" then
        local gate, number = (why or ""):match("^(%a+)/?(%d*)$")
        number = tonumber(number)
        prerequisite = entry.prerequisite
        -- Only a verified necessary predecessor and a feasible bounded path
        -- can move a locked quest into the preparation comparison.
        if not id(prerequisite) or prerequisite == quest then
            return row("later", why, gate or "quest", number)
        end
        if site.canPrepare ~= true then return row("later", why, "completed", prerequisite) end
    elseif state == "exclusive" then
        return uncertain("choice")
    elseif (state ~= "available" and state ~= "repeatable") or entry.canAccept ~= true then
        return uncertain(why or "eligibility")
    end

    if site.access == false then return row("later", "access", "access") end
    if site.access ~= true then return uncertain("access") end
    if site.lossClear ~= true then return uncertain("loss") end
    if site.canPrepare == false then return row("later", "pickup", "availability") end
    if site.canPrepare ~= true or type(site.nearby) ~= "boolean" then return uncertain("pickup") end
    return row(site.nearby and "nearby" or "external", prerequisite and "chain" or "pickup",
        prerequisite and "completed" or "accepted", prerequisite)
end

-- Only a small, explicit shortlist may be priced together. Larger indexes
-- use Classify per objective. Never silently truncate an area.
local function ordered(work)
    if type(work) ~= "table" then return end
    local list = {}
    for i, w in next, work do
        if not id(i) or i > 64 or not valid(w) then return end
        list[#list + 1] = { quest = w.quest, slot = w.slot, conflict = w.conflict }
    end
    for i = 1, #list do if not work[i] then return end end
    table.sort(list, function(a, b)
        if a.quest ~= b.quest then return a.quest < b.quest end
        return a.slot < b.slot
    end)
    for i = 2, #list do
        if list[i].quest == list[i-1].quest and list[i].slot == list[i-1].slot then return end
    end
    return list
end

-- Price a complete set once. The return price is the marginal trip avoided
-- by this set, after any other planned visits. Never sum per-objective trips.
local function compare(area, ids, remaining, price)
    local result = { quests = ids, reason = "cost" }
    local copy = {}
    for i, q in ipairs(ids) do copy[i] = q end
    local ok, quote = pcall(price, area, copy)
    if not ok or type(quote) ~= "table" or quote.current ~= true then return result end
    if quote.feasible ~= true then
        result.reason = quote.feasible == false and "incompatible" or "feasibility"
        return result
    end
    local slots = quote.freeLogSlots
    if (slots ~= 0 and not id(slots)) or slots < #ids then
        result.reason = "capacity"
        return result
    end
    local prep, back = quote.preparationSeconds, quote.returnSeconds
    if not seconds(prep) or not seconds(back) then return result end
    result.preparationSeconds, result.returnSeconds, result.saving = prep, back, back - prep
    if prep > remaining then result.reason = "horizon"
    elseif prep > back then result.reason = "cheaperReturn"
    else result.reason = "combine" end
    return result
end

local function decide(report, area, price, remaining)
    local all, near, far, scope = {}, {}, {}, {}
    for _, row in ipairs(report.rows) do
        if row.state == "nearby" or row.state == "external" then
            local q = row.quest
            if not scope[q] then
                all[#all + 1] = q
                scope[q] = row.state
            elseif scope[q] ~= row.state then scope[q] = "external" end
        end
    end
    for _, q in ipairs(all) do
        local group = scope[q] == "nearby" and near or far
        group[#group + 1] = q
    end
    local selected, reasons = {}, {}
    local function consider(ids)
        local offer = compare(area, ids, remaining, price)
        report.comparisons[#report.comparisons + 1] = offer
        if offer.reason == "combine" then
            -- All, nearby, external in that order break equal savings.
            if not report.best or offer.saving > report.best.saving then report.best = offer end
        else
            for _, q in ipairs(ids) do reasons[q] = offer.reason end
        end
    end
    if #all > 0 and not report.boundary then
        consider(all)
        if #near > 0 and #far > 0 then consider(near) consider(far) end
        if report.best then
            for _, q in ipairs(report.best.quests) do selected[q] = true end
        end
    end
    for _, row in ipairs(report.rows) do
        if row.state == "prepared" then
            if report.leftAt then
                row.trigger = { kind = "revisit", key = row.quest }
                row.decision = "left"
            else
                report.visit[#report.visit + 1] = row
            end
        elseif row.state == "nearby" or row.state == "external" then
            if selected[row.quest] then
                row.decision = "combine"
                report.prepare[#report.prepare + 1] = row
            else
                row.decision = report.boundary or reasons[row.quest] or "alternative"
                if row.decision == "capacity" then row.recheck = "log"
                elseif row.decision == "cost" then row.recheck = "quote" end
            end
        elseif row.state == "later" then
            row.decision = "locked"
        elseif row.state == "uncertain" then
            report.review[#report.review + 1] = row
        end
        if row.decision and row.decision ~= "combine" then
            report.returns[#report.returns + 1] = row
        end
    end
end

function readiness.New(area, start, budget)
    if type(area) ~= "string" or #area == 0 or #area > 128 or not seconds(start)
        or not seconds(budget) or not seconds(start + budget) then return nil, "invalid" end
    local deadline, last, committed, left = start + budget, start
    local visit = {}
    local function advance(now)
        if not seconds(now) or now < last then return false end
        last = now
        return true
    end
    -- Crossing the entrance or explicitly committing freezes outside prep.
    -- Movement updates alone never reopen or extend this window.
    function visit.Commit(_, now)
        if committed or left or not advance(now) then return false end
        committed = now
        return true
    end
    function visit.Leave(_, now)
        if left or not advance(now) then return false end
        left = now
        return true
    end
    function visit.Review(_, now, work, inspect, price)
        local list = ordered(work)
        if not list then return nil, "scope" end
        if not advance(now) then return nil, "clock" end
        local serial, at = ns.Character.Stamp()
        local report = { area = area, startedAt = start, deadline = deadline, committedAt = committed, leftAt = left,
            rows = {}, visit = {}, prepare = {}, returns = {}, review = {}, comparisons = {} }
        report.boundary = left and "left" or committed and "committed" or now >= deadline and "horizon" or nil
        for i, w in ipairs(list) do
            local ok, facts = pcall(inspect, area, w.quest, w.slot)
            report.rows[i] = readiness.Classify(w, ok and facts or nil)
        end
        decide(report, area, price, deadline - now)
        local latest, checkedAt = ns.Character.Stamp()
        if serial ~= latest or at ~= checkedAt or last ~= now
            or committed ~= report.committedAt or left ~= report.leftAt then return nil, "changed" end
        return report
    end
    return visit
end

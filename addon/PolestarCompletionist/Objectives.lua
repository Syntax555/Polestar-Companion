-- Advisory shortlist for one character, area and revision. All world facts
-- belong to the caller. A recommendation never updates the quest log.
local _, ns = ...
local objectives = {}
ns.Objectives = objectives

local function plain(t) return type(t) == "table" and getmetatable(t) == nil end
local function number(n) return type(n) == "number" and n >= 0 and n < math.huge end
local function id(n) return number(n) and n > 0 and n <= 2147483647 and n % 1 == 0 end
local function count(n) return n == 0 or id(n) end

local function list(t, limit)
    if not plain(t) then return end
    local n = 0
    for i, v in next, t do
        if not id(i) or i > limit or not plain(v) then return end
        n = n + 1
    end
    for i = 1, n do if not t[i] then return end end
    return n
end

local function key(w)
    if id(w.quest) and id(w.slot) and w.slot <= 64 then return w.quest * 64 + w.slot end
end

local sources = { kill = "npc", drop = "npc", object = "object", explore = "none", interact = "npc" }
local types = { kill = "monster", drop = "item", object = "object", explore = "event", interact = "event" }
local function scope(work)
    if not list(work, 16) then return end
    local rows, seen = {}, {}
    for _, w in ipairs(work) do
        local k = key(w)
        if not k or seen[k] or not sources[w.kind] then return end
        if w.kind == "explore" then
            if w.target ~= 0 then return end
        elseif not id(w.target) then return end
        local logType = types[w.kind]
        if w.kind == "object" and w.item == true then logType = "item" end
        rows[#rows + 1] = { quest = w.quest, slot = w.slot, kind = w.kind, target = w.target,
            logType = logType, conflict = w.conflict, key = k }
        seen[k] = true
    end
    table.sort(rows, function(a, b) return a.key < b.key end)
    return rows
end

local function observe(w, inspect, area)
    local facts = inspect(area, w.quest, w.slot)
    local r = ns.Readiness.Classify(w, facts)
    if r.state == "prepared" or r.reason == "finished" then
        local obj = facts.progress.objectives[w.slot]
        local reasons = facts.ledger.reasons
        if #reasons ~= 1 or reasons[1] ~= "log" or obj.type ~= w.logType then
            r.state, r.reason = "uncertain", "conflict"
            return r
        end
        if r.state == "resolved" then return r end
        local need = obj.need
        -- Some binary events report 0/0 right up until finished becomes true.
        if need == 0 and obj.have == 0 and w.logType == "event" then need = 1 end
        if not id(need) or not count(obj.have) or obj.have >= need then
            r.state, r.reason = "uncertain", "counts"
        else
            r.have, r.need, r.remaining = obj.have, need, need - obj.have
        end
    end
    return r
end

-- An incoming path never establishes a way out. Each quote starts at
-- the current position, or at the specific door used to leave a cave.
local function path(p)
    return plain(p) and p.current == true and p.verified == true and number(p.seconds)
end
local function exit(p, cave)
    if path(p) and p.lossClear == true and p.cave == cave and id(p.door) then
        return { cave = cave, door = p.door, seconds = p.seconds }
    end
end

local function route(option, camp, inside, departure)
    if camp.current ~= true or camp.feasible ~= true then return "infeasible" end
    local crossing = inside ~= camp.cave
    if crossing and inside ~= 0 then
        if not departure then return "exit" end
        option.departure = departure
    end
    local p = camp.path
    if not path(p) or p.via ~= (option.departure and departure.door or 0) then return "path" end
    if camp.cave ~= 0 then
        if crossing and not id(p.entrance) then return "entrance" end
        option.exit = exit(camp.exit, camp.cave)
        if not option.exit then return "exit" end
        if crossing then option.entrance = p.entrance end
    end
    option.approach = p.seconds
    option.travel = p.seconds + (option.departure and departure.seconds or 0)
        + (option.exit and option.exit.seconds or 0)
end

local function method(s)
    if s.current ~= true or s.feasible ~= true then return "infeasible" end
    if not number(s.seconds) or not number(s.difficulty) or s.difficulty < 1 then return "difficulty" end
    if not count(s.available) or not number(s.respawn) then return "respawn" end
    if type(s.shared) ~= "boolean" then return "sharing" end
end

-- One verified opportunity per trial. A dry streak triggers a source
-- recheck, never an inferred success or an assertion that the rate is zero.
local function attempts(w, row, s, c, claim)
    if not row.remaining then return row.reason end
    if c.matches ~= true or sources[w.kind] ~= s.kind or c.target ~= w.target then return "target" end
    if (w.kind == "kill" or w.kind == "interact" or w.logType == "object") and s.id ~= w.target then
        return "source"
    end
    local low, high = 1, 1
    if w.logType == "item" then
        low, high = c.low, c.high
        if not number(low) or not number(high) or low <= 0 or low > high or high > 1 then return "chance" end
        if not count(c.misses) then return "attempts" end
        claim.dry = (1 - low) ^ c.misses
        if claim.dry <= 0.1 then return "diverged" end
    end
    local n = row.remaining / low
    if not number(n) then return "cost" end
    claim.low, claim.high = low, high
    claim.optimistic, claim.attempts = row.remaining / high, n
end

local function combine(shared, a, b)
    if shared then return math.max(a, b) end
    return a + b
end

-- Never count a single objective twice at one camp. Different sources
-- for the same slot belong to separate alternatives.
local function price(option, s, index, seen)
    if not list(s.credits, 16) then return false end
    local g = { kind = s.kind, id = s.id, shared = s.shared, attempts = 0, optimistic = 0, separate = 0, credits = {} }
    local reason = method(s)
    for _, c in ipairs(s.credits) do
        local k = key(c)
        local entry = index[k]
        if not entry or seen[k] then return false end
        seen[k] = true
        local claim = { quest = c.quest, slot = c.slot, key = k }
        claim.reason = reason or attempts(entry.work, entry.row, s, c, claim)
        g.credits[#g.credits + 1] = claim
    end
    table.sort(g.credits, function(a, b) return a.key < b.key end)
    for _, claim in ipairs(g.credits) do
        if not claim.reason then
            g.separate = g.separate + claim.attempts
            g.attempts = combine(s.shared, g.attempts, claim.attempts)
            g.optimistic = combine(s.shared, g.optimistic, claim.optimistic)
            option.count = option.count + 1
            option.served[claim.key] = s.id
        elseif claim.reason == "diverged" then
            option.diverged[claim.key] = true
        end
    end
    if g.attempts > 0 then
        g.work = g.attempts * s.seconds * s.difficulty
        g.wait = math.max(0, g.attempts - s.available) * s.respawn
    end
    option.groups[#option.groups + 1] = g
    return true
end

local function evaluate(camp, inside, departure, index)
    if not id(camp.id) or not count(camp.cave) or not list(camp.sources, 16) then return end
    local option = { id = camp.id, cave = camp.cave, groups = {}, count = 0, served = {}, diverged = {}, work = 0, wait = 0 }
    option.reason = route(option, camp, inside, departure)
    local seen, used = {}, {}
    for _, s in ipairs(camp.sources) do
        if s.kind == "none" then
            if s.id ~= 0 then return end
        elseif (s.kind ~= "npc" and s.kind ~= "object") or not id(s.id) then return end
        local k = s.kind .. "/" .. s.id
        if used[k] or not price(option, s, index, seen) then return end
        used[k] = true
    end
    table.sort(option.groups, function(a, b)
        if a.kind ~= b.kind then return a.kind < b.kind end
        return a.id < b.id
    end)
    for _, g in ipairs(option.groups) do
        option.work = option.work + (g.work or 0)
        option.wait = option.wait + (g.wait or 0)
    end
    if not option.reason then
        local total = option.travel + option.work + option.wait
        if option.count == 0 then option.reason = "noWork"
        elseif not number(total) then option.reason = "cost"
        else option.total, option.score = total, total / option.count end
    end
    return option
end

local function better(a, b)
    if not b or a.score ~= b.score then return not b or a.score < b.score end
    if a.count ~= b.count then return a.count > b.count end
    return a.id < b.id
end

local function reconsider(previous, current, index)
    if not current or current.cave ~= previous.cave then return "infeasible" end
    local resolved, unavailable, diverged = false, false, false
    for k, old in pairs(previous.tasks) do
        local r = index[k].row
        if r.state == "resolved" then resolved = true
        elseif current.diverged[k] then diverged = true
        elseif not r.remaining or current.served[k] ~= old.source then unavailable = true
        elseif old.need ~= r.need or r.have < old.have then diverged = true end
    end
    if unavailable or (current.reason and current.reason ~= "noWork") then return "infeasible" end
    if diverged then return "diverged" end
    if resolved then return "progress" end
    if current.reason then return "infeasible" end
end

local function snapshot(camp, index)
    local tasks = {}
    for k, source in pairs(camp.served) do
        local r = index[k].row
        tasks[k] = { source = source, need = r.need, have = r.have }
    end
    return { id = camp.id, cave = camp.cave, tasks = tasks }
end

function objectives.New(area, work)
    local rows = scope(work)
    if not rows or type(area) ~= "string" or #area < 1 or #area > 128 then return nil, "scope" end
    local visit, committed, issued, pending, revision = {}, nil, nil, nil, 0

    function visit.Begin(_, scene, inspect)
        revision, issued, pending = revision + 1, nil, nil
        local version = revision
        if not plain(scene) or not list(scene.camps, 8) or type(inspect) ~= "function" then return nil, "scope" end
        local serial, at = ns.Character.Stamp()
        if not serial or scene.serial ~= serial or scene.at ~= at or scene.area ~= area then return nil, "stale" end
        local inside = scene.inside
        if not count(inside) then return nil, "position" end
        local departure = inside ~= 0 and exit(scene.exit, inside) or nil
        local report = { area = area, mode = "advisory", rows = {}, camps = {}, remaining = 0, reason = "cost" }
        local index, byID, best = {}, {}
        -- One observation or one camp per scheduler step. The caller
        -- keeps this scene immutable until the batch finishes or expires.
        local i, j, closed = 0, 0, false
        local function changed()
            local latest, now = ns.Character.Stamp()
            return version ~= revision or serial ~= latest or at ~= now
        end
        return function()
            if closed then return nil, "closed" end
            if changed() then closed = true return nil, "changed" end
            if i < #rows then
                i = i + 1
                local w = rows[i]
                local ok, r = pcall(observe, w, inspect, area)
                if not ok then r = ns.Readiness.Classify(w, nil) end
                r.kind, r.target, r.locations = w.kind, w.target, 0
                index[w.key], report.rows[i] = { work = w, row = r }, r
                if r.state ~= "resolved" and r.state ~= "excluded" then report.remaining = report.remaining + 1 end
                return false
            end
            if j < #scene.camps then
                j = j + 1
                local camp = scene.camps[j]
                local option = evaluate(camp, inside, departure, index)
                if not option or byID[option.id] then closed = true return nil, "scope" end
                byID[option.id], report.camps[#report.camps + 1] = option, option
                if option.score then
                    for k in pairs(option.served) do
                        local r = index[k].row
                        r.locations = r.locations + 1
                    end
                    if better(option, best) then best = option end
                end
                return false
            end
            closed = true
            table.sort(report.camps, function(a, b) return a.id < b.id end)
            if committed then
                local current = byID[committed.id]
                local why = reconsider(committed, current, index)
                if why then committed, report.reason = nil, why
                else best, report.reason = current, "committed" end
            end
            if best then
                report.state, report.selected = "feasible", best
                if best.departure then report.first, report.exit = "exit", best.departure
                else report.first = "camp" end
                pending = snapshot(best, index)
                if committed then committed = pending end
                issued = { report = report, serial = serial, at = at }
            elseif departure then
                report.state, report.first, report.exit = "exit", "exit", departure
            elseif inside ~= 0 then
                report.state, report.reason = "held", "exit"
            elseif report.remaining == 0 then report.state, report.reason = "complete", "resolved"
            else report.state = "held" end
            return report
        end
    end

    function visit:Review(scene, inspect)
        local step, why = self:Begin(scene, inspect)
        if not step then return nil, why end
        local result
        repeat result, why = step() until result ~= false
        return result, why
    end

    function visit.Commit(_, report)
        local serial, at = ns.Character.Stamp()
        if not issued or issued.report ~= report or issued.serial ~= serial or issued.at ~= at
            or not plain(report.selected) or report.selected.id ~= pending.id then return false end
        committed, issued, pending = pending, nil, nil
        return true
    end
    return visit
end

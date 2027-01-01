-- One proposed visit. A stop can cover several errands. Training is
-- informational only, even when a caller includes it in the main list.
local _, ns = ...
local city = {}
ns.City = city

local function whole(n)
    return type(n) == "number" and n >= 0 and n <= 9007199254740991 and n % 1 == 0
end
local function id(n) return whole(n) and n > 0 and n <= 2147483647 end
local function seconds(n) return type(n) == "number" and n >= 0 and n < math.huge end
local function plain(t) return type(t) == "table" and getmetatable(t) == nil end

local rank = { turnin = 1, pickup = 2, class = 3, profession = 4, bank = 5, vendor = 6,
    auction = 7, dungeon = 8, classTraining = 9, professionTraining = 10 }

local function ordered(tasks)
    if not plain(tasks) then return end
    local out, keys, quests = {}, {}, {}
    for i, t in next, tasks do
        if not id(i) or i > 32 or not plain(t) or not id(t.key) or keys[t.key]
            or not id(t.stop) or not rank[t.kind]
            or (t.optional ~= nil and type(t.optional) ~= "boolean") then return end
        if t.kind == "pickup" or t.kind == "turnin" then
            if not id(t.quest) or quests[t.quest] then return end
            quests[t.quest] = true
        elseif t.quest ~= nil then return end
        out[#out + 1], keys[t.key] = t, true
    end
    for i = 1, #out do if not tasks[i] then return end end
    table.sort(out, function(a, b)
        if a.stop ~= b.stop then return a.stop < b.stop end
        if a.kind ~= b.kind then return rank[a.kind] < rank[b.kind] end
        return a.key < b.key
    end)
    return out
end

local function check(t, run, free)
    if t.kind == "auction" and not ns.Settings.Get("ah") then return "auctionDisabled" end
    if t.kind == "dungeon" and ns.Settings.Get("group") == "defer" then return "groupDeferred" end
    if t.map ~= run.city.map or t.matches ~= true then return "target" end
    if t.current ~= true then return "stale" end
    if t.hostile ~= nil and t.hostile ~= false then return "hostile" end
    if t.access ~= true then return "access" end
    if t.lossClear ~= true then return "loss" end
    if t.quest then
        local facts = ns.Readiness.Observe(t.quest, t)
        local entry = facts and facts.ledger
        if not entry then return "ledger" end
        -- A hand-in may enable a pickup on the next review only.
        if t.kind == "pickup" then
            if entry.canAccept ~= true or (entry.current ~= "available" and entry.current ~= "repeatable") then
                return entry.current or "ledger", entry.prerequisite
            end
            if not whole(free) or free == 0 then return "log" end
        else
            if entry.current ~= "active" then return entry.current or "ledger" end
            local row = ns.Readiness.Classify({ quest = t.quest, slot = 1 }, facts, true)
            if row.state ~= "delivery" then return row.reason end
        end
    elseif t.kind == "class" or t.kind == "classTraining" then
        local who = ns.Character.Read("identity")
        if not id(t.classID) or not ns.Character.Current(who) or who.classID ~= t.classID then return "class" end
    elseif t.kind == "profession" or t.kind == "professionTraining" then
        local skill = ns.Character.Read("skill", t.skill)
        if not ns.Character.Current(skill) or not id(skill.rank) then return "profession" end
    elseif t.kind == "dungeon" and not id(t.instance) then return "instance" end
    if t.ready ~= true then return "availability" end
    if not whole(t.copper) or not seconds(t.seconds) then return "terms" end
end

local function plan(run)
    if not plain(run) or not plain(run.city) or not id(run.city.map) or not plain(run.visits) then
        return nil, "scope"
    end
    local tasks = ordered(run.tasks)
    if not tasks then return nil, "scope" end
    local serial, at = ns.Character.Stamp()
    if not serial or serial ~= run.serial or at ~= run.at then return nil, "stale" end
    if run.safe ~= true then return nil, "safety" end

    local stops, held, optional = {}, {}, {}
    local work, copper, free = 0, 0, run.freeLogSlots
    for _, t in ipairs(tasks) do
        local row = { key = t.key, kind = t.kind, stop = t.stop, quest = t.quest, instance = t.instance,
            skill = t.skill, classID = t.classID }
        row.reason, row.after = check(t, run, free)
        if not row.reason then row.copper, row.seconds = t.copper, t.seconds end
        if t.kind == "classTraining" or t.kind == "professionTraining" or t.optional == true then
            optional[#optional + 1] = row
        elseif row.reason then
            held[#held + 1] = row
        else
            local stop = stops[#stops]
            if not stop or stop.id ~= t.stop then
                local visit = run.visits[t.stop]
                if not seconds(visit) then return nil, "visit" end
                work = work + visit
                stop = { id = t.stop, visit = visit, tasks = {} }
                stops[#stops + 1] = stop
            end
            if t.kind == "pickup" then free = free - 1 end
            work, copper = work + t.seconds, copper + t.copper
            stop.tasks[#stop.tasks + 1] = row
        end
    end

    local result, why
    if #stops == 0 then
        result = { state = #held == 0 and "idle" or "held" }
    else
        result, why = ns.Travel.Compare(run, work, copper)
        if not result then return nil, why end
        if result.route then result.stops, result.work, result.spending = stops, work, copper end
    end
    local latest, checkedAt = ns.Character.Stamp()
    if serial ~= latest or at ~= checkedAt then return nil, "changed" end
    result.mode, result.held, result.optional = "advisory", held, optional
    return result
end

function city.Plan(run)
    local ok, result, why = pcall(plan, run)
    if ok then return result, why end
    return nil, "unreadable"
end

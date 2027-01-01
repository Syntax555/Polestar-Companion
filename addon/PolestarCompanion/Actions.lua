-- One immediate, data-only suggestion. The worker proposes a target. A separate
-- resolver checks the exact target at publication. Neither predicts success.
local _, ns = ...
local actions = {}
ns.Actions = actions

local function whole(n)
    return type(n) == "number" and n >= 0 and n <= 9007199254740991 and n % 1 == 0
end
local function positive(n) return whole(n) and n > 0 and n <= 2147483647 end
local function time(n) return type(n) == "number" and n >= 0 and n < math.huge end
local function fraction(n) return time(n) and n <= 1 end
local function plain(t) return type(t) == "table" and getmetatable(t) == nil end
local function objective(n) return positive(n) and n <= 64 end
local function actor(k) return k == "npc" or k == "object" end
local function reason(k)
    return k == "blocked" or k == "unknown" or k == "choice" or k == "later"
end

-- Every field listed is mandatory. A request cannot supply its own proof,
-- effects, commands, executable callbacks, or a Polestar guide verb.
local schema = {
    accept = { quest = positive },
    turnIn = { quest = positive },
    travel = { map = positive, x = fraction, y = fraction },
    kill = { quest = positive, objective = objective, npc = positive },
    loot = { quest = positive, objective = objective, item = positive, quantity = positive },
    interact = { quest = positive, objective = objective, target = positive, targetKind = actor },
    useItem = { quest = positive, objective = objective, item = positive },
    buy = { vendor = positive, item = positive, quantity = positive },
    gather = { node = positive, skill = positive, item = positive, quantity = positive },
    craft = { spell = positive, skill = positive, item = positive, quantity = positive },
    wait = { seconds = function(n) return time(n) and n > 0 end },
    group = { members = function(n) return positive(n) and n >= 2 and n <= 40 end },
    defer = { quest = positive, reason = reason },
}

local function request(input)
    if not plain(input) then return end
    local fields = schema[input.kind]
    if not fields then return end
    local copy = { kind = input.kind }
    for key in next, input do
        if key ~= "kind" and not fields[key] then return end
    end
    for key, valid in next, fields do
        if not valid(input[key]) then return end
        copy[key] = input[key]
    end
    return copy
end

-- Share the exact request schema with the presentation adapter. A copy
-- is only a typed request, never proof that the action is feasible.
actions.Request = request

-- Shared by the immediate validator and the cumulative material planner.
function actions.BagSlots(quantity, stackSize, stackRoom)
    if positive(quantity) and positive(stackSize) and whole(stackRoom) then
        return math.ceil(math.max(0, quantity - stackRoom) / stackSize)
    end
end

local function refused(state, reasonCode)
    return { state = state, reason = reasonCode }
end

local function check(input, inspect, token, certify)
    local a = request(input)
    if not a then return refused("invalid", "shape") end
    local kind = a.kind
    local needs, effects = { logSlots = 0, bagSlots = 0, items = {} }, { logSlots = 0 }
    local cost = { seconds = 0, copper = 0 }
    local result = { state = "feasible", mode = "advisory", request = a, requires = needs,
        effects = effects, cost = cost, outcome = "unconfirmed" }
    result.serial, result.at = ns.Character.Stamp()
    if not result.serial then return refused("unknown", "offline") end
    if kind == "wait" then
        cost.seconds, effects.elapsed = a.seconds, a.seconds
        return result
    elseif kind == "defer" then
        effects.deferred = a.quest
        return result
    end

    -- The resolver sees a separate copy. Its facts must cover this exact
    -- method, location, quantity, restrictions and current character.
    if type(inspect) ~= "function" then return refused("unknown", "evidence") end
    local facts = inspect(request(a), token)
    if not plain(facts) or facts.current ~= true then return refused("unknown", "stale") end
    local blocked, missing
    local function gate(pass, code)
        if pass == false then blocked = blocked or code
        elseif pass ~= true then missing = missing or code end
    end
    local function absent(flag, code)
        if flag == true then gate(false, code)
        elseif flag ~= false then gate(nil, code) end
    end
    local function enough(have, need, code)
        if whole(have) and whole(need) then gate(have >= need, code)
        else gate(nil, code) end
    end
    local observed = {}
    local function read(domain, id)
        local value = ns.Character.Read(domain, id)
        if value.state ~= "known" and value.state ~= "partial" then
            gate(nil, domain)
            return {}
        end
        observed[#observed + 1] = value
        return value
    end
    needs.available = true
    gate(facts.available, "unavailable")
    if a.quest then
        needs.lossClear = true
        gate(facts.lossClear, "loss")
    end

    if kind == "accept" then
        local log = read("log")
        needs.logSlots, effects.logSlots, effects.activate = 1, 1, a.quest
        -- A zero cap can be spurious. Never substitute a constant or count
        -- visible rows (which include headers) as occupied quest slots.
        if facts.logComparable == true and whole(log.quests) then
            if positive(log.standardCap) then gate(log.quests < log.standardCap, "logFull")
            else gate(nil, "logCap") end
            if positive(log.overallCap) then gate(log.quests < log.overallCap, "logFull")
            else gate(nil, "logCap") end
        else
            gate(nil, "logScope")
        end
        local flags = read("flags", a.quest)
        absent(flags.active, "active")
        if flags.removed and facts.retake ~= true then gate(false, "removed") end
        absent(flags.sessionDisabled, "disabled")
        local row = ns.Ledger.Lookup(a.quest, certify)
        needs.canAccept = true
        gate(row and row.canAccept, "eligibility")
    elseif kind == "turnIn" or a.objective then
        local q = read("quest", a.quest)
        needs.active = a.quest
        gate(q.active, "notActive")
        absent(q.failed, "failed")
        absent(read("flags", a.quest).sessionDisabled, "disabled")
        if kind == "turnIn" then
            needs.ready, effects.logSlots, effects.complete = true, -1, a.quest
            gate(q.ready, "notReady")
            if q.complete ~= true or not q.objectives then gate(nil, "conflict") end
        else
            -- Only a current active quest and a confirmed target-to-row link
            -- can support an attempt. Never award progress on publication.
            needs.objective = a.objective
            gate(facts.matches, "target")
            local obj = q.objectives and q.objectives[a.objective]
            if not obj then gate(nil, "objective")
            elseif (kind == "kill" and obj.type ~= "monster") or (kind == "loot" and obj.type ~= "item") then
                gate(nil, "objectiveType")
            elseif obj.finished or (positive(obj.need) and obj.have >= obj.need) or q.ready then
                gate(false, "finished")
            elseif obj.finished ~= false or q.ready ~= false or q.complete ~= false then gate(nil, "objective") end
            if obj and positive(obj.need) then needs.objectiveTotal = obj.need end
            effects.attempt = a.objective
        end
    elseif kind == "travel" then
        absent(read("travel").onTaxi, "inTransit")
        effects.destination = { map = a.map, x = a.x, y = a.y }
    elseif kind == "group" then
        local size = read("group").size
        if whole(size) then gate(size < a.members, "groupReady") else gate(nil, "groupSize") end
        effects.members = a.members
    end

    if a.skill then
        local rank = read("skill", a.skill).rank
        if positive(facts.minRank) then
            needs.rank = facts.minRank
            enough(rank, needs.rank, "rank")
        else gate(nil, "rank") end
    end
    if kind == "craft" then
        local recipe = read("recipe", a.spell)
        gate(recipe.spellKnown, "recipe")
        gate(recipe.professionLearned, "profession")
    elseif kind == "buy" then
        enough(facts.stock, a.quantity, "stock")
    end

    -- Needs are totals for this action. Never count bank samples or assume
    -- spending reagents frees a usable slot before receiving the result.
    if kind == "craft" or kind == "turnIn" or kind == "accept" or kind == "useItem" then
        local inputs = facts.inputs
        if not plain(inputs) then
            gate(nil, "inputs")
            inputs = {}
        end
        local ids = {}
        for id, count in next, inputs do
            if #ids >= 16 or not positive(id) or not positive(count) then return refused("invalid", "inputs") end
            ids[#ids + 1], needs.items[id] = id, count
        end
        table.sort(ids)
        effects.consume = {}
        for _, id in ipairs(ids) do effects.consume[id] = needs.items[id] end
        if kind == "useItem" and not needs.items[a.item] then
            needs.items[a.item] = 1 -- reusable item
            ids[#ids + 1] = a.item
        end
        for _, id in ipairs(ids) do enough(read("item", id).count, needs.items[id], "items") end
    end

    if a.quantity then
        local slots = actions.BagSlots(a.quantity, facts.stackSize, facts.stackRoom)
        if slots then needs.bagSlots = slots else gate(nil, "stack") end
        effects.receive = { item = a.item, quantity = a.quantity }
    elseif a.quest then
        -- Includes starter items and selected rewards, even when zero.
        if whole(facts.slots) then needs.bagSlots = facts.slots else gate(nil, "slots") end
    end
    if needs.bagSlots > 0 then enough(facts.freeSlots, needs.bagSlots, "bagsFull") end
    effects.bagSlots = needs.bagSlots

    if whole(facts.copper) then
        cost.copper = facts.copper
        gate(cost.copper <= ns.Settings.Cap(cost.copper), "budget")
        if cost.copper > 0 then enough(read("money").copper, cost.copper, "money") end
    else gate(nil, "price") end
    if time(facts.seconds) then cost.seconds = facts.seconds
    elseif facts.seconds == nil then cost.seconds = "unknown"
    else return refused("invalid", "time") end
    if facts.remaining ~= nil then
        if time(facts.remaining) and time(cost.seconds) then gate(cost.seconds <= facts.remaining, "deadline")
        else gate(nil, "deadline") end
    end

    if blocked then return refused("blocked", blocked) end
    if missing then return refused("unknown", missing) end
    if a.quest and (facts.serial ~= result.serial or facts.at ~= result.at) then
        return refused("unknown", "stale")
    end
    local why, denied = ns.Recovery.Guard(a, facts, read, needs, result.at)
    if why then return refused(denied and "blocked" or "unknown", why) end
    if missing then return refused("unknown", missing) end
    for _, value in ipairs(observed) do
        if not ns.Character.Current(value) then return refused("unknown", "stale") end
    end
    if not ns.Recovery.Current(result) then return refused("unknown", "stale") end
    return result
end

function actions.Check(input, inspect, token, certify)
    local ok, result = pcall(check, input, inspect, token, certify)
    if ok then return result end
    return refused("unknown", "unreadable")
end

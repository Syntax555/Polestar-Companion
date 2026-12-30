-- Advisory only. Review a small, explicitly scoped bill of consumables.
-- No catalog walks, market searches, purchases or profession changes.
local _, ns = ...
local materials = {}
ns.Materials = materials

local function whole(n)
    return type(n) == "number" and n >= 0 and n <= 9007199254740991 and n % 1 == 0
end
local function id(n) return whole(n) and n > 0 and n <= 2147483647 end
local function seconds(n) return type(n) == "number" and n >= 0 and n < math.huge end
local function plain(t) return type(t) == "table" and getmetatable(t) == nil end

local function list(t, limit)
    if not plain(t) then return false end
    local n = 0
    for i in next, t do
        if not id(i) or i > limit then return false end
        n = n + 1
    end
    for i = 1, n do if not plain(t[i]) then return false end end
    return true
end

local function keys(t)
    local result = {}
    for key in next, t do result[#result + 1] = key end
    table.sort(result)
    return result
end

local function demand(needs)
    if not list(needs, 16) or #needs == 0 then return end
    local totals, claims = {}, {}
    for _, row in ipairs(needs) do
        local q, slot, item, count = row.quest, row.slot, row.item, row.count
        if row.kind ~= "item" or not id(q) or not id(slot) or slot > 64 or not id(item) or not id(count) then return end
        claims[q] = claims[q] or {}
        if claims[q][slot] then return end
        claims[q][slot] = { item = item, count = count }
        totals[item] = (totals[item] or 0) + count
        if not id(totals[item]) then return end
    end
    return totals, claims
end

local function read(kind, key)
    local value = ns.Character.Read(kind, key)
    if ns.Character.Current(value) then return value end
    return {}
end

local function exchange(item, offer)
    local binding = item.binding
    if item.questItem == true or item.class == 12 or binding == 1 or binding == 4 or offer.bound == true then
        return "bound", "blocked"
    end
    if item.exchangeAllowed == false then return "exchange", "blocked" end
    if (item.questItem ~= nil and item.questItem ~= false) or (offer.bound ~= nil and offer.bound ~= false)
        or not whole(item.class) or (binding ~= 0 and binding ~= 2 and binding ~= 3)
        or item.exchangeAllowed ~= true or (offer.kind == "trade" and offer.bound ~= false) then
        return "exchange"
    end
end

local function listing(run, item, o)
    if o.evidence ~= "observed" or o.item ~= item.id or not id(o.session) or o.session ~= ns.Character.AuctionStamp()
        or o.complete ~= true or not whole(o.observed) or not whole(o.expires)
        or run.at < o.observed or run.at >= o.expires then return "listing" end
    if o.copper == 0 or not ((o.priceKind == "unit" and o.lot == 1)
        or (o.priceKind == "stack" and o.lot == o.stock)) then return "buyout" end
end

-- Return a reason on rejection. Missing evidence is never a zero price,
-- a trade permission, an unlimited stock count or a future skill rank.
local function check(run, item, o, method)
    local kind = o.kind
    if o.current ~= true then return "stale" end
    if o.available ~= true then return "availability", o.available == false and "blocked" or nil end
    if o.safe ~= true then return "safety", o.safe == false and "blocked" or nil end
    if not id(o.lot) or not whole(o.copper) or (o.currency ~= nil and o.currency ~= "copper")
        or (kind ~= "craft" and o.inputs ~= nil) then return "price" end
    if (kind == "vendor" or kind == "trade") and o.complete ~= true then return "partial" end
    if kind == "craft" or kind == "gather" or o.skill ~= nil or o.minRank ~= nil then
        if not id(o.skill) or not id(o.minRank) then return "skill" end
        local rank = read("skill", o.skill).rank
        if not whole(rank) then return "skill" end
        if rank < o.minRank then return "rank", "blocked" end
    end
    if not seconds(o.seconds) or not seconds(o.uncertainty) then return "time" end
    local leg = id(o.leg) and run.legs[o.leg]
    if not plain(leg) or not seconds(leg.travel) or not seconds(leg.overlap)
        or leg.overlap > leg.travel then return "travel" end
    method.leg, method.travel, method.overlap = o.leg, leg.travel, leg.overlap
    if kind == "auction" or kind == "trade" then
        local reason, state = exchange(item, o)
        if reason then return reason, state end
        if kind == "auction" then
            reason = listing(run, item, o)
            if reason then return reason end
        end
    elseif kind == "vendor" then
        if not id(o.vendor) then return "vendor" end
    elseif kind == "bank" then
        local bank = ns.Character.Read("bank", item.id)
        if not ns.Character.Current(bank) then return "staleBank" end
        if bank.usable ~= true or o.lot ~= 1 then return "bank" end
        method.stock = bank.count
    elseif kind == "craft" then
        if not id(o.spell) or not plain(o.inputs) then return "recipe" end
        local known = read("recipe", o.spell)
        if known.spellKnown == false or known.professionLearned == false then return "recipe", "blocked" end
        if known.spellKnown ~= true or known.professionLearned ~= true then return "recipe" end
        local n = 0
        for reagent, units in next, o.inputs do
            n = n + 1
            if n > 8 or not id(reagent) or not id(units) then return "inputs" end
            method.inputs[reagent] = units
        end
        if n == 0 then return "inputs" end
    elseif kind ~= "gather" and kind ~= "drop" and kind ~= "reward" then return "method" end
    if kind ~= "bank" then method.stock = o.stock end
    if not whole(method.stock) then return "stock" end
    if method.stock < o.lot then return "stock", "blocked" end
end

-- Only a fully funded plan escapes the search. Rejections are diagnostics
-- for individual alternatives, including branches that did not win.
local function note(report, item, key, reason, state)
    local rejected = report.rejected
    rejected[item] = rejected[item] or {}
    local rows = rejected[item]
    if not rows[key] or state ~= "blocked" then
        rows[key] = { reason = reason, state = state or "unknown" }
    end
    if state ~= "blocked" then report.uncertain = true end
end

-- Reverse postorder puts every consuming parent before its ingredients,
-- including items requested both as quest supplies and as recipe inputs.
local function catalog(run, totals, inspect, report)
    local seen, visiting, order, count = {}, {}, {}, 0
    local function visit(item, depth)
        if visiting[item] then return "cycle" end
        if seen[item] then return end
        if depth > 6 then return "depth" end
        count = count + 1
        if count > 16 then return "scope" end
        local row = { item = item, choices = {} }
        seen[item], visiting[item] = true, true
        local ok, info = pcall(inspect, item)
        local bags = read("item", item).count
        if not ok or not plain(info) or info.id ~= item or info.current ~= true or not whole(bags)
            or not whole(info.keep) or info.keep > bags then
            note(report, item, 0, "inventory")
        else
            row.bags, row.stackSize, row.stackRoom = bags - info.keep, info.stackSize, info.stackRoom
            if not list(info.offers, 6) then return "scope" end
            local byKey, bank = {}, false
            for _, o in ipairs(info.offers) do
                if not id(o.key) or byKey[o.key] or (o.kind == "bank" and bank) then return "scope" end
                if o.kind == "bank" then bank = true end
                byKey[o.key] = o
            end
            for _, k in ipairs(keys(byKey)) do
                local o = byKey[k]
                local method = { key = k, kind = o.kind, lot = o.lot, copper = o.copper, seconds = o.seconds,
                    uncertainty = o.uncertainty, vendor = o.vendor, skill = o.skill, spell = o.spell, inputs = {} }
                local why, state
                if o.kind == "auction" and not ns.Settings.Get("ah") then
                    why, state = "auctionDisabled", "blocked"
                elseif o.kind == "auction" and o.evidence == "estimate" then
                    why = "estimate"
                    if whole(o.copper) and id(o.lot) then
                        local estimates = report.estimates
                        estimates[#estimates + 1] = { item = item, key = k, label = "estimate", lot = o.lot, copper = o.copper }
                    end
                else
                    why, state = check(run, info, o, method)
                end
                if not why and o.kind == "craft" then
                    for _, reagent in ipairs(keys(method.inputs)) do
                        why = visit(reagent, depth + 1)
                        if why == "scope" then return why end
                        if why then break end
                    end
                end
                if why then note(report, item, k, why, state)
                else row.choices[#row.choices + 1] = method end
            end
            if #info.offers == 0 then row.noSource = true end
        end
        visiting[item] = nil
        order[#order + 1] = row
    end
    for _, item in ipairs(keys(totals)) do
        if visit(item, 1) then return end
    end
    return order
end

local function better(cost, best)
    if not best then return true end
    for _, field in ipairs({ "score", "copper", "uncertainty", "slots" }) do
        if cost[field] ~= best[field] then return cost[field] < best[field] end
    end
    return false -- canonical traversal breaks exact ties
end

local function price(run, money, cost, m, lots, newSlots, shared)
    local copper = cost.copper + m.copper * lots
    if not whole(copper) or copper > ns.Settings.Cap(run.budget) then return nil, "budget", "blocked" end
    if copper > 0 and not whole(money) then return nil, "money" end
    if copper > 0 and copper > money then return nil, "money", "blocked" end
    if not newSlots then return nil, "stack" end
    local slots = cost.slots + newSlots
    if slots > run.freeSlots then return nil, "capacity", "blocked" end
    local work = cost.work + m.seconds * lots
    local travel = cost.travel + (shared and 0 or m.travel)
    local overlap = cost.overlap + (shared and 0 or m.overlap)
    local risk = cost.uncertainty + m.uncertainty * lots
    local elapsed = work + (travel - overlap)
    local score = elapsed + risk + copper * run.secondsPerCopper
    if not seconds(score) then return nil, "cost" end
    return { work = work, travel = travel, overlap = overlap, seconds = elapsed, copper = copper,
        uncertainty = risk, score = score, slots = slots }
end

-- Try whole lots and mixtures within the declared scope. Share one budget,
-- one pool of compatible slots and one charge per independently verified leg.
-- Keep inputs reserved through the peak, even if a craft could free a slot.
local function search(run, order, need, report)
    local money = read("money").copper
    local steps, trips, allocation = {}, {}, {}
    local function solve(index, choice, received, cost)
        if report.limited then return end
        if index == 0 then
            if better(cost, report.cost) then
                report.cost, report.steps, report.items = cost, {}, {}
                for i = #steps, 1, -1 do report.steps[#report.steps + 1] = steps[i] end
                for item, row in next, allocation do report.items[item] = row end
            end
            return
        end
        local row = order[index]
        local item = row.item
        local required = need[item] or 0
        if required == 0 then return solve(index - 1, 1, 0, cost) end
        if not row.bags then return end
        local deficit = required - row.bags - received
        if deficit <= 0 then
            allocation[item] = { required = required, carried = math.min(required, row.bags),
                incoming = received, surplus = -deficit }
            solve(index - 1, 1, 0, cost)
            allocation[item] = nil
            return
        end
        local m = row.choices[choice]
        if not m then
            if row.noSource then note(report, item, 0, "source")
            elseif #row.choices > 0 then note(report, item, 0, "shortfall", "blocked") end
            return
        end
        local maximum = math.min(math.ceil(deficit / m.lot), math.floor(m.stock / m.lot))
        -- The last method must cover the entire residual demand.
        local minimum = choice == #row.choices and math.ceil(deficit / m.lot) or 1
        if maximum < minimum then note(report, item, m.key, "stock", "blocked") end
        local before = received == 0 and 0 or ns.Actions.BagSlots(received, row.stackSize, row.stackRoom)
        for lots = maximum, minimum, -1 do
            if report.attempts >= 128 then report.limited = true return end
            report.attempts = report.attempts + 1
            local units = lots * m.lot
            local after = ns.Actions.BagSlots(received + units, row.stackSize, row.stackRoom)
            local extra = after and before and after - before
            local shared = trips[m.leg]
            local nextCost, why, state = price(run, money, cost, m, lots, extra, shared)
            local inputs = {}
            if nextCost then
                for reagent, n in next, m.inputs do
                    inputs[reagent] = n * lots
                    if not id((need[reagent] or 0) + inputs[reagent]) then
                        why = "quantity"
                        break
                    end
                end
            end
            if why then
                note(report, item, m.key, why, state)
            elseif not report.cost or nextCost.score <= report.cost.score then
                for reagent, n in next, inputs do need[reagent] = (need[reagent] or 0) + n end
                trips[m.leg] = true
                steps[#steps + 1] = { item = item, key = m.key, kind = m.kind, lots = lots, quantity = units,
                    copper = m.copper * lots, leg = m.leg, inputs = inputs, vendor = m.vendor,
                    spell = m.spell, skill = m.skill }
                solve(index, choice + 1, received + units, nextCost)
                steps[#steps], trips[m.leg] = nil, shared
                for reagent, n in next, inputs do need[reagent] = need[reagent] - n end
                if report.limited then return end
            end
        end
        if choice < #row.choices then solve(index, choice + 1, received, cost) end
    end
    solve(#order, 1, 0, { score = 0, seconds = 0, work = 0, travel = 0, overlap = 0,
        copper = 0, uncertainty = 0, slots = 0 })
end

local function plan(needs, run, inspect)
    local totals, claims = demand(needs)
    if not totals or not plain(run) or not whole(run.budget) or not seconds(run.secondsPerCopper)
        or not whole(run.freeSlots) or not plain(run.legs) or type(inspect) ~= "function" then
        return nil, "scope"
    end
    local serial, at = ns.Character.Stamp()
    if not serial or serial ~= run.serial or at ~= run.at then return nil, "stale" end
    if run.safe ~= true then return nil, "safety" end
    local report = { mode = "advisory", claims = claims, attempts = 0, limited = false, rejected = {}, estimates = {} }
    local order = catalog(run, totals, inspect, report)
    if not order then return nil, "scope" end
    search(run, order, totals, report)
    local latest, checkedAt = ns.Character.Stamp()
    if serial ~= latest or at ~= checkedAt then return nil, "changed" end
    report.state = report.cost and "feasible" or (report.uncertain or report.limited) and "unknown" or "blocked"
    return report
end

function materials.Plan(needs, run, inspect)
    local ok, report, why = pcall(plan, needs, run, inspect)
    if ok then return report, why end
    return nil, "unreadable"
end

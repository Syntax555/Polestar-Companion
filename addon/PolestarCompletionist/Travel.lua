-- Compare an explicit shortlist. Polestar estimates time, never access.
local _, ns = ...
local travel = {}
ns.Travel = travel

local function whole(n)
    return type(n) == "number" and n >= 0 and n <= 9007199254740991 and n % 1 == 0
end
local function id(n) return whole(n) and n > 0 and n <= 2147483647 end
local function seconds(n) return type(n) == "number" and n >= 0 and n < math.huge end
local function plain(t) return type(t) == "table" and getmetatable(t) == nil end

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

local function read(kind, key)
    local value = ns.Character.Read(kind, key)
    if ns.Character.Current(value) then return value end
    return {}
end

local function access(site, who)
    if site.current ~= true then return "stale" end
    if site.hostile == true then return "hostile", "blocked" end
    if site.hostile ~= false then return "hostility" end
    if site.faction ~= nil then
        if not who.faction or (site.faction ~= "Alliance" and site.faction ~= "Horde") then return "faction" end
        if site.faction ~= who.faction then return "faction", "blocked" end
    end
    if site.classID ~= nil then
        if not id(site.classID) or not who.classID then return "class" end
        if site.classID ~= who.classID then return "class", "blocked" end
    end
    if site.race ~= nil then
        if not who.raceToken or type(site.race) ~= "string" then return "race" end
        if site.race ~= who.raceToken then return "race", "blocked" end
    end
    if site.access ~= true then return "access", site.access == false and "blocked" or nil end
end

local function capability(leg, ctx, trip)
    local k = leg.kind
    if k == "walk" then return end
    if k == "mount" then
        local mount = read("mount", leg.mount)
        if mount.collected == false or mount.usable == false then return "mount", "blocked" end
        if not mount.collected or not mount.usable then return "mount" end
    elseif k == "flight" then
        if not id(leg.origin) or not id(leg.destination) or leg.origin == leg.destination then return "nodes" end
        local known = read("taxi", leg.network).discovered
        if not known then return "nodes" end
        if known[leg.origin] == false or known[leg.destination] == false then return "undiscovered", "blocked" end
        if not known[leg.origin] or not known[leg.destination] then return "nodes" end
    elseif k == "boat" or k == "tram" or k == "zeppelin" or k == "airship" then
        -- A missing restriction is not evidence that a service is neutral.
        if not leg.faction and leg.neutral ~= true then return "faction" end
        if leg.faction and leg.neutral == true then return "faction" end
        if not seconds(leg.wait) then return "schedule" end
        trip.delay = leg.wait
    elseif k == "portal" then
        if leg.open ~= true then return "portal", leg.open == false and "blocked" or nil end
    elseif k == "hearth" or k == "teleport" then
        if ctx.timed ~= false then return "timer", ctx.timed == true and "blocked" or nil end
        -- Only one personal return per alternative. Do not spend the same
        -- cooldown or reagent twice, or project a second cast from here.
        if trip.personal then return "repeatCast" end
        trip.personal = true
        if k == "hearth" then
            if not ctx.bind or not leg.bind or leg.uniqueBind ~= true then return "bind" end
            if ctx.bind ~= leg.bind then return "bind", "blocked" end
            local held = read("item", 6948).count
            if not held then return "stone" end
            if held == 0 then return "stone", "blocked" end
            local wait = read("hearth").wait
            if not seconds(wait) then return "cooldown" end
            trip.delay = math.max(0, wait - trip.seconds)
        else
            if not id(leg.classID) then return "class" end
            local spell = read("teleport", leg.spell)
            if spell.known == false or spell.usable == false or leg.ready == false then return "spell", "blocked" end
            if not spell.known or not spell.usable or leg.ready ~= true then return "spell" end
            if leg.reagent ~= nil then
                if not id(leg.quantity) or not whole(leg.reserved) then return "reagent" end
                local count = read("item", leg.reagent).count
                if not count then return "reagent" end
                if count - leg.reserved < leg.quantity then return "reagent", "blocked" end
            elseif leg.freeCast ~= true then return "reagent" end
        end
    else return "mode" end
end

local function evaluate(route, ctx, trip)
    local count = list(route.legs, 4)
    if not count or count == 0 or route.connected ~= true then return "connection" end
    local place = ctx.map
    for i, leg in ipairs(route.legs) do
        if not id(leg.to) or leg.from ~= place then return "connection" end
        local why, state = access(leg, ctx.who)
        if why then return why, state end
        if not whole(leg.copper) then return "fare" end
        trip.copper = trip.copper + leg.copper
        if not whole(trip.copper) then return "fare" end
        if trip.copper > ctx.budget then return "budget", "blocked" end
        if trip.copper > 0 and not whole(ctx.money) then return "money" end
        if trip.copper > 0 and trip.copper > ctx.money then return "money", "blocked" end
        trip.delay = 0
        why, state = capability(leg, ctx, trip)
        if why then return why, state end
        local duration = leg.seconds
        if leg.useNav ~= nil and type(leg.useNav) ~= "boolean" then return "estimate" end
        if leg.useNav == true then
            -- The public API returns no leg breakdown. Only use a quote
            -- for one independently verified matching journey.
            if count ~= 1 or leg.to ~= ctx.city.map or route.navMatch ~= true
                or leg.kind ~= "walk" or duration ~= nil then return "estimate" end
            if not ctx.quoted then
                ctx.quoted = true
                ctx.estimate, ctx.reason = ns.EstimateTravel(ctx.city.map, ctx.city.x, ctx.city.y)
            end
            if not ctx.estimate then return ctx.reason end
            duration = ctx.estimate
        end
        if not seconds(duration) or (duration == 0 and (leg.kind ~= "walk" or place ~= leg.to
            or leg.atAnchor ~= true)) then return "duration" end
        trip.legs[i] = { kind = leg.kind, from = place, to = leg.to, seconds = duration,
            wait = trip.delay, copper = leg.copper, estimated = leg.useNav == true }
        local detail = trip.legs[i]
        if leg.kind == "flight" then detail.origin, detail.destination = leg.origin, leg.destination
        elseif leg.kind == "teleport" then detail.spell = leg.spell
        elseif leg.kind == "mount" then detail.mount = leg.mount end
        trip.seconds = trip.seconds + trip.delay + duration
        place = leg.to
    end
    if place ~= ctx.city.map then return "destination" end
    trip.total = trip.seconds + ctx.work
    trip.score = trip.total + trip.copper * ctx.preference
    if not seconds(trip.score) then return "cost" end
    if ctx.limit and trip.total > ctx.limit then return "deadline", "blocked" end
    trip.delay, trip.personal = nil, nil
end

local function better(a, b)
    if not b or a.score ~= b.score then return not b or a.score < b.score end
    if a.copper ~= b.copper then return a.copper < b.copper end
    return a.key < b.key
end

-- Internal helper for the stamped city review. The city's work and
-- spending compete with every alternative for the same resources.
function travel.Compare(run, work, copper)
    local city, routes = run.city, run.routes
    local n = list(routes, 8)
    if not n or not plain(city) or not id(city.map) or not seconds(city.x) or city.x > 1
        or not seconds(city.y) or city.y > 1 or city.x + city.y == 0
        or not seconds(work) or not whole(copper) or not whole(run.budget)
        or not seconds(run.secondsPerCopper) or (run.limit ~= nil and not seconds(run.limit)) then
        return nil, "scope"
    end
    local who, position, state = read("identity"), read("map"), read("travel")
    local ctx = { who = who, map = position.uiMapID, bind = state.bind, timed = run.timed,
        city = city, money = read("money").copper, budget = ns.Settings.Cap(run.budget), limit = run.limit,
        preference = run.secondsPerCopper, work = work }
    local reason, status = access(city, who)
    if reason then return { state = status or "unknown", reason = reason } end
    if state.onTaxi == true then return { state = "blocked", reason = "inTransit" } end
    if state.combat ~= false or state.onTaxi ~= false or not position.x or not position.y then
        return { state = "unknown", reason = "position" }
    end
    local best, alternatives, uncertain = nil, {}, n == 0
    for _, route in ipairs(routes) do
        local key = route.key
        if not id(key) or alternatives[key] ~= nil then return nil, "scope" end
        local trip = { key = key, seconds = 0, copper = copper, legs = {} }
        local why, disposition = evaluate(route, ctx, trip)
        if why then
            alternatives[key] = { state = disposition or "unknown", reason = why }
            if not disposition then uncertain = true end
        else
            alternatives[key] = { state = "feasible", total = trip.total, copper = trip.copper, score = trip.score }
            if better(trip, best) then best = trip end
        end
    end
    return { state = best and "feasible" or uncertain and "unknown" or "blocked",
        route = best, alternatives = alternatives, reason = n == 0 and "noRoute" or nil }
end

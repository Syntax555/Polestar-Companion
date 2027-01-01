-- Private adapter for the reviewed Polestar 0.5.1 QuestDB schema 2.
-- The host owns loading, lazy decoding and cache lifetime.
local _, ns = ...
local enabled = true
local pack = "Polestar_QuestDB"
local access = {}
ns.QuestData = access

local function reader()
    if not enabled or ns.PrivateDisabled then return "disabled" end
    local host = _G.Polestar
    if not host or not host.QuestDB then return "missing" end
    local q = host.QuestDB
    if host.version ~= "0.5.1" or not host.API or host.API.version ~= 1
        or q.ADDON ~= pack or q.FollowUpsReady ~= nil
        or type(q.IsLoaded) ~= "function" or type(q.IsEnabled) ~= "function"
        or type(q.QuestRecord) ~= "function" then return "incompatible" end

    -- MapFrames registers metadata before Quests, Npcs, Objects and Items.
    -- Only the second return confirms that the client finished loading.
    local api = _G.C_AddOns
    local loading, loaded = api.IsAddOnLoaded(pack)
    if loaded == false then return loading and "loading" or "unloaded" end
    if loaded ~= true or q.IsLoaded() ~= true then return "unknown" end
    local active = q.IsEnabled()
    if active == false then return "disabled" end
    if active ~= true then return "unknown" end
    local meta, f = q._data.meta, q.F
    if api.GetAddOnMetadata(pack, "Version") ~= "0.5.1"
        or meta.schema ~= 2 or meta.quests ~= 6197 or meta.npcs ~= 5864
        or meta.objects ~= 1231 or meta.items ~= 3146
        or f.TITLE ~= 1 or f.PRE ~= 10 or f.EXCL ~= 11 or f.PRE_ALL ~= 17 or f.DONE_BY ~= 21 then
        return "incompatible"
    end
    return "ready", q
end

function access.Status()
    local ok, state = pcall(reader)
    return ok and state or "unknown"
end

-- Presence only. Never call a cold index or register a tooltip for a report.
function access.Features()
    local _, q = reader()
    if not q then return end
    local hooks = _G.Polestar.Hooks
    return { catalog = type(q.QuestIds) == "function", items = type(q.ItemQuests) == "function"
        and q.F.OBJ == 12 and q.F.ITEMS == 19 and q.F.START_ITEM == 9,
        tips = type(hooks) == "table" and type(hooks.ItemLines) == "function" and type(hooks.AddLine) == "function" }
end

local function valid(id)
    return type(id) == "number" and id > 0 and id <= 2147483647 and id % 1 == 0
end

-- Borrow the host's ordered IDs only for a visible dashboard scan. Never
-- expose the shared array. Reject holes, duplicates and changes of host.
function access.Catalog()
    local state, q = reader()
    if not q then return nil, state end
    if type(q.QuestIds) ~= "function" then return nil, "incompatible" end
    local ids = q.QuestIds()
    assert(type(ids) == "table" and #ids == 6197)
    return {
        count = #ids, outside = 396, -- reviewed Phase 05 union, no supplemental IDs bundled
        current = function()
            local ok, current = pcall(function()
                local _, host = reader()
                return host == q and q.QuestIds() == ids and #ids == 6197
            end)
            return ok and current
        end,
        at = function(i)
            local id = ids[i]
            assert(valid(id) and (i == 1 or id > ids[i - 1]))
            return id
        end,
    }
end

-- Query-owned arrays. Reject sparse or oversized groups before exposing any field.
local function group(value, owner, limit, check)
    check = check or valid
    if value == nil then return {} end
    if check(value) and value ~= owner then return { value } end
    assert(type(value) == "table")
    local ids, seen, count = {}, {}, 0
    for index, id in next, value do
        assert(valid(index) and index <= limit and check(id) and id ~= owner and not seen[id])
        seen[id], ids[index], count = true, id, count + 1
    end
    assert(count > 0)
    for i = 1, count do assert(ids[i]) end
    table.sort(ids)
    return ids
end

-- Positive references are NPCs, negative references are objects. A malformed
-- alternative cannot waive a starter item requirement.
local function actor(ref)
    return type(ref) == "number" and (valid(ref) or valid(-ref))
end

local function lookup(id, gates)
    if not valid(id) then return nil, "invalid" end
    local state, q = reader()
    if not q then return nil, state end
    local r, f = q.QuestRecord(id), q.F
    if r == nil then return nil, "unresolved" end
    assert(type(r) == "table" and type(r[f.TITLE]) == "string")
    local row = {
        id = id, source = pack, schema = 2,
        any = group(r[f.PRE], id, 40), all = group(r[f.PRE_ALL], id, 19),
        closedBy = group(r[f.EXCL], id, 12), doneBy = group(r[f.DONE_BY], id, 1),
    }
    if gates then
        assert(f.MIN == 3 and f.RACES == 4 and f.CLASSES == 5 and f.FACTION == 6 and f.START == 7
            and f.START_ITEM == 9 and f.ZONE == 13 and f.SKILL == 15 and f.HOLIDAY == 16
            and f.RACE_HIGH == 18 and f.LIMIT == 20)
        -- Zero means no timer in this loaded record only. Never default an
        -- unavailable reader or an unresolved quest to untimed.
        assert(r[f.LIMIT] == nil or valid(r[f.LIMIT]))
        row.timeLimit = r[f.LIMIT] or 0
        row.starterItems = group(r[f.START_ITEM], nil, 2)
        row.itemOnly = #row.starterItems > 0 and #group(r[f.START], nil, 12, actor) == 0
        for key, index in pairs({ minLevel = f.MIN, classes = f.CLASSES, zone = f.ZONE,
                                  skill = f.SKILL, holiday = f.HOLIDAY }) do
            assert(r[index] == nil or valid(r[index]))
            row[key] = r[index]
        end
        local low, high, side = r[f.RACES], r[f.RACE_HIGH], r[f.FACTION]
        if low ~= nil or high ~= nil then
            assert(type(low) == "number" and low >= 0 and low < 2 ^ 32 and low % 1 == 0)
            assert(type(high) == "number" and high >= 0 and high < 4 and high % 1 == 0)
            row.races = low + high * 2 ^ 32
        end
        assert(side == nil or side == 0 or side == 1 or side == 2)
        row.side = ({ "A", "H" })[side]
    end
    return row, "ok"
end

-- Count outcomes only. Do not retain the requested ID, row or exception.
local misses, failures = 0, 0
function access.Gaps() return misses, failures end

function access.Lookup(id, gates)
    local ok, row, reason = pcall(lookup, id, gates)
    if not ok or reason == "unknown" then
        failures = failures + 1
        return nil, "unknown"
    end
    if reason == "unresolved" then misses = misses + 1 end
    return row, reason
end

-- Let the pinned host map class and race tokens, including faction-dependent
-- Skyborne bits. Ignore its level and faction defaults.
function access.Bits(identity)
    local ok, class, race = pcall(function()
        local _, q = reader()
        local ctx = q.PlayerContext({ class = identity.classToken, race = identity.raceToken,
            faction = identity.faction, level = identity.level })
        return ctx.classBit, ctx.raceBit or (ctx.raceHigh and ctx.raceHigh * 2 ^ 32)
    end)
    if ok then return class, race end
end

-- ItemQuests returns nil both during the host's sliced build and for a miss.
-- Only a positive result can establish a set of links.
function access.ItemLinks(item)
    local ok, links = pcall(function()
        local _, q = reader()
        assert(valid(item) and q.F.OBJ == 12 and q.F.ITEMS == 19 and q.F.START_ITEM == 9)
        local ids = q.ItemQuests(item)
        assert(type(ids) == "table")
        local rows = {}
        for _, quest in ipairs(group(ids, nil, 64)) do
            local r = q.QuestRecord(quest)
            local obj = r[12] or {}
            local last, found = 0, false
            -- Triples can have missing IDs or counts. Never use # on this array.
            for k in next, obj do
                assert(valid(k) and k <= 192)
                last = math.max(last, k)
            end
            for i = 1, last, 3 do
                assert(valid(obj[i]) and obj[i] <= 5)
                if obj[i] == 2 and obj[i + 1] == item then
                    local count = obj[i + 2]
                    assert(count == nil or valid(count))
                    rows[#rows + 1] = { quest = quest, slot = (i + 2) / 3, role = "objective", count = count }
                    found = true
                end
            end
            for _, field in ipairs({ 9, 19 }) do
                for _, id in ipairs(group(r[field], nil, 64)) do
                    if id == item then
                        rows[#rows + 1] = { quest = quest, role = field == 9 and "starter" or "provided" }
                        found = true
                    end
                end
            end
            assert(found and #rows <= 64)
        end
        return rows
    end)
    if ok then return links end
end

-- Polestar owns tooltip filtering, hook installation and duplicate suppression.
function access.ItemLines(callback)
    local _, q = reader()
    if not q then return end
    local h = _G.Polestar.Hooks
    assert(type(h.AddLine) == "function")
    local function draw(tip, _, item)
        if valid(item) then
            local ok, line = pcall(callback, item)
            if ok and line then h.AddLine(tip, line, nil, 0.4, 0.9, 1) end
        end
    end
    if h.ItemLines(ns, draw) == true then
        return function() h.ItemLines(ns, nil) end
    end
end

-- Explicit advisory only. No login work, event subscriptions or character state.
local _, ns = ...
local enabled = true -- Build-time switch for the private 0.5.1 reader.
local messages = {
    enUS = {
        usage = "Use /pcchoice <ID> [ID] with one or two different quest IDs.",
        unknown = "Choice unknown. Quest data missing or incompatible. This check needs the Polestar 0.5.1 Codex and language data ready.",
        mutual = "Quest %d may be mutually exclusive with %s. Choose before accepting.",
        incoming = "Quest %d may close if you accept any of these quests — %s. No reverse closure listed.",
        held = "Check quest %d before turning in %d. The Codex lists %d as required in your log.",
        none = "No matching choice or active quest requirement found.",
        single = "Other risks unknown. To see what %d might close, compare it with another quest using /pcchoice %d <ID>.",
        pair = "Other risks unknown.",
    },
    deDE = {
        usage = "Verwende /pcchoice <ID> [ID] mit einer Quest-ID oder zwei verschiedenen Quest-IDs.",
        unknown = "Entscheidung unklar. Questdaten fehlen oder sind inkompatibel. Codex und Sprachdaten von Polestar 0.5.1 müssen bereit sein.",
        mutual = "Quest %d und die folgenden Quests können sich gegenseitig ausschließen — %s. Entscheide dich vor der Annahme.",
        incoming = "Quest %d kann durch die Annahme einer dieser Quests gesperrt werden — %s. Umgekehrt ist keine Sperre verzeichnet.",
        held = "Prüfe Quest %d vor der Abgabe von %d. Laut Codex muss %d im Questlog stehen.",
        none = "Keine passende Alternative oder aktive Voraussetzung gefunden.",
        single = "Weitere Risiken unbekannt. Prüfe mit /pcchoice %d <ID>, ob Quest %d eine andere Quest sperren könnte.",
        pair = "Weitere Risiken unbekannt.",
    },
}

local function valid(id)
    return type(id) == "number" and id > 0 and id <= 2147483647 and id % 1 == 0
end

-- Keep only validated IDs. Never sort or modify shared Codex records.
local function references(list, owner, limit)
    local ids = {}
    if list == nil then return ids end
    assert(type(list) == "table")
    local count, seen = 0, {}
    for key, id in next, list do
        assert(valid(key) and key <= limit and valid(id) and id ~= owner and not seen[id])
        count = count + 1
        ids[key], seen[id] = id, true
    end
    assert(count > 0)
    for i = 1, count do assert(ids[i]) end
    return ids
end

-- Quest() may load the pack itself unless IsLoaded() succeeds. Reject name-only
-- fallbacks and fail the whole query if even one needed record is incompatible.
local function source()
    if not enabled or ns.PrivateDisabled then return "disabled" end
    local host = _G.Polestar
    if not host or not host.Codex then return "missing" end
    if type(host) ~= "table" or host.version ~= "0.5.1" or type(host.API) ~= "table"
        or host.API.version ~= 1 then return "incompatible" end
    -- Names.Cached() can initiate a load. Wait for the language decision.
    local names, codex = host.Names, host.Codex
    if names ~= nil then
        if type(names) ~= "table" or type(names.Ready) ~= "function" then return "incompatible" end
        if names.Ready() ~= true then return "loading" end
    end
    if type(codex) ~= "table" or type(codex.IsLoaded) ~= "function"
        or type(codex.Meta) ~= "function" or type(codex.Quest) ~= "function" then return "incompatible" end
    local loaded = codex.IsLoaded()
    if loaded ~= true then return loaded == false and "unloaded" or "unknown" end
    local meta = codex.Meta()
    if type(meta) ~= "table" or meta.schema ~= 1 or meta.build ~= "1.60.1.70888"
        or meta.builtAt ~= "2026-12-21T10:01:28.000Z" or meta.localExtras ~= false
        or type(meta.counts) ~= "table" or meta.counts.quest ~= 6197 then return "incompatible" end
    return "ready", codex
end

local function reader()
    local _, codex = source()
    assert(codex)
    return function(id, gates, slot, needed)
        local q = codex.Quest(id)
        assert(type(q) == "table" and q.id == id and type(q.objectives) == "table"
            and type(q.start) == "table" and type(q["end"]) == "table")
        assert(q.parent == nil or valid(q.parent) and q.parent ~= id)
        if slot then
            local objective = q.objectives[slot]
            assert(objective.type == "item" and valid(objective.id) and objective.count == needed)
            return objective.id
        end
        local row = {
            id = id, closedBy = references(q.closedBy, id, 12),
            parent = q.parent, active = references(q.activePre, id, 1)[1],
        }
        if gates then
            local function list(value, limit)
                if type(value) == "table" and next(value) == nil then return {} end
                local ids = references(value, id, limit)
                table.sort(ids)
                return ids
            end
            for _, key in ipairs({ "minLevel", "classes", "zone", "logZone", "skill", "skillRank", "reqSpell" }) do
                assert(q[key] == nil or valid(q[key]))
                row[key] = q[key]
            end
            assert(q.races == nil or type(q.races) == "number" and q.races > 0
                and q.races < 2 ^ 34 and q.races % 1 == 0)
            assert(q.faction == nil or q.faction == "A" or q.faction == "H")
            assert(q.repeatable == nil or type(q.repeatable) == "boolean")
            row.races, row.side, row.repeatable = q.races, q.faction, q.repeatable
            row.all, row.any = list(q.pre, 19), list(q.preAny, 40)
            row.exclSpells = references(q.exclSpells, nil, 2)
            table.sort(row.exclSpells)
            table.sort(row.closedBy)
            if q.acceptRep then
                local rep = q.acceptRep
                assert(valid(rep.faction) and valid(rep.standing) and rep.standing <= 8)
                assert(rep.points == nil or rep.points == 0 or valid(rep.points))
                row.rep = { faction = rep.faction, standing = rep.standing, points = rep.points }
            end
        end
        return row
    end
end

function ns.CodexStatus()
    local ok, state, codex = pcall(source)
    if not ok then return "unknown" end
    return state, codex and type(codex.Item) == "function"
end

-- Guard against a language or Codex pack becoming ready partway through
-- a dashboard scan. A failed readiness probe still permits QuestDB alone.
function ns.CodexSource()
    local ok, _, codex = pcall(source)
    if ok then return codex end
end

-- Optional catalog hint for a live item deficit. Never used as spending evidence.
function ns.CodexItem(id, slot, needed)
    local ok, item = pcall(function()
        assert(valid(id) and valid(slot) and slot <= 64 and valid(needed))
        return reader()(id, false, slot, needed)
    end)
    if ok then return item end
end

local function blockedBy(q, id)
    for _, other in ipairs(q.closedBy) do
        if id == other then return true end
    end
    return false
end

-- Use the same host and language checks for a single ledger entry.
function ns.CodexGates(id)
    local ok, row = pcall(function()
        assert(valid(id))
        local read = reader()
        local result = read(id, true)
        for _, other in ipairs(result.closedBy) do
            if blockedBy(read(other), id) then result.choice = other break end
        end
        return result
    end)
    if ok then return row end
end

-- Only the reviewed, single ordinary kill shape. The caller must still
-- supply independent access, mechanic, cost and objective evidence.
function ns.CodexKill(id)
    local ok, actor, count = pcall(function()
        local q = ns.CodexSource().Quest(id)
        if q.id ~= id or next(q.objectives) ~= 1 or next(q.objectives, 1) then return end
        local o = q.objectives[1]
        if o.reagent or o.summonItem or o.useItem then return end
        if o.type == "kill" and valid(o.id) and valid(o.count) then return o.id, o.count end
    end)
    if ok then return actor, count end
end

local function report(text, first, second)
    local read = reader()
    local q = read(first)
    local lines, mutual, incoming = {}, {}, {}
    local function window(quest, other)
        local function held(id)
            if id and (not other or id == other) then
                lines[#lines + 1] = text.held:format(quest.id, id, id)
            end
        end
        held(quest.parent)
        if quest.active ~= quest.parent then held(quest.active) end
    end
    -- A single quest exposes incoming closures only. A pair checks exactly two
    -- records, including outgoing closures that a single-ID lookup cannot see.
    for _, id in ipairs(second and { second } or q.closedBy) do
        local other = read(id)
        local closesFirst, closesOther = blockedBy(q, id), blockedBy(other, first)
        if closesFirst and closesOther then
            mutual[#mutual + 1] = id
        elseif closesFirst then
            incoming[#incoming + 1] = id
        elseif closesOther then
            lines[#lines + 1] = text.incoming:format(id, first)
        end
        if second then window(other, first) end
    end
    window(q, second)
    local function list(ids, template)
        if #ids > 0 then
            table.sort(ids)
            lines[#lines + 1] = template:format(first, table.concat(ids, ", "))
        end
    end
    list(mutual, text.mutual)
    list(incoming, text.incoming)
    if #lines == 0 then lines[1] = text.none end
    lines[#lines + 1] = second and text.pair or text.single:format(first, first)
    return lines
end

local function command(input)
    local locale = ns.Locale()
    local text = messages[locale]
    if type(input) ~= "string" or #input > 32 then return print(text.usage) end
    local first, second = input:match("^%s*(%d+)%s+(%d+)%s*$")
    first = tonumber(first or input:match("^%s*(%d+)%s*$"))
    second = tonumber(second)
    if not valid(first) or second and (not valid(second) or first == second) then return print(text.usage) end
    local success, lines = pcall(report, text, first, second)
    if not success then return print(text.unknown) end
    for _, line in ipairs(lines) do print(line) end
end

ns.Bind("CHOICE", "/pcchoice", command)

-- Copy only numeric evidence from the reviewed reader. QuestDB's reverse
-- index does not include reagents spent by event objectives.
local function length(rows, limit)
    local n = 0
    for i in next, rows do
        assert(valid(i) and i <= limit)
        n = n + 1
    end
    for i = 1, n do assert(type(rows[i]) == "table") end
    return n
end

function ns.CodexNeeds(quest)
    local ok, rows = pcall(function()
        assert(valid(quest))
        local q = ns.CodexSource().Quest(quest)
        assert(q.id == quest and q.start and q["end"])
        local result = {}
        for slot = 1, length(q.objectives, 64) do
            local o = q.objectives[slot]
            local function add(role, item, count)
                assert(valid(item) and (count == nil or valid(count)))
                result[#result + 1] = { quest = quest, slot = slot, item = item, role = role, count = count }
            end
            if o.type == "item" then add("objective", o.id, o.count) end
            if o.reagent then add("spent", o.reagent.item, o.reagent.count) end
            if o.useItem then add("tool", o.useItem) end
            if o.summonItem then add("tool", o.summonItem) end
        end
        return result
    end)
    if ok then return rows end
end

local sourceKey = { vendor = "npc", drop = "npc", object = "object", quest = "quest", craft = "spell",
    rep = "npc", pvp = "npc", gift = "npc", container = "item" }

function ns.CodexSources(item)
    local ok, rows, partial = pcall(function()
        assert(valid(item))
        local r = ns.CodexSource().Item(item)
        assert(r.id == item and not r.status)
        local result, seen = {}, {}
        -- One example per method, including independent non-profession options.
        assert(type(r.sources) == "table")
        local n = #r.sources
        for i = 1, math.min(n, 96) do
            local s = r.sources[i]
            local key = sourceKey[s.type]
            if key and valid(s[key]) and not seen[s.type] then
                seen[s.type] = true
                local row = { kind = s.type, id = s[key], limited = s.limited == true }
                if s.type == "craft" and valid(s.skillLine) and valid(s.skill) then
                    row.skill, row.rank = s.skillLine, s.skill
                end
                result[#result + 1] = row
            end
        end
        return result, n > 96
    end)
    if ok then return rows, partial end
end

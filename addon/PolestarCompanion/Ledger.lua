-- One policy for a requested quest and for caller-owned inventory replays.
-- No catalog walk, persistent cache or planning worker at addon load.
local _, ns = ...
local ledger = {}
ns.Ledger = ledger

local function valid(q)
    return type(q) == "number" and q > 0 and q <= 2147483647 and q % 1 == 0
end

-- Merge only comparable fields. Absence of a gate on one side of a
-- disagreement must not turn it into a confirmed rule on the other.
function ledger.Rules(id, certify)
    local db = ns.QuestData.Lookup(id, true)
    local rule = ns.CodexGates(id)
    if not rule then return db end
    if not db then return rule end
    for _, key in ipairs({ "side", "classes", "races", "minLevel", "zone", "skill" }) do
        if rule[key] ~= db[key] then rule[key], rule.disputed = nil, true end
    end
    for _, key in ipairs({ "all", "any", "closedBy" }) do
        if table.concat(rule[key], ",") ~= table.concat(db[key], ",") then
            rule[key], rule.disputed = {}, true
            if key == "closedBy" then rule.choice = nil end
        end
    end
    rule.holiday, rule.doneBy = db.holiday, db.doneBy
    -- A scoped review is valid only for a pair of agreeing primary rows.
    -- Ordinary, unscoped ledger queries retain their conservative default.
    if certify and not rule.disputed and certify(id) == true then
        rule.complete = true
        rule.timeLimit, rule.itemOnly, rule.starterItems = db.timeLimit, db.itemOnly, db.starterItems
    end
    return rule
end

local function member(mask, bit)
    if type(bit) ~= "number" or bit < 1 or bit > 2 ^ 33 or bit % 1 ~= 0 then return nil end
    local n = bit
    while n > 1 and n % 2 == 0 do n = n / 2 end
    if n == 1 then return math.floor(mask / bit) % 2 == 1 end
end

local function classify(id, rule, read, prior)
    local flags = read("flags", id)
    local ever = flags.completed == true or flags.turnedInAt ~= nil or flags.completedAt ~= nil or prior == true
    if not ever and flags.completed == nil then ever = nil end
    local r = rule or {}
    local repeatable = flags.repeatable
    local disputed = r.disputed
    if repeatable == nil then
        repeatable = r.repeatable
    elseif r.repeatable ~= nil and r.repeatable ~= repeatable then
        disputed, repeatable = true, nil
    end
    local result = {
        id = id, zone = r.logZone or r.zone or 0, repeatable = repeatable, ever = ever,
        choice = r.choice, reasons = {},
    }
    -- Each outcome records its decisive reason first. All other gates stay
    -- visible to callers, including missing evidence alongside a known block.
    local reasons, first = result.reasons, {}
    local function note(state, why, key)
        local reason = key and (why .. "/" .. key) or why
        reasons[#reasons + 1] = reason
        if not first[state] then first[state] = reason end
    end
    local function gate(pass, state, why, key)
        if pass == nil then note("unknown", why, key)
        elseif pass == false then note(state, why, key) end
    end
    if flags.active == true then note("active", "log") end
    if flags.completed == true and repeatable ~= true then note("completed", "flag") end
    if r.disabled == true then note("disabled", "server") end
    if flags.sessionDisabled == true then note("disabled", "session") end
    if not rule then note("unknown", "unresolved") end
    if disputed then note("unknown", "dispute") end
    if flags.active == nil then note("unknown", "logState") end
    if flags.completed == nil then note("unknown", "history") end
    if repeatable == nil then note("unknown", "recurrence") end
    if ever and flags.completed ~= true and repeatable ~= true then note("unknown", "prior") end
    if repeatable and ever then gate(flags.reset, "deferred", "reset") end
    if r.choice then note("choice", "choice", r.choice) end

    if r.classes or r.races or r.side or r.minLevel or r.maxLevel then
        local who = read("identity")
        if r.classes and r.classes ~= 0 then gate(member(r.classes, who.classBit), "ineligible", "class") end
        if r.races and r.races ~= 0 then gate(member(r.races, who.raceBit), "ineligible", "race") end
        if r.side then gate(who.side and who.side == r.side, "ineligible", "faction") end
        if r.minLevel then gate(who.level and who.level >= r.minLevel, "locked", "level", r.minLevel) end
        if r.maxLevel then gate(who.level and who.level <= r.maxLevel, "ineligible", "maximum", r.maxLevel) end
    end
    if r.skill then
        local rank = read("skill", r.skill).rank
        gate(rank and rank > 0, "deferred", "profession", r.skill)
        if rank and rank > 0 then
            gate(r.skillRank and rank >= r.skillRank, "locked", "rank", r.skill)
        end
    end
    if r.rep then
        local limit = r.rep
        local rep = read("reputation", limit.faction)
        local passed = rep.reaction and rep.reaction >= limit.standing
        if rep.reaction == limit.standing and limit.points then
            passed = rep.standing and rep.lower and rep.standing - rep.lower >= limit.points
        end
        gate(passed, "locked", "reputation", limit.faction)
    end
    if r.reqSpell then gate(read("recipe", r.reqSpell).spellKnown, "locked", "spell", r.reqSpell) end
    for _, spell in ipairs(r.exclSpells or {}) do
        local known = read("recipe", spell).spellKnown
        if known == nil then note("unknown", "specialization", spell)
        elseif known then note("exclusive", "specialization", spell) end
    end
    if r.holiday then gate(read("holiday", r.holiday).open, "deferred", "holiday", r.holiday) end

    for _, other in ipairs(r.all or {}) do
        gate(read("flags", other).completed, "locked", "all", other)
    end
    if r.any and #r.any > 0 then
        local any, missing = false, false
        for _, other in ipairs(r.any) do
            local completed = read("flags", other).completed
            if completed then any = true elseif completed == nil then missing = true end
        end
        if not any then note(missing and "unknown" or "locked", "any") end
    end
    for _, other in ipairs(r.doneBy or {}) do
        local witness = read("flags", other)
        if flags.completed ~= true and (witness.active ~= false or witness.completed ~= false) then
            note("unknown", "proxy", other)
        end
    end
    local loss
    local function window(other, closure)
        local blocker = read("flags", other)
        local why = closure and "closedBy" or "held"
        if closure then
            if blocker.active or blocker.completed then note("exclusive", why, other)
            elseif blocker.active == nil or blocker.completed == nil then note("unknown", why, other) end
        else
            gate(blocker.active, "locked", why, other)
        end
        if not loss and blocker.completed and blocker.active == false and blocker.repeatable == false then
            loss = why .. "/" .. other
        end
    end
    if r.parent then window(r.parent, false) end
    if r.active then window(r.active, false) end
    for _, other in ipairs(r.closedBy or {}) do window(other, true) end
    if not r.complete then note("unknown", "coverage") end
    -- Check every window before drawing a permanent conclusion.
    if loss and r.confirmed and not first.unknown and repeatable == false
        and flags.completed == false and flags.active == false and not ever then
        first.missed = loss
    end

    -- The current label and the lifetime result answer independent questions.
    for _, state in ipairs({ "active", "completed", "disabled", "ineligible", "missed",
                             "exclusive", "deferred", "locked", "unknown" }) do
        if first[state] then
            result.current, result.reason = state, first[state]
            if state ~= "unknown" then result.canAccept = false end
            break
        end
    end
    if not result.current then
        result.current = r.choice and "exclusive" or (repeatable and "repeatable" or "available")
        result.canAccept, result.reason = true, first.choice or "open"
        if not first.choice then note("available", "open") end
    elseif result.current == "unknown" and flags.active == false and flags.sessionDisabled == false
        and ((flags.completed == false and not ever) or repeatable) and read("offer", id).offered == true then
        -- A visible offer does not prove log capacity, loss safety or server coverage.
        result.current, result.reason = repeatable and "repeatable" or "available", "offer"
        note("available", "offer")
    end
    if ever then result.lifetime = "completed"
    elseif r.disabled then result.lifetime = "disabled"
    elseif first.ineligible then result.lifetime = "ineligible"
    elseif first.missed then result.lifetime = "missed"
    elseif first.unknown then result.lifetime = "unknown"
    elseif first.choice or first.exclusive then result.lifetime = "exclusive"
    elseif r.skill and first.deferred == "profession/" .. r.skill then result.lifetime = "conditional"
    else result.lifetime = "potential" end
    result.lifetimeReason = ever and "credit" or (r.disabled and "server") or first.ineligible or first.missed
        or first.unknown or first.choice or first.exclusive or first.deferred or first.locked or "open"

    -- Expose only a single necessary blocker for a preparation preview.
    -- An OR group with several members cannot establish which one to pursue.
    if result.current == "locked" and r.complete and not disputed and #reasons == 1 then
        if result.reason == "any" and #r.any == 1 then result.prerequisite = r.any[1]
        else result.prerequisite = tonumber(result.reason:match("^all/(%d+)$")) end
    end

    -- A disjoint accounting partition. Choice families have no inferred size.
    if r.disabled then result.bucket = "disabled"
    elseif first.ineligible then result.bucket = "ineligible"
    elseif first.missed then result.bucket = "missed"
    elseif repeatable then result.bucket = "repeatable"
    elseif r.choice or first.exclusive then result.bucket = "exclusive"
    elseif repeatable ~= false or not r.complete or disputed then result.bucket = "unknown"
    elseif result.lifetime == "conditional" or result.lifetime == "unknown" then result.bucket = result.lifetime
    else result.bucket = "goal" end
    return result
end

-- One short-lived query. Check every observed revision again before returning.
-- The client has no verified repeat window, holiday or disable-list source here.
function ledger.Lookup(id, certify)
    if not valid(id) then return nil end
    local observed, inputs = {}, {}
    local function read(kind, key)
        if kind == "holiday" then return {} end
        local name = kind .. "/" .. (key or 0)
        if not inputs[name] then
            local value = ns.Character.Read(kind, key)
            if value.state == "known" or value.state == "partial" then
                if kind == "identity" then
                    value.classBit, value.raceBit = ns.QuestData.Bits(value)
                    value.side = ({ Alliance = "A", Horde = "H" })[value.faction]
                end
                observed[#observed + 1] = value
                inputs[name] = value
            else
                inputs[name] = {}
            end
        end
        return inputs[name]
    end
    local row = classify(id, ledger.Rules(id, certify), read)
    for _, value in ipairs(observed) do
        if not ns.Character.Current(value) then
            return { id = id, current = "unknown", lifetime = "unknown", bucket = "unknown",
                     zone = row.zone, reason = "changed", lifetimeReason = "changed", reasons = { "changed" } }
        end
    end
    return row
end

-- One caller-owned ledger per character and catalog revision. Refresh is one
-- unit for a scheduler. The caller supplies scoped observations and the ID union.
local function counts()
    return { total = 0, credited = 0, goals = 0, earned = 0, buckets = {}, states = {} }
end

local function apply(t, row, change)
    t.total = t.total + change
    if row.ever then t.credited = t.credited + change end
    if row.bucket == "goal" then
        t.goals = t.goals + change
        if row.ever then t.earned = t.earned + change end
    end
    t.buckets[row.bucket] = (t.buckets[row.bucket] or 0) + change
    t.states[row.current] = (t.states[row.current] or 0) + change
end

function ledger.New(rules, observe)
    local book = { rows = {}, zones = {}, totals = counts() }
    local reverse, watches = {}, {}
    local function token(kind, key) return kind .. "/" .. (key or 0) end
    function book:Refresh(id)
        assert(valid(id))
        local old, keys = self.rows[id], {}
        local rule = rules(id)
        local row = classify(id, rule, function(kind, key)
            keys[token(kind, key)] = true
            return observe(kind, key) or {}
        end, old and old.ever)
        if old then
            apply(self.totals, old, -1)
            apply(self.zones[old.zone], old, -1)
            for name in pairs(watches[id]) do
                reverse[name][id] = nil
                if not next(reverse[name]) then reverse[name] = nil end
            end
        end
        for name in pairs(keys) do
            reverse[name] = reverse[name] or {}
            reverse[name][id] = true
        end
        watches[id], self.rows[id] = keys, row
        self.zones[row.zone] = self.zones[row.zone] or counts()
        apply(self.zones[row.zone], row, 1)
        apply(self.totals, row, 1)
        return row, rule -- same evidence revision for the planning index
    end
    function book.Affected(_, kind, key)
        local ids = {}
        for id in pairs(reverse[token(kind, key)] or {}) do ids[#ids + 1] = id end
        table.sort(ids)
        return ids
    end
    return book
end

local messages = {
    enUS = {
        offer = "offered by this NPC", session = "this session only",
        usage = "Use /pcledger <quest ID>.", format = "Quest %d. Now %s (%s). Lifetime %s (%s). Map %s.",
        completed = "completed", active = "active", available = "available", locked = "locked",
        deferred = "deferred", exclusive = "exclusive", missed = "missed", disabled = "disabled",
        repeatable = "repeatable", unknown = "unknown", ineligible = "ineligible",
        potential = "possible", conditional = "conditional",
        log = "in log", logState = "log state unclear", flag = "character flag", server = "server rule", unresolved = "missing record",
        dispute = "sources disagree", history = "history unclear", recurrence = "repeat status unclear",
        prior = "prior credit", reset = "reset window", choice = "alternative", class = "class",
        race = "race", faction = "faction", level = "minimum level", maximum = "maximum level",
        profession = "profession", rank = "skill rank", reputation = "reputation", spell = "spell",
        specialization = "specialization", holiday = "season", all = "prerequisite", any = "alternative prerequisites",
        proxy = "indirect evidence", held = "required in log", closedBy = "blocked by quest",
        coverage = "incomplete rules", open = "requirements met", changed = "refresh required", credit = "character history",
    },
    deDE = {
        offer = "bei diesem NPC angeboten", session = "nur diese Sitzung",
        usage = "Verwende /pcledger <Quest-ID>.", format = "Quest %d. Jetzt %s (%s). Insgesamt %s (%s). Karte %s.",
        completed = "abgeschlossen", active = "aktiv", available = "verfügbar", locked = "gesperrt",
        deferred = "zurückgestellt", exclusive = "exklusiv", missed = "verpasst", disabled = "deaktiviert",
        repeatable = "wiederholbar", unknown = "unbekannt", ineligible = "nicht zulässig",
        potential = "möglich", conditional = "bedingt",
        log = "im Log", logState = "Logstatus unklar", flag = "Charakterstatus", server = "Serverregel", unresolved = "Eintrag fehlt",
        dispute = "widersprüchliche Quellen", history = "Verlauf unklar", recurrence = "Wiederholung unklar",
        prior = "früherer Abschluss", reset = "Zurücksetzung", choice = "Alternative", class = "Klasse",
        race = "Volk", faction = "Fraktion", level = "Mindeststufe", maximum = "Höchststufe",
        profession = "Beruf", rank = "Fertigkeitsrang", reputation = "Ruf", spell = "Zauber",
        specialization = "Spezialisierung", holiday = "Fest", all = "Voraussetzung", any = "alternative Voraussetzungen",
        proxy = "indirekter Hinweis", held = "im Log benötigt", closedBy = "gesperrt durch Quest",
        coverage = "unvollständige Regeln", open = "Voraussetzungen erfüllt", changed = "erneut prüfen",
        credit = "Charakterverlauf",
    },
}

function ledger.Label(locale, value)
    local text = messages[locale] or messages.enUS
    local code, key = value:match("^(%a+)/?(%d*)$")
    return (text[code] or text.unknown) .. (key and key ~= "" and " " .. key or "")
end

local function command(input)
    local locale = ns.Locale()
    local text = messages[locale]
    local id = type(input) == "string" and #input <= 32 and tonumber(input:match("^%s*(%d+)%s*$") or "")
    if not valid(id) then return print(text.usage) end
    local success, row = pcall(ledger.Lookup, id)
    if not success then return print(text.unknown) end
    local function reason(value) return ledger.Label(locale, value) end
    local summary = text.format:format(id, text[row.current], reason(row.reason), text[row.lifetime],
        reason(row.lifetimeReason), row.zone > 0 and row.zone or "?")
    if row.choice then summary = summary .. " " .. text.choice .. " " .. row.choice .. "." end
    if row.repeatable and row.current ~= "repeatable" then summary = summary .. " " .. text.repeatable .. "." end
    print(summary)
end

ns.Bind("LEDGER", "/pcledger", command)

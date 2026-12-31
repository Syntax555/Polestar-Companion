-- Player-selected forecasts only. Never reserve, sell, move or destroy items.
local _, ns = ...
local future = {}
ns.Future = future

local function valid(id)
    return type(id) == "number" and id > 0 and id <= 2147483647 and id % 1 == 0
end

local function current(kind, key)
    local r = ns.Character.Read(kind, key)
    if ns.Character.Current(r) then return r end
    return {}
end

local function fresh(report)
    local serial, now = ns.Character.Stamp()
    return serial and serial == report.serial and now >= report.at and now - report.at <= 30
        and ns.CodexSource() == report.codex and ns.QuestData.Status() == report.db
end

-- Keep credit separate from availability. A profession change can defer
-- an outstanding goal, never remove it or revive a credited one.
local function classify(link, ledger)
    local r = ledger[link.quest]
    if not r then
        r = assert(ns.Ledger.Lookup(link.quest))
        ledger[link.quest] = r
    end
    if r.ever and not (r.repeatable and r.current == "active") then return "credited" end
    if r.bucket == "ineligible" or r.bucket == "missed" or r.bucket == "disabled" then return "excluded" end
    if r.current == "active" then
        if link.role == "spent" then
            local q = current("quest", link.quest)
            local objective = q.objectives and q.objectives[link.slot]
            if not objective or objective.type ~= "event" then return "uncertain" end
            if objective.finished then return "finished" end
        end
        return "active"
    end
    for _, why in ipairs(r.reasons) do
        if why:match("^profession/") or why:match("^rank/") or why == "dispute" then return "conditional" end
    end
    if r.ever == nil or r.current == "disabled" or r.current == "exclusive" or r.bucket == "exclusive"
        or r.current == "deferred" or r.choice or r.repeatable then return "conditional" end
    return "future"
end

local function sources(row)
    local options, partial = ns.CodexSources(row.id)
    row.options, row.partial = options or {}, partial
    local replaceable = false
    for _, o in ipairs(row.options) do
        if o.kind == "craft" then
            local rank = o.skill and current("skill", o.skill).rank
            local spell = current("recipe", o.id)
            if (rank and rank < o.rank) or spell.spellKnown == false or spell.professionLearned == false then
                o.gate = "blocked"
            elseif rank and spell.spellKnown and spell.professionLearned then
                o.gate, replaceable = "learned", true
            else o.gate = "uncertain" end
        elseif o.kind == "vendor" and not o.limited then replaceable = true
        elseif o.kind == "quest" and current("flags", o.id).completed then o.gate = "credited" end
    end
    return replaceable
end

local function summarize(row, space)
    row.total, row.spent, row.conditional = 0, 0, 0
    for _, link in ipairs(row.links) do
        local state = link.state
        if state == "conditional" or state == "uncertain" then
            if link.role == "objective" or link.role == "spent" then
                if link.count then row.conditional = row.conditional + link.count
                else row.missingConditional = true end
            end
        elseif state == "active" or state == "future" then
            if link.role == "objective" or link.role == "spent" then
                if not link.count then row.unknown = true
                else
                    row.total = row.total + link.count
                    if link.role == "spent" then row.spent = row.spent + link.count end
                end
            end
        end
    end
    local bags, bank = current("item", row.id).count, ns.Character.Read("bank", row.id)
    row.bags = bags
    if ns.Character.Current(bank) then
        row.bank, row.usable = bank.count, bank.usable
    elseif bank.state == "stale" then row.stale = bank.count end
    -- A closed bank never offsets a shortfall. Avoid publishing a zero
    -- when the only requirements are conditional or unquantified.
    if bags and not row.unknown and row.total > 0 then
        row.bagGap = math.max(0, row.total - bags)
        if row.bagGap == 0 then row.short = 0
        elseif row.usable and row.bank then row.short = math.max(0, row.bagGap - row.bank) end
    end
    local replaceable = sources(row)
    if row.unknown or not bags or row.pending then row.advice = "review"
    elseif row.total == 0 and row.conditional == 0 then row.advice = "review"
    elseif not replaceable then row.advice = "scarce"
    elseif space and space <= 2 then row.advice = "tight"
    else row.advice = "keep" end
end

local function begin(mode, ids)
    local serial, at = ns.Character.Stamp()
    assert(serial and (mode == "item" or mode == "quest"))
    local report = { serial = serial, at = at, codex = ns.CodexSource(), db = ns.QuestData.Status(),
        items = {}, order = {}, empty = {}, space = current("space").free }
    local function get(item)
        if not report.items[item] then
            assert(#report.order < 16)
            report.order[#report.order + 1] = item
            report.items[item] = { id = item, links = {} }
        end
        return report.items[item]
    end
    local sorted, seen, n = {}, {}, 0
    for k, id in next, ids do
        assert(valid(k) and k <= 8 and valid(id))
        n = n + 1
        if not seen[id] then sorted[#sorted + 1], seen[id] = id, true end
    end
    assert(n > 0)
    for i = 1, n do assert(ids[i]) end
    table.sort(sorted)
    local size, index, item, slot, ledger = 0, 1, 1, 1, {}
    local function collect(id)
        if mode == "item" then
            local row, links = get(id), ns.QuestData.ItemLinks(id)
            if links then row.links = links else row.pending, row.unknown = true, true end
            size = size + #row.links
        else
            local links = assert(ns.CodexNeeds(id))
            if #links == 0 then report.empty[#report.empty + 1] = id end
            for _, link in ipairs(links) do
                local list = get(link.item).links
                list[#list + 1] = link
            end
            size = size + #links
        end
        assert(size <= 64)
    end
    -- Each step handles one index key, one quest link or one inventory row.
    local function step()
        if sorted[index] then
            collect(sorted[index])
            index = index + 1
            if not sorted[index] then table.sort(report.order) end
        elseif report.order[item] then
            local row = report.items[report.order[item]]
            local link = row.links[slot]
            if link then
                link.state = classify(link, ledger)
                slot = slot + 1
            else
                summarize(row, report.space)
                item, slot = item + 1, 1
            end
        else
            assert(fresh(report))
            return report
        end
    end
    return step, report
end

-- Synchronous entry point for bounded offline replays.
local function review(mode, ids)
    local step = begin(mode, ids)
    while true do
        local result = step()
        if result then return result end
    end
end

function future.Review(mode, ids)
    local ok, report = pcall(review, mode, ids)
    if ok then return report end
end

local messages = {
    enUS = {
        help = "/pcmaterials <item IDs> | quest <quest IDs> | tips on | tips off   (1–8 IDs)",
        failed = "Review unavailable. Check login and loaded data, retry or select fewer IDs.",
        pending = "Item %d • Index pending, unavailable or no link. Retry or use quest IDs.",
        empty = "Quest %d • No indexed objective materials.",
        title = "Shopping forecast • %s general slots free. Check eligibility and sources before buying.",
        scope = "QuestDB links only. Use quest IDs for Codex reagents. Consumption unknown except explicit spends.",
        selected = "Selected Codex quests only. Consumption unknown except explicit spends.",
        line = "Item %d • forecast %s (explicit spend %s) • conditional %s • bags %s • bank %s • short %s",
        stale = "%d last seen", locked = "%d unconfirmed access", gap = "Bag gap %d",
        objective = "objective", spent = "consumed", tool = "use", starter = "starter", provided = "supplied",
        credited = "credited", excluded = "excluded", active = "active", future = "potential",
        conditional = "conditional", uncertain = "unknown", finished = "finished",
        vendor = "vendor", drop = "drop NPC", object = "object", quest = "reward quest", craft = "recipe",
        rep = "reputation vendor", pvp = "PvP vendor", gift = "gift NPC", container = "container",
        learned = "learned", blocked = "skill or recipe unavailable", limited = "limited",
        options = "Possible sources", more = "partial", review = "Check manually.",
        tight = "Tight bags. Consider banking extras or sourcing later.",
        scarce = "Resupply uncertain. Protect existing stock.",
        keep = "Keep needed copies until use.",
        enabled = "Tooltips on for the last review this session.", disabled = "Material tooltips off.",
        hint = "Refresh with /pcmaterials %s",
    },
    deDE = {
        help = "/pcmaterials <Gegenstands-IDs> | quest <Quest-IDs> | tips on | tips off   (1–8 IDs)",
        failed = "Prüfung nicht verfügbar. Anmeldung und Daten prüfen, erneut versuchen oder weniger IDs wählen.",
        pending = "Gegenstand %d • Index lädt, fehlt oder hat keinen Treffer. Erneut versuchen oder Quest-IDs nutzen.",
        empty = "Quest %d • Keine erfassten Zielmaterialien.",
        title = "Einkaufsliste • %s allgemeine Plätze frei. Voraussetzungen und Quellen vor dem Kauf prüfen.",
        scope = "Nur QuestDB-Verweise. Für Codex-Reagenzien Quest-IDs nutzen. Verbrauch nur bei expliziter Angabe bekannt.",
        selected = "Nur gewählte Codex-Quests. Verbrauch nur bei expliziter Angabe bekannt.",
        line = "Gegenstand %d • Bedarf %s (expliziter Verbrauch %s) • bedingt %s • Taschen %s • Bank %s • fehlen %s",
        stale = "%d zuletzt gesehen", locked = "%d Zugriff unklar", gap = "Fehlen in Taschen %d",
        objective = "Ziel", spent = "Verbrauch", tool = "Benutzung", starter = "Queststart", provided = "gestellt",
        credited = "angerechnet", excluded = "ausgeschlossen", active = "aktiv", future = "möglich",
        conditional = "bedingt", uncertain = "unbekannt", finished = "erledigt",
        vendor = "Händler", drop = "Beute von NPC", object = "Objekt", quest = "Belohnung aus Quest", craft = "Rezept",
        rep = "Rufhändler", pvp = "PvP-Händler", gift = "Geschenk von NPC", container = "Behälter",
        learned = "erlernt", blocked = "Beruf oder Rezept fehlt", limited = "begrenzt",
        options = "Mögliche Quellen", more = "unvollständig", review = "Manuell prüfen.",
        tight = "Wenig Platz. Überschuss einlagern oder später beschaffen.",
        scarce = "Nachschub unklar. Vorrat sichern.",
        keep = "Benötigte Exemplare bis zur Verwendung behalten.",
        enabled = "Tooltips für die letzte Prüfung dieser Sitzung an.", disabled = "Material-Tooltips aus.",
        hint = "Aktualisieren mit /pcmaterials %s",
    },
}

local function summary(t, row)
    if row.pending then return t.pending:format(row.id) end
    local bank = row.stale and t.stale:format(row.stale) or row.bank
    if row.bank and not row.usable then bank = t.locked:format(row.bank) end
    return t.line:format(row.id, row.unknown and "?" or row.total,
        row.unknown and "?" or row.spent, row.missingConditional and "?" or row.conditional, row.bags or "?", bank or "?", row.short or "?")
end

local function display(t, row)
    print(summary(t, row))
    for _, link in ipairs(row.links) do
        print(("  Quest %d • %s × %s • %s"):format(link.quest, t[link.role], link.count or "?", t[link.state]))
    end
    local list = {}
    for _, o in ipairs(row.options) do
        local gate = o.gate or (o.limited and "limited")
        list[#list + 1] = t[o.kind] .. " " .. o.id .. (gate and " (" .. t[gate] .. ")" or "")
    end
    if row.partial then list[#list + 1] = t.more end
    print(t.options .. " • " .. (#list > 0 and table.concat(list, ", ") or "?"))
    print((row.bagGap and t.gap:format(row.bagGap) .. " • " or "") .. t[row.advice])
end

local last, remove, active, wake
local generation = 0

-- After cannot be cancelled. Keep one wake without a reference to its draft.
-- A superseded wake can arrange the next slice but never run it itself.
local function schedule()
    if wake or not active then return end
    local token = generation
    local function tick()
        if wake ~= tick then return end
        wake = nil
        if token ~= generation then return schedule() end
        if active then active() end
    end
    wake = tick
    if not pcall(_G.C_Timer and _G.C_Timer.After, 0, tick) and wake == tick then
        wake = nil
        if token ~= generation then return schedule() end
        active = nil
        print(messages[ns.Locale()].failed)
    end
end

local function tooltip(item)
    if not remove or not last or not last.items[item] then return end
    local t = messages[ns.Locale()]
    if not fresh(last) then return t.hint:format(last.query) end
    return "PC • " .. summary(t, last.items[item])
end

function future.Stop()
    local stop = remove
    generation = generation + 1
    active, last, remove = nil, nil, nil
    if stop then pcall(stop) end
end

local function command(input, t)
    assert(type(input) == "string" and #input <= 128)
    input = input:match("^%s*(.-)%s*$")
    if input == "" or input == "help" then return print(t.help) end
    if input == "tips off" then
        local stop = remove
        remove = nil
        if stop then stop() end
        return print(t.disabled)
    end
    if input == "tips on" then
        assert(ns.Character.Stamp())
        remove = remove or assert(ns.QuestData.ItemLines(tooltip))
        return print(t.enabled)
    end
    assert(not ns.PrivateDisabled)
    local quests, ids = input:match("^quest%s+(.+)$"), {}
    for token in (quests or input):gmatch("%S+") do
        ids[#ids + 1] = assert(token:match("^%d+$") and tonumber(token))
    end
    generation = generation + 1
    local token = generation
    active, last = nil, nil
    assert(_G.C_Timer and type(_G.C_Timer.After) == "function")
    local step, draft = begin(quests and "quest" or "item", ids)
    if token ~= generation then return end
    local function slice()
        if token ~= generation then return end
        assert(fresh(draft) and _G.UnitAffectingCombat("player") == false)
        local target, limit = ns.Settings.Limits()
        local start = _G.debugprofilestop()
        for _ = 1, math.min(8, limit) do
            if token ~= generation then return end
            local done = step()
            if token ~= generation then return end
            if done then
                draft.query = (quests and "quest " or "") .. table.concat(ids, " ")
                last, active = draft, nil
                print(t.title:format(draft.space or "?"))
                print(quests and t.selected or t.scope)
                for _, q in ipairs(draft.empty) do print(t.empty:format(q)) end
                for _, item in ipairs(draft.order) do display(t, draft.items[item]) end
                return
            end
            if _G.debugprofilestop() - start >= target then break end
        end
    end
    local function advance()
        local ok = ns.Diagnostics.Measure("materials", slice)
        if token ~= generation then return end
        if not ok then
            active = nil
            print(t.failed)
        else schedule() end
    end
    active = advance
    advance()
end

_G.SLASH_POLESTARCOMPLETIONISTMATERIALS1 = "/pcmaterials"
_G.SlashCmdList.POLESTARCOMPLETIONISTMATERIALS = function(input)
    local t = messages[ns.Locale()]
    if not pcall(command, input, t) then print(t.failed) end
end

-- One bounded recovery decision. No gameplay, travel or guide calls.
local _, ns = ...
local recovery = {}
ns.Recovery = recovery

local function plain(t) return type(t) == "table" and getmetatable(t) == nil end
local function seconds(n) return type(n) == "number" and n >= 0 and n < math.huge end
local function id(n) return seconds(n) and n > 0 and n <= 2147483647 and n % 1 == 0 end

local advice = {
    manual = { "Check the quest log and handle this step manually. Recheck before continuing.",
        "Prüfe das Questlog und erledige diesen Schritt manuell. Prüfe danach den Fortschritt." },
    offline = { "Reconnect and check the quest log again.", "Verbinde dich erneut und prüfe das Questlog." },
    dead = { "Resume after returning to life.", "Setze die Route nach der Wiederbelebung fort." },
    invite = { "Decide on the invitation yourself, then check the group.",
        "Entscheide selbst über die Einladung und prüfe danach die Gruppe." },
    transport = { "Decide on the summon yourself, then check your location.",
        "Entscheide selbst über die Beschwörung und prüfe danach deinen Standort." },
    removed = { "Check whether the quest was turned in or abandoned. Confirm before taking it again.",
        "Prüfe, ob die Quest abgegeben oder abgebrochen wurde. Bestätige eine erneute Annahme." },
    failed = { "Check the failed quest and its restart conditions manually.",
        "Prüfe die fehlgeschlagene Quest und die Bedingungen für einen Neustart." },
    timer = { "Check the timer, supplies and route through turn-in before starting or continuing.",
        "Prüfe Zeitlimit, Vorräte und Weg bis zur Abgabe, bevor du beginnst oder fortfährst." },
    escort = { "Check the escort NPC and stay with the escort. Verify a restart after failure.",
        "Prüfe den Begleiter und bleibe bei ihm. Prüfe nach einem Fehlschlag den Neustart." },
    summon = { "Check the summoning item and location. Perform the summon manually.",
        "Prüfe Beschwörungsgegenstand und Ort. Führe die Beschwörung selbst aus." },
    sighting = { "Confirm the target is present and reachable. Recheck after it moves.",
        "Prüfe, ob das Ziel da und erreichbar ist. Prüfe erneut, wenn es sich bewegt." },
    starter = { "Check your bags for the quest item before using it yourself.",
        "Prüfe deine Taschen auf den Questgegenstand, bevor du ihn selbst benutzt." },
    budget = { "Review the spending limit in /pcsettings.", "Prüfe das Budget mit /pcsettings." },
    scope = { "Check the selected map in /pcsettings.", "Prüfe die gewählte Karte mit /pcsettings." },
    pvpDeferred = { "PvP is deferred. Check /pcsettings.", "PvP ist zurückgestellt. Prüfe /pcsettings." },
    groupDeferred = { "Group work is deferred. Check /pcsettings.", "Gruppenaufgaben sind zurückgestellt. Prüfe /pcsettings." },
    pvp = { "Check PvP status and decide whether to participate.", "Prüfe den PvP-Status und entscheide selbst über die Teilnahme." },
    reputation = { "Check the required faction and standing.", "Prüfe die erforderliche Fraktion und Rufstufe." },
    seasonal = { "Check the event dates and time left for turn-in.", "Prüfe den Ereigniszeitraum und die Zeit bis zur Abgabe." },
}

function recovery.Manual(reason)
    return (advice[reason] or advice.manual)[ns.Locale() == "deDE" and 2 or 1]
end

local function condition()
    local c = ns.Character.Read("condition")
    if c.reason == "offline" or c.connected == false then return nil, "offline" end
    if not ns.Character.Current(c) or c.connected ~= true or c.dead == nil then return nil, "manual" end
    if c.dead ~= false then return nil, "dead" end
    if c.invite ~= false then return nil, "invite" end
    if c.summon ~= false then return nil, "transport" end
    return c
end

-- A positive native limit overrides an incomplete "untimed" classification,
-- including when the client cannot supply an elapsed time for this attempt.
local function hasTimer(q, flags)
    if flags.timed then return true end
    local timer = ns.Character.Read("timer", q)
    return timer.total ~= nil or timer.reason == "capacity" or timer.reason == "time"
end

function recovery.Current(result)
    local serial, now = ns.Character.Stamp()
    if not serial or result.serial ~= serial or result.at ~= now then return false end
    local player = condition()
    if not player then return false end
    local action = result.selected and result.selected.action or result
    local needs = action.requires
    if needs and needs.pvp and player.pvp ~= true then return false end
    if needs and needs.active and not needs.deadline then
        local flags = ns.Character.Read("flags", needs.active)
        if not ns.Character.Current(flags) or not flags.active or hasTimer(needs.active, flags) then return false end
    end
    if needs and needs.deadline then
        local timer = ns.Character.Read("timer", action.request.quest)
        if not ns.Character.Current(timer) or timer.deadline ~= needs.deadline or timer.total ~= needs.limit then
            return false
        end
    end
    local latest, at = ns.Character.Stamp()
    return serial == latest and now == at
end

-- The quote covers all remaining work through delivery, including the
-- immediate step once active. Never substitute the click time for a route.
local function journey(m, actionSeconds)
    local j = m.journey
    if not plain(j) or j.ready ~= true or j.supplies ~= true or j.group ~= true
        or not seconds(j.travel) or not seconds(j.work) or not seconds(j.delivery)
        or not seconds(j.reserve) or j.reserve <= 0 or not seconds(actionSeconds) then return end
    local duration = j.travel + j.work + j.delivery
    if duration >= actionSeconds and seconds(duration + j.reserve) then return duration + j.reserve end
end

local fields = { known = true, limit = true, journey = true, starter = true, escort = true, summon = true,
    patrol = true, rare = true, pvp = true, reputation = true, seasonal = true }

local function matches(a, actor)
    return id(actor) and (not a.npc or a.npc == actor) and
        (not a.target or (a.targetKind == "npc" and a.target == actor))
end

-- Called by the final action validator as well as by local recovery.
-- An independent provider must explicitly classify even an untimed pickup.
function recovery.Guard(a, facts, read, needs, now)
    local player, reason = condition()
    if not player then return reason end
    local scope = ns.Settings.Get("scope")
    if a.quest and scope ~= "world" and facts.zone ~= scope then return "scope", true end
    if ns.Settings.Get("group") == "defer" and (a.kind == "group" or (a.quest and facts.group ~= false)) then
        return "groupDeferred", true
    end
    if not a.quest then return end
    local m = facts.mechanics
    if not plain(m) or m.known ~= true then return "manual" end
    for field in next, m do if not fields[field] then return "manual" end end
    local db, status = ns.QuestData.Lookup(a.quest, true)
    if status == "unknown" then return "manual" end
    if not (m.limit == 0 or id(m.limit)) or (db and db.timeLimit ~= m.limit) then return "timer" end
    local start = a.kind == "accept"
    if not start and m.limit == 0 and hasTimer(a.quest, ns.Character.Read("flags", a.quest)) then return "timer" end
    if m.limit > 0 then
        local required = journey(m, facts.seconds)
        if not required then return "timer" end
        local left = m.limit
        if not start then
            local timer = read("timer", a.quest)
            if timer.total ~= m.limit or not seconds(timer.deadline) then return "timer" end
            left = timer.deadline - now
            needs.deadline = timer.deadline
        end
        if required > left then return "timer", true end
        needs.slack, needs.limit = left - required, m.limit
    end
    if m.seasonal ~= nil or (db and db.holiday) then
        local season = m.seasonal
        if not plain(season) or not id(season.id) or (db and db.holiday ~= season.id)
            or not seconds(season.opens) or not seconds(season.closes) or season.opens >= season.closes then
            return "seasonal"
        end
        local required = journey(m, facts.seconds)
        if not required then return "seasonal" end
        if now < season.opens or now + required >= season.closes then return "seasonal", true end
        needs.closes = season.closes
    end
    if start and (m.starter ~= nil or (db and db.itemOnly)) then
        if not id(m.starter) then return "starter" end
        if db then
            local found = false
            for _, item in ipairs(db.starterItems) do if item == m.starter then found = true end end
            if not found then return "starter" end
        end
        local count = read("item", m.starter).count
        if not count or count < 1 then return "starter", count == 0 end
        needs.starter = m.starter
    end
    if m.escort ~= nil then
        local e = m.escort
        local stage = start and "ready" or a.kind == "turnIn" and "arrived" or "underway"
        if not plain(e) or not id(e.npc) or e.stage ~= stage or e.confirmed ~= true or e.group ~= true then
            return "escort"
        end
        needs.escort = e.npc
    end
    if m.summon ~= nil and a.kind ~= "turnIn" then
        local s = m.summon
        if not plain(s) or not matches(a, s.npc) or not id(s.item) then return "summon" end
        if a.kind == "useItem" then
            if s.present ~= false or s.site ~= true or s.item ~= a.item then return "summon" end
        elseif s.present ~= true or s.reachable ~= true then return "summon" end
    end
    for _, kind in ipairs({ "patrol", "rare" }) do
        local t = m[kind]
        if t ~= nil and a.kind ~= "turnIn" then
            if not plain(t) or not matches(a, t.npc) or t.seenAt ~= now
                or t.reachable ~= true or t.alive ~= true then return "sighting" end
        end
    end
    if m.pvp ~= nil then
        if ns.Settings.Get("pvp") == "defer" then return "pvpDeferred", true end
        if m.pvp ~= true or player.pvp ~= true then return "pvp" end
        needs.pvp = true
    end
    if m.reputation ~= nil then
        local rep = m.reputation
        if not plain(rep) or not id(rep.faction) or not id(rep.standing) or rep.standing > 8
            or not seconds(rep.points) then return "reputation" end
        local r = read("reputation", rep.faction)
        if r.accountWide ~= false or not r.reaction or not r.lower or not r.standing then return "reputation" end
        if r.reaction < rep.standing or (r.reaction == rep.standing and r.standing - r.lower < rep.points) then
            return "reputation", true
        end
    end
end

-- Read-only fallback for a player without an installed policy provider.
function recovery.Advice(q)
    local c, reason = condition()
    if not c then return recovery.Manual(reason) end
    local flags = ns.Character.Read("quest", q)
    if ns.Character.Current(flags) and flags.failed then return recovery.Manual("failed") end
    local db = ns.QuestData.Lookup(q, true)
    local text = {}
    if flags.removed and not flags.completed then text[#text + 1] = recovery.Manual("removed") end
    if (db and db.timeLimit > 0) or (flags.active and hasTimer(q, flags)) then
        text[#text + 1] = recovery.Manual("timer")
    end
    if db and db.itemOnly and flags.active == false then text[#text + 1] = recovery.Manual("starter") end
    if db and db.holiday then text[#text + 1] = recovery.Manual("seasonal") end
    return #text > 0 and table.concat(text, " ") or recovery.Manual()
end

local function read(kind, key)
    local result = ns.Character.Read(kind, key)
    if ns.Character.Current(result) then return result end
end

local function scope(requests)
    if not plain(requests) then return end
    local ids, seen = {}, {}
    for i, a in next, requests do
        if not id(i) or i > 8 or not plain(a) or not id(a.quest) or seen[a.quest] or a.kind == "defer" then return end
        ids[#ids + 1], seen[a.quest] = a.quest, a
    end
    for i = 1, #ids do if not requests[i] then return end end
    table.sort(ids)
    return ids, seen
end

local function manual(row, why)
    row.state, row.reason, row.manual = "manual", why, recovery.Manual(why)
    return row
end

local function reviewOne(a, inspect, map, previous, nextState)
    local q = a.quest
    local flags = read("flags", q)
    local row = { quest = q, lock = false }
    if not flags or flags.active == nil or flags.completed == nil then
        nextState[q] = previous[q]
        row.lock = not flags or flags.active ~= false or previous[q] ~= nil
        return manual(row, "evidence")
    end
    -- A removal event alone cannot distinguish a turn-in from abandonment.
    if not flags.active and flags.repeatable == false and (flags.completed or flags.turnedInAt or flags.completedAt) then
        row.state, row.reason = "resolved", "credit"
        return row
    end
    if flags.active then
        nextState[q] = "active"
        local quest = read("quest", q)
        if not quest or quest.failed ~= false then
            row.lock = not quest or quest.failed == nil
            return manual(row, quest and quest.failed and "failed" or "evidence")
        end
    elseif previous[q] or flags.removed then
        nextState[q] = "removed"
    end
    local facts
    local action = ns.Actions.Check(a, function(copy)
        facts = inspect(copy)
        if not plain(facts) or facts.origin ~= map then return nil end
        return facts
    end)
    local m = plain(facts) and facts.mechanics
    if flags.active then
        local db, status = ns.QuestData.Lookup(q, true)
        row.lock = not plain(m) or m.known ~= true or m.escort ~= nil or m.limit ~= 0
            or (db and db.timeLimit > 0) or status == "unknown" or action.reason == "timer" or hasTimer(q, flags)
    end
    if nextState[q] == "removed" and (a.kind ~= "accept" or not plain(facts) or facts.retake ~= true) then
        return manual(row, "removed")
    end
    if action.state ~= "feasible" then
        local why = action.reason
        if flags.active and plain(m) and m.escort ~= nil then why = "escort" end
        return manual(row, why)
    end
    if not seconds(action.cost.seconds) then return manual(row, "cost") end
    row.state, row.action, row.seconds = "feasible", action, action.cost.seconds
    row.slack = action.requires.slack
    return row
end

local function prefer(a, b)
    if not b then return true end
    if a.lock ~= b.lock then return a.lock == true end
    if a.lock and a.slack ~= b.slack then return (a.slack or math.huge) < (b.slack or math.huge) end
    if a.seconds ~= b.seconds then return a.seconds < b.seconds end
    return a.quest < b.quest
end

-- Pass an already safety-filtered shortlist of equal coverage priority,
-- including any active timed quest and escort. No speculative state changes.
function recovery.New()
    local visit, previous, last, issued, version = {}, {}, nil, nil, 0
    function visit.Current(_, report)
        return report ~= nil and report == issued and recovery.Current(report)
    end

    function visit.Begin(_, requests, inspect)
        version, issued = version + 1, nil
        local token = version
        local ids, byID = scope(requests)
        if not ids or type(inspect) ~= "function" then return nil, "scope" end
        local serial, now = ns.Character.Stamp()
        local report = { mode = "advisory", rows = {}, serial = serial, at = now }
        local player, position, travel, map
        local nextState, best, current, hold, locks = {}, nil, nil, nil, 0
        local fallback, i, closed = nil, 0, false
        -- Keep the batch private. Check a single action per worker step
        -- and reserve a final step for the decision and freshness check.
        return function()
            if closed then return nil, "closed" end
            local latest, at = ns.Character.Stamp()
            if token ~= version or serial ~= latest or at ~= now then closed = true return nil, "changed" end
            if not player then
                local reason
                player, reason = condition()
                if not player then closed = true return manual(report, reason) end
                position, travel = read("map"), read("travel")
                if not position or not position.uiMapID or not travel or travel.onTaxi ~= false then
                    closed = true
                    return manual(report, "position")
                end
                map = position.uiMapID
                if last and last.session ~= player.session then previous, last = {}, nil end
            end
            if i < #ids then
                i = i + 1
                local q = ids[i]
                local row = reviewOne(byID[q], inspect, map, previous, nextState)
                report.rows[i] = row
                if row.state == "manual" then fallback = fallback or row.reason end
                if row.lock then
                    locks = locks + 1
                    if row.state ~= "feasible" then hold = row.reason end
                end
                if row.state == "feasible" then
                    if last and q == last.quest then current = row end
                    if prefer(row, best) then best = row end
                end
                return false
            end
            closed = true
            if not ns.Character.Current(position) or not ns.Character.Current(travel) then return nil, "changed" end
            -- Never detour from a live commitment which cannot be revalidated.
            if hold or locks > 1 then
                previous, last = nextState, { session = player.session }
                return manual(report, hold or "manual")
            end
            if not best then
                previous, last = nextState, { session = player.session }
                if fallback then return manual(report, fallback) end
                report.state, report.reason = "resolved", "credit"
                return report
            end
            local moved = last and last.map and map ~= last.map
            local kept = current and current.quest == best.quest
            report.reason = best.lock and "priority" or moved and "relocated" or "cost"
            -- Small price changes never justify a reversal. A new map, lost
            -- feasibility or an urgent commitment always overrides the dwell.
            if current and not moved and not best.lock and not kept then
                local gain = current.seconds - best.seconds
                if ns.Settings.Keep(now - last.since, current.seconds, gain) then
                    best, kept, report.reason = current, true, "stable"
                end
            end
            if not recovery.Current(best.action) or version ~= token then return nil, "changed" end
            previous, last = nextState, { quest = best.quest, map = map, session = player.session,
                since = kept and not moved and last.since or now }
            report.state, report.selected = "feasible", best
            issued = report
            return report
        end
    end

    function visit:Review(requests, inspect)
        local step, why = self:Begin(requests, inspect)
        if not step then return nil, why end
        local result
        repeat result, why = step() until result ~= false
        return result, why
    end
    return visit
end

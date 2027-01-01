-- Controlled player, planner and map evidence. IDs from the ledger, visits
-- and material fixtures. Replay actual pack IDs separately in verify_runtime.
local fixture = dofile("tests/fixtures/character.lua")
local attach = dofile("tests/fixtures/dashboard.lua")
local function exercise(suffix, german)
    local character, f, e, ledger, ns = fixture(suffix)
    f:login()
    f.locale = german and "deDE" or "enUS"
    local ui = attach(e)
    assert(e.SLASH_POLESTARCOMPANIONDASH1 == "/pcdash" and ui.made == 0)
    local visits, shopping = german and "Besuche" or "Visits", german and "Einkauf" or "Shopping"
    local refresh = german and "Aktualisieren" or "Refresh"
    ui.toggle()
    assert(ui:finish() == 1)
    ui:has("QuestDB 0.5.1")
    ui:has("Polestar Companion")
    local before = ui.made
    local ids = { 17, 27, 28, 47, 60, 62, 87, 151, 257, 282, 287, 555, 7321 }
    local valid, lookups = true, 0
    ns.QuestData.Catalog = function()
        return { count = #ids, outside = 396, current = function() return valid end,
            at = function(i) lookups = lookups + 1 return ids[i] end }
    end
    ledger.Rules = function(id)
        if id == 17 then return end
        return { complete = true, zone = id == 27 and 1412 or 1429, minLevel = id == 60 and 3 or nil,
            choice = id == 555 and 7321 or nil }
    end
    f.flags[27], f.active, f.ready = true, 151, false
    e.C_QuestLog.IsComplete = function() return false end
    e.C_QuestLog.IsQuestDisabledForSession = function() return false end
    f.objectives = { { type = "item", finished = false, numFulfilled = 2, numRequired = 8 } }
    local clock = 0
    e.debugprofilestop = function() clock = clock + 1 return clock end
    ui:click(refresh)
    local callback = assert(ui.frame.scripts.OnUpdate)
    callback()
    assert(lookups == 0)
    callback()
    assert(lookups == 1)
    ui.toggle()
    assert(not ui.frame.scripts.OnUpdate)
    ui.toggle()
    callback()
    assert(lookups == 1)
    ui.frame.scripts.OnUpdate()
    f:fire("QUEST_LOG_UPDATE")
    ui:finish()
    ui:has(german and "Daten geändert" or "Evidence changed")
    ui:click(refresh)
    ui.frame.scripts.OnUpdate()
    f:fire("PLAYER_STARTED_MOVING")
    assert(ui:finish() == #ids)
    ui:has("396")
    ui:has("13 IDs")
    ui:has("1/11")
    ui:has(german and "1 erfüllt" or "1 credited")
    ui:has(german and "Ohne Karte" or "Unassigned")
    ui.rows[2]:click()
    ui:has("1412")
    ui:has("1/1")
    ui:has("Quest 27")
    ui:click(german and "Alle Karten" or "All maps")
    ui:walk(ids)
    ui:search(555)
    ui:has("Quest 555")
    ui:has("Quest 7321")
    ui:search(2955)
    ui:has(german and "Quest-ID fehlt" or "Quest ID outside")
    assert(lookups == #ids + 1)
    ui:click(german and "Alle Karten" or "All maps")
    ui:click("Quests")
    ui.frame.scripts.OnMouseWheel(nil, -1)
    ui:has("Quest 7321")
    ui.frame.scripts.OnMouseWheel(nil, 1)
    ui:has("Quest 17")
    ui:click(german and "Gesperrt" or "Blocked")
    ui:has(german and "Mindeststufe 3" or "minimum level 3")
    ui.rows[1]:click()
    ui:has("Quest 60")
    ui:has(german and "möglich" or "possible")
    ui:click(visits)
    ui:has(german and "Keine aktuelle Prüfung" or "No current review")
    ui:click(shopping)
    ui:has(german and "Noch 6 benötigt" or "6 still needed")
    -- Capture the public report shapes. No code in the dashboard starts a planner.
    local serial, at = character.Stamp()
    local visit = ns.Readiness.New("mine/57", 0, 100)
    local area = visit:Review(1, { { quest = 60, slot = 1 } }, function()
        return { serial = serial, at = at, ledger = ledger.Lookup(60), site = { current = true, matches = true } }
    end)
    assert(area and #area.returns == 1)
    local bundle = { serial = serial, at = at, area = area,
        dungeon = { map = 34, decision = "blocked", blockers = { { reason = "lockout" } }, rows = {},
            returns = { { quest = 389, hold = "prerequisite", trigger = { kind = "completed", key = 373 } } } },
        materials = { state = "feasible", limited = true, steps = {
            { item = 2320, quantity = 4, kind = "vendor", copper = 40 } } },
        planner = { selected = { quest = 555, reason = "protect" } } }
    local current = true
    ns.Scheduler.Plan = function() return { dashboard = bundle }, 1, current end
    ui:click(visits)
    ui:has("mine/57")
    ui:has(german and "Sperrzeit" or "Lockout")
    ui:click(german and "Rückkehr" or "Returns")
    ui:has("373")
    ui:has("Quest 60")
    ui:click(shopping)
    ui:has("2320")
    ui:has(german and "40 Kupfer" or "40 copper")
    ui:click(german and "Warum?" or "Why?")
    ui:has(german and "Verlust vermeiden" or "Prevent loss")
    ns.Scheduler.Plan = function()
        if current then
            return { action = { state = "feasible", request = { kind = "buy", quantity = 4, item = 2320 },
                cost = { copper = 40 } } }, 2, true
        end
        return { dashboard = bundle }, 3, false
    end
    ui:click(shopping)
    ui:has("2320")
    ui:has(german and "40 Kupfer" or "40 copper")
    current = false
    ui:click(shopping)
    assert(not ui:screen():find("2320"))
    ns.Scheduler.Plan = function() return { dashboard = bundle }, 4, true end
    bundle.at = at - 1
    ui:click(visits)
    assert(not ui:screen():find("mine"))
    local settings = e.SlashCmdList.POLESTARCOMPANIONSETTINGS
    -- Each fake clock read advances 0.2 ms. The same visible callback
    -- should yield earlier in low mode without changing the catalog.
    e.debugprofilestop = function() clock = clock + 0.2 return clock end
    local start = lookups
    ui:click(refresh)
    ui.frame.scripts.OnUpdate()
    assert(lookups == start + 3)
    settings("performance low")
    ui.frame.scripts.OnUpdate()
    assert(not ui.frame.scripts.OnUpdate)
    ui:click(refresh)
    ui.frame.scripts.OnUpdate()
    assert(lookups == start + 4)
    ui:finish()
    ui:has("13 IDs")
    settings("performance normal")
    settings("scope 1412")
    ui:click(refresh)
    ui:finish()
    ui:has("Quest 27")
    ui:has("1/1")
    ui:click(german and "Alle Karten" or "All maps")
    ui:has("13 IDs")
    settings("scope 1450")
    ui:click(refresh)
    ui:finish()
    ui:has(german and "Keine Einträge" or "No rows")
    ui:has("13 IDs")
    valid = false
    ui:click(shopping)
    assert(not ui:screen():find("13 IDs"))
    valid = true
    ui:click(refresh)
    ui.frame.scripts.OnUpdate()
    ns.CodexSource = function() return e end
    ui:finish()
    ui:has(german and "Daten geändert" or "Evidence changed")
    f.combat = true
    ui:click(refresh)
    assert(ui:finish() == 1)
    f.combat = false
    ns.QuestData.Catalog = function() error("private") end
    ui:click(refresh)
    ui:finish()
    assert(not ui:screen():find("private"))
    ui:click(german and "Schließen" or "Close")
    assert(not ui.frame:IsShown() and ui.made == before and not ui.frame.scripts.OnUpdate)
    assert(ns.Scheduler.Status().state == "stopped")
end
exercise("", false)
exercise("_Camelot", true)
print("PASS: lazy dashboard, fixed pool, cancellation, progress, holds, visits, triggers, shopping and decisions (enUS/deDE mock)")

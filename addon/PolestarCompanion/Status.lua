local _, ns = ...
local messages = {
    enUS = {
        character = "Level %s, class ID %s, race ID %s. Quests %s, standard cap %s. Copper %s. Storage %s.",
        item = "Item %s. Carried %s. Character bank %s (%s). Storage %s.",
        live = "current", stale = "historical", ready = "enabled", unavailable = "unavailable",
        summary = "Polestar Companion (dev) — Client %s. Guide API %s. Travel estimates %s. QuestDB %s. Quest coverage unknown.",
        data = { ready = "ready", loading = "loading", unloaded = "not loaded", disabled = "disabled",
            missing = "unavailable", incompatible = "incompatible", unknown = "unknown" },
        match = "matches build 70790", different = "differs from build 70790", unknown = "unknown",
        missing = "unavailable", unsupported = "unsupported", incomplete = "incomplete", present = "v1 detected",
    },
    deDE = {
        character = "Stufe %s, Klassen-ID %s, Volks-ID %s. Quests %s, Standardlimit %s. Kupfer %s. Speicher %s.",
        item = "Gegenstand %s. Mitgeführt %s. Charakterbank %s (%s). Speicher %s.",
        live = "aktuell", stale = "früherer Stand", ready = "aktiv", unavailable = "nicht verfügbar",
        summary = "Polestar Companion (Test) — Client %s. Guide-API %s. Reisezeitschätzung %s. QuestDB %s. Questabdeckung unbekannt.",
        data = { ready = "bereit", loading = "wird geladen", unloaded = "nicht geladen", disabled = "deaktiviert",
            missing = "nicht verfügbar", incompatible = "inkompatibel", unknown = "unbekannt" },
        match = "entspricht Build 70790", different = "weicht von Build 70790 ab", unknown = "unbekannt",
        missing = "nicht verfügbar", unsupported = "nicht unterstützt", incomplete = "unvollständig", present = "v1 erkannt",
    },
}

local function status(message)
    if type(message) == "string" then message = message:match("^%s*(.-)%s*$") end
    local result = ns.Inspect()
    local text = messages[result.locale]
    local q = type(message) == "string" and message:match("^recovery%s+(%d+)$")
    if q and #q <= 10 and tonumber(q) > 0 and tonumber(q) <= 2147483647 then
        print(ns.Recovery.Advice(tonumber(q)))
        return
    end
    if message == "character" then
        local who, log = ns.Character.Read("identity"), ns.Character.Read("log")
        print(text.character:format(who.level or "?", who.classID or "?", who.raceID or "?",
            log.quests or "?", log.standardCap or "?", ns.Character.Read("money").copper or "?",
            who.storage == "ready" and text.ready or text.unavailable))
        return
    end
    local item = type(message) == "string" and message:match("^item%s+(%d+)$")
    if item and #item <= 10 and tonumber(item) > 0 and tonumber(item) <= 2147483647 then
        local held, bank = ns.Character.Read("item", tonumber(item)), ns.Character.Read("bank", tonumber(item))
        local label = bank.state == "known" and text.live or (bank.state == "stale" and text.stale or text.unknown)
        print(text.item:format(item, held.count or "?", bank.count or "?", label,
            bank.storage == "ready" and text.ready or text.unavailable))
        return
    end
    print(text.summary:format(text[result.client], text[result.guides], text[result.estimates],
        text.data[ns.QuestData.Status()]))
end

ns.Bind("", "/pcstatus", status)

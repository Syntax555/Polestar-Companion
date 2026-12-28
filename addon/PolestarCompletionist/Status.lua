local _, ns = ...
local messages = {
    enUS = {
        summary = "Polestar Completionist (dev) — Client %s. Guide API %s. Travel estimates %s. QuestDB %s. Quest coverage unknown.",
        data = { ready = "ready", loading = "loading", unloaded = "not loaded", disabled = "disabled",
            missing = "unavailable", incompatible = "incompatible", unknown = "unknown" },
        match = "matches build 70790", different = "differs from build 70790", unknown = "unknown",
        missing = "unavailable", unsupported = "unsupported", incomplete = "incomplete", present = "v1 detected",
    },
    deDE = {
        summary = "Polestar Completionist (Test) — Client %s. Guide-API %s. Reisezeitschätzung %s. QuestDB %s. Questabdeckung unbekannt.",
        data = { ready = "bereit", loading = "wird geladen", unloaded = "nicht geladen", disabled = "deaktiviert",
            missing = "nicht verfügbar", incompatible = "inkompatibel", unknown = "unbekannt" },
        match = "entspricht Build 70790", different = "weicht von Build 70790 ab", unknown = "unbekannt",
        missing = "nicht verfügbar", unsupported = "nicht unterstützt", incomplete = "unvollständig", present = "v1 erkannt",
    },
}

local function status()
    local result = ns.Inspect()
    local text = messages[result.locale]
    print(text.summary:format(text[result.client], text[result.guides], text[result.estimates],
        text.data[ns.QuestData.Status()]))
end

_G.SLASH_POLESTARCOMPLETIONIST1 = "/pcstatus"
_G.SlashCmdList.POLESTARCOMPLETIONIST = status

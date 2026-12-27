local _, ns = ...
local messages = {
    enUS = {
        summary = "Polestar Completionist (dev) — Client %s. Guide API %s. Travel estimates %s. Quest coverage unknown.",
        match = "matches build 70790", different = "differs from build 70790", unknown = "unknown",
        missing = "unavailable", unsupported = "unsupported", incomplete = "incomplete", present = "v1 detected",
    },
    deDE = {
        summary = "Polestar Completionist (Test) — Client %s. Guide-API %s. Reisezeitschätzung %s. Questabdeckung unbekannt.",
        match = "entspricht Build 70790", different = "weicht von Build 70790 ab", unknown = "unbekannt",
        missing = "nicht verfügbar", unsupported = "nicht unterstützt", incomplete = "unvollständig", present = "v1 erkannt",
    },
}

local function status()
    local result = ns.Inspect()
    local text = messages[result.locale]
    print(text.summary:format(text[result.client], text[result.guides], text[result.estimates]))
end

_G.SLASH_POLESTARCOMPLETIONIST1 = "/pcstatus"
_G.SlashCmdList.POLESTARCOMPLETIONIST = status

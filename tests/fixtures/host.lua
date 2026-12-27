-- Minimal documented Polestar surfaces from docs/research/polestar-api.md.
-- The scaffold must never invoke any of these functions.
return function()
    local calls = 0
    local function unexpected()
        calls = calls + 1
        error("unexpected host call")
    end
    return {
        API = { version = 1, ReplaceSteps = unexpected },
        Lookup = { RegisterPlanner = unexpected, BuildGuide = unexpected },
        RegisterGuide = unexpected,
        Engine = { SetGuide = unexpected },
        Nav = { API = { version = 1, Estimate = unexpected } },
    }, function() return calls end
end

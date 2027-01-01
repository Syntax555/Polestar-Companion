-- Inspect the packaged Lua closures offline. No debug API or locale exports
-- are needed in the addon. Reject missing keys and incompatible format fields.
local fixture = dofile("tests/fixtures/character.lua")
local function upvalue(fn, key, seen)
    seen = seen or {}
    if seen[fn] then return end
    seen[fn] = true
    local i = 1
    while true do
        local name, v = debug.getupvalue(fn, i)
        if not name then return end
        if name == key then return v end
        if type(v) == "function" then
            local nested = upvalue(v, key, seen)
            if nested then return nested end
        end
        i = i + 1
    end
end

local function fields(text)
    local matches = {}
    for value in text:gmatch("%%[%.%d]*[a-zA-Z]") do matches[#matches + 1] = value end
    return table.concat(matches, ",")
end

local function compare(en, de, name)
    assert(type(en) == type(de), name)
    if type(en) == "table" then
        local count = 0
        for key, value in pairs(en) do count = count + compare(value, de[key], name .. "." .. key) end
        for key in pairs(de) do assert(en[key], name .. "." .. key) end
        assert(count > 0)
        return count
    end
    assert(type(en) == "string" and en:find("%S") and de:find("%S"), name)
    assert(fields(en) == fields(de), name)
    return 1
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    local _, _, e, _, ns = fixture(suffix)
    local count = 0
    for _, name in ipairs({ "", "SPIKE", "CHOICE", "LEDGER", "GUIDE", "SETTINGS", "MATERIALS", "DIAG" }) do
        local cmd = e.SlashCmdList["POLESTARCOMPANION" .. name]
        local t = assert(upvalue(cmd, "messages"), name)
        count = count + compare(t.enUS, t.deDE, name)
    end
    local labels = assert(upvalue(e.SlashCmdList.POLESTARCOMPANIONDASH, "labels"))
    count = count + compare(labels(false), labels(true), "dashboard")
    local controls = assert(upvalue(ns.Controls.Login, "labels"))
    count = count + compare(controls(false), controls(true), "controls")
    local advice = assert(upvalue(ns.Recovery.Manual, "advice"))
    for name, pair in pairs(advice) do count = count + compare(pair[1], pair[2], name) end
    print(("PASS: %d English/German key pairs with matching format fields"):format(count))
end

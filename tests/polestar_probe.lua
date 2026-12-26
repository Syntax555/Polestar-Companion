-- Offline only. Run against the pinned upstream tree with Lua 5.3+.
-- Only guide registration, lookup and public wrappers are real here.
local function noop() end
local ns = {
    L = setmetatable({}, {__index = function(_, k) return k end}),
    Lookup = {}, Hooks = {ItemClick = noop}, GuideTexts = {Prepare = noop},
    OnInit = noop, OnLogin = noop, On = noop, RegisterEvent = noop,
    Debug = noop, RegisterDefaults = noop, EscapeText = function(s) return s end,
}
local env = {
    type = type, pairs = pairs, ipairs = ipairs, next = next, tonumber = tonumber,
    tostring = tostring, string = string, table = table, math = math,
    rawget = rawget, setmetatable = setmetatable, select = select,
}
for _, path in ipairs({"Core/Guides.lua", "Lookup/Guide.lua", "Core/API.lua"}) do
    assert(loadfile(arg[1] .. "/addon/Polestar/" .. path, "t", env))("Polestar", ns)
end

local lookup, api = ns.Lookup, ns.API
assert(api.version == 1)
local development = arg[2] == "next"
assert(development or arg[2] == "release")
assert((type(api.GetProgressSnapshot) == "function") == development)
local registered, why = ns.RegisterPack({
    addon = "Probe", id = "probe", format = 14, title = "Probe",
    author = "Test", version = "1", license = "Fixture",
})
assert(registered == development and (registered or why == "Needs a newer Polestar."))
local function rejected(reason, result, detail)
    assert(not result and detail == reason, tostring(detail))
end

-- Synthetic chapter key and note. No invented game identifiers.
lookup.RegisterPlanner("completionprobe", function(chapter)
    if chapter == "empty" then return {steps = {}} end
    return {title = chapter, steps = {{goals = {{t = "note", text = "Review"}}}}}
end)
rejected("unknown", lookup.BuildGuide("completionprobe", nil))
rejected("noguide", lookup.BuildGuide("completionprobe", "empty"))
rejected("pack not registered", ns.RegisterGuide({id = "missing/start", pack = "missing"}))
local guide = assert(lookup.BuildGuide("completionprobe", "start"))
assert(guide.id == "lookup/completionprobe/start" and guide.pack == "lookup")
assert(ns.RegisterGuide(guide))

-- The real wrapper refuses during dispatch, even if pcall succeeds.
local dispatch, calls = true, 0
ns.Dispatching = function() return dispatch end
ns.Engine = {ReplaceSteps = function(id, steps)
    calls = calls + 1
    assert(id == guide.id and steps == guide.steps)
    return true
end}
local ok, accepted, reason = pcall(api.ReplaceSteps, guide.id, guide.steps)
assert(ok and accepted == false and reason == "busy" and calls == 0)
dispatch = false
assert(api.ReplaceSteps(guide.id, guide.steps) and calls == 1)
-- A missing QuestDB produces the same false as a negative lookup.
local syntheticItem = 1
assert(ns.QuestDB == nil and api.IsItemNeeded(syntheticItem) == false)
ns.QuestDB = {IsItemNeeded = function() return false end}
assert(api.IsItemNeeded(syntheticItem) == false)
print(arg[2], "PASS: format 14 and snapshot availability, guide registration, invalid inputs, dispatch refusal, retry forwarding, ambiguous item result")

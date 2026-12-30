-- Read on demand. A matching API surface says nothing about loaded quest data.
local _, ns = ...

local function read(check, fallback)
    local ok, value = pcall(check)
    if ok then return value end
    return fallback
end

function ns.Locale()
    local ok, value = pcall(_G.GetLocale)
    return ok and value == "deDE" and "deDE" or "enUS"
end

local function client()
    local version, build, _, interface = _G.GetBuildInfo()
    local secret = _G.issecretvalue
    if secret and (secret(version) or secret(build) or secret(interface)) then return "unknown" end
    if type(version) ~= "string" or not version:match("^%d+%.%d+%.%d+$")
            or type(build) ~= "string" or not build:match("^%d+$")
            or type(interface) ~= "number" or interface <= 0 or interface % 1 ~= 0 then
        return "unknown"
    end
    local match = version == "1.60.1" and build == "70790" and interface == 16001
    return match and "match" or "different", build, interface
end

function ns.ClientBuild()
    return read(client, "unknown")
end

local function version(api)
    if api == nil then return "missing" end
    if type(api) ~= "table" or type(api.version) ~= "number" then return "unknown" end
    if api.version ~= 1 then return "unsupported" end
    return "present"
end

local function guides()
    local host = _G.Polestar
    local status = version(host and host.API)
    if status ~= "present" then return status end
    local lookup, engine = host.Lookup, host.Engine
    if type(lookup) ~= "table" or type(lookup.RegisterPlanner) ~= "function"
            or type(lookup.BuildGuide) ~= "function" or type(host.RegisterGuide) ~= "function"
            or type(engine) ~= "table" or type(engine.SetGuide) ~= "function"
            or type(host.API.ReplaceSteps) ~= "function" then
        return "incomplete"
    end
    return "present"
end

local function estimates()
    local host = _G.Polestar
    local nav = host and host.Nav
    local api = nav and nav.API
    local status = version(api)
    if status == "present" and type(api.Estimate) ~= "function" then return "incomplete" end
    return status
end

-- A time estimate can include a straight-line fallback. The caller must
-- establish access independently. Do not change any navigation target.
function ns.EstimateTravel(map, x, y)
    if read(estimates, "unknown") ~= "present" then return nil, "nav" end
    local ok, seconds, why = pcall(_G.Polestar.Nav.API.Estimate, nil, nil, nil, map, x, y)
    if not ok then return nil, "unknown" end
    if why == "busy" or why == "invalid" then return nil, why end
    if why == nil and type(seconds) == "number" and seconds >= 0 and seconds < math.huge then return seconds end
    return nil, "unknown"
end

function ns.Inspect()
    local ok, state, build, interface = pcall(client)
    return {
        locale = ns.Locale(),
        client = ok and state or "unknown",
        build = ok and build or nil, interface = ok and interface or nil,
        guides = read(guides, "unknown"),
        estimates = read(estimates, "unknown"),
    }
end

-- The spike and normal playback share one v1 listener. A late host must
-- show an ordinary guide before we know where to return the player.
local session
local function observe(host)
    if type(host.On) ~= "function" or type(host.Off) ~= "function" then return end
    if session and session.host == host then return session end
    local s = { host = host }
    s.handle = host.On("GUIDE_CHANGED", function(active)
        local id = type(active) == "string" and active or nil
        if id ~= s.active then
            s.active, s.pending, s.refresh = id, nil, nil
        end
    end)
    if not s.handle then return end
    if session then
        session.pending, session.refresh = nil, nil
        pcall(session.host.Off, session.handle)
    end
    session = s
    return s
end

function ns.GuideAccess(check)
    if check.client ~= "match" or check.guides ~= "present"
        or type(_G.IsLoggedIn) ~= "function" or _G.IsLoggedIn() ~= true then return nil, "unavailable" end
    local host = _G.Polestar
    local s = observe(host)
    if not s then return nil, "unavailable" end
    local api = host.Nav and host.Nav.API
    if not api or api.version ~= 1 or type(api.Active) ~= "function" then return nil, "nav" end
    return s, api
end

if _G.Polestar then
    local check = ns.Inspect()
    if check.client == "match" and check.guides == "present" then pcall(observe, _G.Polestar) end
end

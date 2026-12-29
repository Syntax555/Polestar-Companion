-- Read on demand. A matching API surface says nothing about loaded quest data.
local _, ns = ...

local function read(check, fallback)
    local ok, value = pcall(check)
    if ok then return value end
    return fallback
end

local function locale()
    return _G.GetLocale() == "deDE" and "deDE" or "enUS"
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
    if version == "1.60.1" and build == "70790" and interface == 16001 then return "match" end
    return "different"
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
    return {
        locale = read(locale, "enUS"),
        client = ns.ClientBuild(),
        guides = read(guides, "unknown"),
        estimates = read(estimates, "unknown"),
    }
end

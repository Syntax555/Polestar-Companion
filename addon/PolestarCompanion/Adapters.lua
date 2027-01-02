-- Read on demand. A matching API surface says nothing about loaded quest data.
local addon, ns = ...

local function read(check, fallback)
    local ok, value = pcall(check)
    if ok then return value end
    return fallback
end

function ns.Locale()
    local ok, value = pcall(_G.GetLocale)
    return ok and value == "deDE" and "deDE" or "enUS"
end

-- Phase 35 cannot see us. Only permit a single writer, even during load
-- or a queued update. A conflict stays latched until a clean reload.
local legacy = "PolestarCompletionist"
local function exclusive()
    local api, secret = _G.C_AddOns, _G.issecretvalue
    if addon ~= "PolestarCompanion" or not api or _G.PolestarCompletionistCharDB ~= nil
        or _G.SLASH_POLESTARCOMPLETIONIST1 or _G.SlashCmdList.POLESTARCOMPLETIONIST then return false end
    local exists = api.DoesAddOnExist(legacy)
    local loading, loaded = api.IsAddOnLoaded(legacy)
    if secret and (secret(exists) or secret(loading) or secret(loaded)) then return false end
    return exists == false and loading == false and loaded == false
end

function ns.Owned(loadedName)
    if ns.blocked then return false end
    if loadedName ~= legacy and read(exclusive, false) then return true end
    ns.blocked = true
    if _G.print then
        _G.print(ns.Locale() == "deDE"
            and "Polestar Companion pausiert. Alte Installation oder Ladestatus unklar. Prüfe den AddOns-Ordner."
            or "Polestar Companion paused. Previous addon present or load state unclear. Check your AddOns folder.")
    end
    return false
end

ns.Owned()

function ns.Bind(suffix, alias, callback)
    if ns.blocked or (ns.FieldReadOnly and suffix ~= "DIAG") then return end
    local key = "POLESTARCOMPANION" .. suffix
    local token = "SLASH_" .. key .. "1"
    if _G[token] or _G.SlashCmdList[key] then return end
    _G[token] = alias
    _G.SlashCmdList[key] = function(input)
        if ns.Owned() then return callback(input) end
    end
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

-- The spike, commands and opt-in guide share one v1 listener. A late host must
-- show an ordinary guide before we know where to return the player.
local session
local function observe(host)
    if type(host.On) ~= "function" or type(host.Off) ~= "function" then return end
    if session and session.host == host then return session end
    local s = { host = host, selection = 0 }
    s.handle = host.On("GUIDE_CHANGED", function(active)
        local id = type(active) == "string" and active or nil
        if session == s and id and id == s.active and id ~= s.expected and s.route and s.route.alpha then
            local chapter = s.route.alpha[id]
            if chapter then chapter.changed = true end
        end
        if id ~= s.active then
            s.selection = s.selection + 1
            s.active, s.pending, s.refresh = id, nil, nil
        end
        -- A confirmed SetGuide or replacement fires exactly one notification.
        -- An unexpected same-ID event could be another writer. Revoke even if
        -- the player returns to the old guide before the next worker callback.
        if session == s and s.alpha then
            if id and id == s.expected then
                s.expected = nil
                s.alpha.active, s.alpha.selection = id, s.selection
            else
                s.alpha = nil
                ns.Alpha.Selection()
            end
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
    if not ns.Owned() or check.client ~= "match" or check.guides ~= "present"
        or type(_G.IsLoggedIn) ~= "function" or _G.IsLoggedIn() ~= true then return nil, "unavailable" end
    local host = _G.Polestar
    local s = observe(host)
    if not s then return nil, "unavailable" end
    local api = host.Nav and host.Nav.API
    if not api or api.version ~= 1 or type(api.Active) ~= "function" then return nil, "nav" end
    return s, api
end

local function outOfCombat()
    local ok, combat = pcall(_G.UnitAffectingCombat, "player")
    if not ok or (_G.issecretvalue and _G.issecretvalue(combat)) then return false end
    return combat == false
end

-- A host callback can change the selected tab and return to the same ID.
-- Recheck the selection generation immediately before the next write.
function ns.GuideCurrent(s, api, selection)
    return session == s and _G.Polestar == s.host and s.host.Nav.API == api and api.version == 1
        and guides() == "present" and ns.ClientBuild() == "match" and _G.IsLoggedIn() == true
        and outOfCombat() and s.selection == selection and ns.Owned()
end

-- Serialize the two command surfaces, including callbacks from Polestar.
function ns.GuideCommand(check, publish, ...)
    local s, api = ns.GuideAccess(check)
    if not s then return api end
    if s.publishing then return "busy" end
    if not outOfCombat() then return "paused" end
    s.publishing = true
    local ok, result, detail = pcall(publish, s, api, s.selection, ...)
    s.publishing = nil
    if not ok then return "failed" end
    return result, detail
end

if not ns.FieldReadOnly and not ns.blocked and _G.Polestar then
    local check = ns.Inspect()
    if check.client == "match" and check.guides == "present" then pcall(observe, _G.Polestar) end
end

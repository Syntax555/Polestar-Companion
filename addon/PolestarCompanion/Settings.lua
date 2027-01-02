-- Per-character advisory preferences. Only the character adapter mounts and
-- replaces SavedVariables. No credentials, account profile or UI polling.
local _, ns = ...
local settings = {}
ns.Settings = settings

local messages = {
    enUS = {
        help = "/pcsettings show | reset | budget <copper|wallet> | ah <on|off> | pvp <defer|allow> | group <defer|allow>",
        more = "/pcsettings scope <world|mapID> | destination <mapID x y|clear> | stability <flexible|balanced|steady> | performance <low|normal>",
        invalid = "Invalid setting. Nothing changed. Use /pcsettings help.",
        offline = "Character settings unavailable. Check login, build and storage with /pcstatus character.",
        corrupt = "Invalid saved settings. Use /pcsettings reset to restore defaults for this character.",
        future = "Unsupported settings version. Saved settings left unchanged.",
        reset = "Character settings reset. Quest history and bank records kept.",
        saved = "Settings saved for this character.",
        summary = "Budget %s. Auction House %s. PvP %s. Group %s.",
        route = "Scope %s. Route stability %s. Performance %s. Destination %s.",
        copper = "%d copper", map = "map %d", point = "map %d (%.6g, %.6g). Use /pcguide destination",
        wallet = "available funds", world = "world", none = "none", on = "on", off = "off",
        defer = "deferred", allow = "allowed", flexible = "flexible", balanced = "balanced", steady = "steady",
        normal = "normal", low = "low",
    },
    deDE = {
        help = "/pcsettings show | reset | budget <Kupfer|wallet> | ah <on|off> | pvp <defer|allow> | group <defer|allow>",
        more = "/pcsettings scope <world|Karten-ID> | destination <Karten-ID x y|clear> | stability <flexible|balanced|steady> | performance <low|normal>",
        invalid = "Ungültige Einstellung. Nichts geändert. Verwende /pcsettings help.",
        offline = "Charaktereinstellungen fehlen. Prüfe Anmeldung, Version und Speicher mit /pcstatus character.",
        corrupt = "Ungültige Einstellungen. Mit /pcsettings reset die Standardwerte für diesen Charakter wiederherstellen.",
        future = "Unbekannte Einstellungsversion. Gespeicherte Einstellungen bleiben unverändert.",
        reset = "Charaktereinstellungen zurückgesetzt. Questverlauf und Bankdaten bleiben erhalten.",
        saved = "Einstellungen für diesen Charakter gespeichert.",
        summary = "Budget %s. Auktionshaus %s. PvP %s. Gruppe %s.",
        route = "Bereich %s. Routenstabilität %s. Leistung %s. Ziel %s.",
        copper = "%d Kupfer", map = "Karte %d", point = "Karte %d (%.6g, %.6g). Verwende /pcguide destination",
        wallet = "verfügbares Geld", world = "Welt", none = "keins", on = "an", off = "aus",
        defer = "zurückgestellt", allow = "erlaubt", flexible = "flexibel", balanced = "ausgewogen", steady = "stabil",
        normal = "normal", low = "niedrig",
    },
}

local function defaults()
    return { version = 1, budget = "wallet", ah = false, pvp = "allow", group = "allow",
        scope = "world", stability = "balanced", performance = "normal" }
end

local function integer(n, min, max)
    return type(n) == "number" and n >= min and n <= max and n % 1 == 0
end

-- No field-by-field salvage of an invalid record, especially the opt-in.
local function validated(value)
    if type(value) ~= "table" or getmetatable(value) ~= nil then return nil, "corrupt" end
    if value.version ~= 1 then
        return nil, value.version ~= nil and "future" or "corrupt"
    end
    local copy = defaults()
    for k in next, value do
        if copy[k] == nil and k ~= "destination" then return nil, "corrupt" end
    end
    if type(value.ah) ~= "boolean"
        or not (value.budget == "wallet" or integer(value.budget, 0, 2147483647))
        or not (value.scope == "world" or integer(value.scope, 1, 2147483647))
        or not (value.pvp == "defer" or value.pvp == "allow")
        or not (value.group == "defer" or value.group == "allow")
        or not (value.performance == "low" or value.performance == "normal")
        or not (value.stability == "flexible" or value.stability == "balanced" or value.stability == "steady") then
        return nil, "corrupt"
    end
    for k in next, copy do copy[k] = value[k] end
    if value.destination ~= nil then
        local point = ns.Actions.Request(value.destination)
        if not point or point.kind ~= "travel" then return nil, "corrupt" end
        copy.destination = point
    end
    return copy
end

local active, state, revision, saved = defaults(), "offline", 0, nil
local function install(value, reason)
    revision = revision + 1
    state, active = reason, value or defaults()
    if not value then
        active.ah, active.budget, active.pvp, active.group = false, 0, "defer", "defer"
    end
end

-- Called on login and owner changes, never during file loading.
function settings.Load(db)
    if not db then saved = nil return install(nil, "offline") end
    if db.settings == nil then db.settings = defaults() end
    saved = db.settings
    install(validated(saved))
end

function settings.Replace(db, value)
    local copy = validated(value)
    if not copy or state == "future" or state == "offline" then return false end
    if type(db.settings) == "table" and db.settings.version ~= nil and db.settings.version ~= 1 then return false end
    db.settings, saved = copy, copy
    install(validated(copy))
    return true
end

-- Never let an externally replaced preference section inherit approval.
-- Compare the fixed set of policy inputs without copying or walking a save.
-- An initially corrupt section still permits the explicit reset path.
function settings.Mounted(db)
    if db.settings ~= saved then return false end
    if state then return state ~= "offline" end
    local point, expected = saved.destination, active.destination
    return saved.version == active.version and saved.budget == active.budget and saved.ah == active.ah
        and saved.group == active.group and saved.pvp == active.pvp and saved.scope == active.scope
        and saved.performance == active.performance and saved.stability == active.stability
        and ((point == nil and expected == nil) or (expected and type(point) == "table"
            and point.kind == expected.kind and point.map == expected.map
            and point.x == expected.x and point.y == expected.y))
end

function settings.Status() return state or "ready" end
function settings.Revision() return revision end
function settings.Get(key)
    if key == "destination" then return ns.Actions.Request(active.destination) end
    return active[key]
end

function settings.Cap(copper)
    if active.budget == "wallet" then return copper end
    return math.min(copper, active.budget)
end

function settings.Limits()
    if active.performance == "low" then return 0.35, 16 end
    return 0.75, 64
end

function settings.Keep(elapsed, seconds, gain)
    local dwell, minimum, ratio = 30, 15, 0.2
    if active.stability == "steady" then dwell, minimum, ratio = 60, 30, 0.3
    elseif active.stability == "flexible" then dwell, minimum, ratio = 10, 5, 0.1 end
    return elapsed < dwell or gain < minimum or gain < seconds * ratio
end

-- Restrictions only withhold recommendations. Never modify ledger predicates.
function settings.Hold(fact)
    if state == "corrupt" or state == "future" then return "settings" end
    if fact.ah == true and not active.ah then return "auctionDisabled" end
    if active.scope ~= "world" and fact.zone ~= active.scope then return "scope" end
    if active.pvp == "defer" and fact.pvp ~= false then return "pvpDeferred" end
    if active.group == "defer" and fact.group ~= false then return "groupDeferred" end
    if active.budget ~= "wallet" then
        if not integer(fact.copper, 0, active.budget) then return "budget" end
    end
end

local function parse(key, arg, source)
    if key == "reset" and arg == "" then return defaults() end
    local copy = validated(source or active)
    if not copy then return end
    if key == "destination" then
        if arg == "clear" then copy.destination = nil
        else
            local map, x, y = arg:match("^(%d+)%s+([%d.,]+)%s+([%d.,]+)$")
            if not map then return end
            copy.destination = { kind = "travel", map = tonumber(map),
                x = tonumber((x:gsub(",", "."))), y = tonumber((y:gsub(",", "."))) }
        end
    elseif key == "budget" or key == "scope" then
        copy[key] = arg:match("^%d+$") and tonumber(arg) or arg
    elseif key == "ah" and (arg == "on" or arg == "off") then copy.ah = arg == "on"
    elseif key == "group" or key == "pvp" or key == "performance" or key == "stability" then copy[key] = arg
    else return end
    return validated(copy)
end

-- Controls edit a detached copy. Load or save invalidates an open editor.
function settings.Draft(reset)
    if state and state ~= "corrupt" then return nil, state end
    if state == "corrupt" and not reset then return nil, state end
    return reset and defaults() or validated(active), revision
end

function settings.Caption(key)
    return messages[ns.Locale()][key]
end

function settings.Apply(draft, expected, budget, scope, point)
    if not ns.Character.Stamp() or expected ~= revision or state and state ~= "corrupt" then
        return false, "settings"
    end
    if type(draft) ~= "table" or type(budget) ~= "string" or type(scope) ~= "string"
        or point and type(point) ~= "string" then return false, "invalid" end
    local value = parse("budget", budget == "" and "wallet" or budget, draft)
    if value then value = parse("scope", scope == "" and "world" or scope, value) end
    -- Do not round an unchanged destination through its display string.
    if value and point then value = parse("destination", point == "" and "clear" or point, value) end
    if not value then return false, "invalid" end
    if not ns.Character.SaveSettings(value, expected) then return false, "settings" end
    return true
end

local function show(t)
    local point = active.destination
    local money = active.budget == "wallet" and t.wallet or t.copper:format(active.budget)
    local scope = active.scope == "world" and t.world or t.map:format(active.scope)
    print(t.summary:format(money, active.ah and t.on or t.off, t[active.pvp], t[active.group]))
    print(t.route:format(scope, t[active.stability], t[active.performance],
        point and t.point:format(point.map, point.x, point.y) or t.none))
end

local function command(input, t)
    if type(input) ~= "string" or #input > 128 then return print(t.invalid) end
    local key, arg = input:match("^%s*(%S+)%s*(.-)%s*$")
    if not key or key == "help" and arg == "" then
        print(t.help)
        print(t.more)
        if key then return end
        key, arg = "show", ""
    end
    if not ns.Character.Stamp() or state == "offline" then return print(t.offline) end
    if state and (state ~= "corrupt" or key ~= "reset") then return print(t[state]) end
    if key == "show" and arg == "" then return show(t) end
    local value = parse(key, arg)
    if not value then return print(t.invalid) end
    if not ns.Character.SaveSettings(value) then return print(t.offline) end
    print(key == "reset" and t.reset or t.saved)
    show(t)
end

ns.Bind("SETTINGS", "/pcsettings", function(input)
    local t = messages[ns.Locale()]
    if not pcall(command, input, t) then print(t.invalid) end
end)

-- Character scope, persistence and event revisions. No polling or world scans.
local addon, ns = ...
local character, readers = {}, {}
ns.Character = character
local LIMIT = 128
local owner, store, storage, bankCount, bankOpen, savesAt, gossipOpen
local bankRoot, handIns, completions
local serial, epoch, changes, keyed, registrations = 0, 0, {}, {}, false
local untracked = {}
local active, session = false, {}
local rejected
local auctionOpen = false
local invite, summon = false, false
local timers, timerCount = {}, 0
local removed, removedCount, uncertainRemovals = {}, 0, false

local function readable(v)
    local guard = _G.issecretvalue
    if not guard or guard(v) == false then return v end
    return nil
end

local function integer(v, minimum)
    v = readable(v)
    if type(v) == "number" and v >= (minimum or 0) and v <= 9007199254740991 and v % 1 == 0 then return v end
end

local function id(v)
    v = integer(v, 1)
    if v and v <= 2147483647 then return v end
end

local function clock()
    return integer(_G.GetServerTime(), 1)
end

local function player()
    if readable(_G.IsLoggedIn()) ~= true then return nil end
    local guid = readable(_G.UnitGUID("player"))
    if type(guid) == "string" and guid ~= "" then return guid end
end

local function plain(value)
    return type(value) == "table" and getmetatable(value) == nil
end

-- A successful login cannot authorize later reads or writes after an
-- installation conflict, an unreadable build or a replaced save.
local function supported()
    return active and ns.Owned() and ns.ClientBuild() == "match"
end

local function mounted()
    return store and store == _G.PolestarCompanionCharDB
        and store.owner == owner and store.version == 2 and ns.Settings.Mounted(store)
        and store.bank == bankRoot and store.turnedIn == handIns and store.completedAt == completions
end

-- A frozen read-only snapshot can still be inspected. Never write through
-- an unexpected metatable or through a replaced nested history table.
local function writable()
    return store and player() == owner and plain(store) and plain(bankRoot) and plain(handIns)
        and (not completions or plain(completions)) and mounted()
end

-- v1 is a migration fixture for a single timestamp shared by the bank.
-- Validate the whole bounded input before changing the SavedVariables root.
local function sampleValid(item, sample, now)
    return id(item) and type(sample) == "table" and getmetatable(sample) == nil and integer(sample.count)
        and integer(sample.at, 1) and sample.at <= now
end

local function mount(guid, now, replacement)
    local root = _G.PolestarCompanionCharDB
    local old = replacement or root
    if old == nil then
        old = { version = 2, owner = guid, bank = {}, turnedIn = {} }
    end
    if not plain(old) then return nil, "unsupported" end
    if old.owner ~= guid then return nil, "owner" end
    if old.version ~= 1 and old.version ~= 2 then return nil, "version" end
    if not plain(old.bank) then return nil, "invalid" end
    local legacy = old.version == 1
    if legacy then
        for field in pairs(old) do
            if field ~= "version" and field ~= "owner" and field ~= "bankAt" and field ~= "bank" then
                return nil, "invalid"
            end
        end
    end
    if not legacy and not plain(old.turnedIn) then return nil, "invalid" end
    if old.completedAt ~= nil and not plain(old.completedAt) then return nil, "invalid" end
    local initialVersion = root and root.version
    local count, migrated = 0, {}
    for item, sample in pairs(old.bank) do
        count = count + 1
        if legacy then sample = { at = old.bankAt, count = sample } end
        if count > LIMIT or not sampleValid(item, sample, now) then return nil, "invalid" end
        if legacy then migrated[item] = sample end
    end
    if legacy then
        old = { version = 2, owner = guid, bank = migrated, turnedIn = {} }
    end
    -- Sample validation and migration can cross client callbacks. Check the
    -- original destination again immediately before installing the result.
    if player() ~= guid or not supported() or guid ~= owner or _G.PolestarCompanionCharDB ~= root
        or (root and (not plain(root) or root.owner ~= guid or root.version ~= initialVersion)) then
        return nil, "unavailable"
    end
    _G.PolestarCompanionCharDB = old
    bankRoot, handIns, completions = old.bank, old.turnedIn, old.completedAt
    bankCount = count
    return old, "ready"
end

local function reset()
    if ns.Alpha then ns.Alpha.Reset() end
    gossipOpen, auctionOpen = false, false
    invite, summon = false, false
    timers, timerCount = {}, 0
    removed, removedCount, uncertainRemovals = {}, 0, false
    session, rejected = {}, nil
    ns.Settings.Load(nil)
    serial = serial + 1
    epoch, changes, keyed = serial, {}, {}
    owner, store, storage, bankCount, bankOpen, savesAt = nil, nil, "unavailable", 0, false, nil
    bankRoot, handIns, completions = nil, nil, nil
end

local function connect()
    if ns.blocked or not active then return nil, "offline" end
    local guid = player()
    if owner and owner ~= guid then reset() end
    if not guid then return nil, "identity" end
    local now = clock()
    if not now then return nil, "time" end
    if not supported() then return nil, "build" end
    if store and not mounted() then return nil, "changed" end
    if not owner then
        owner = guid
        local ok, db, reason = pcall(mount, guid, now)
        if ok then store, storage = db, reason else storage = "invalid" end
        if storage == "invalid" then rejected = _G.PolestarCompanionCharDB end
        ns.Settings.Load(store)
    end
    return now
end

-- Map movement and unrelated events must not discard a visible ledger sweep.
local ledgerChange = 0
local ledgerDomains = { quest = true, identity = true, skills = true, recipes = true, reputation = true, offer = true }
local function invalidate(domain, key)
    if ledgerDomains[domain] then ledgerChange = serial end
    if key then
        local bucket = keyed[domain] or { count = 0 }
        if not bucket[key] then bucket.count = bucket.count + 1 end
        if bucket.count <= LIMIT then
            bucket[key], keyed[domain] = serial, bucket
            return
        end
    end
    -- A malformed ID or too many distinct IDs invalidates the entire domain.
    changes[domain], keyed[domain] = serial, nil
end

local function revision(domain, key)
    local bucket = keyed[domain]
    return (bucket and bucket[key]) or changes[domain] or epoch
end

local signals = {
    PLAYER_REGEN_ENABLED = "condition travel", PLAYER_REGEN_DISABLED = "condition travel",
    AUCTION_HOUSE_SHOW = "auction", AUCTION_HOUSE_CLOSED = "auction",
    COMMODITY_SEARCH_RESULTS_UPDATED = "auction", ITEM_SEARCH_RESULTS_UPDATED = "auction",
    GOSSIP_SHOW = "offer", GOSSIP_CLOSED = "offer", GOSSIP_OPTIONS_REFRESHED = "offer",
    PLAYER_LEVEL_UP = "identity", NEUTRAL_FACTION_SELECT_RESULT = "identity", PLAYER_MONEY = "money",
    QUEST_LOG_UPDATE = "log quest history offer", QUEST_ACCEPTED = "log offer", QUEST_REMOVED = "log",
    QUEST_TURNED_IN = "log history", QUEST_WATCH_UPDATE = "", QUEST_DATA_LOAD_RESULT = "",
    BAG_UPDATE_DELAYED = "bags bank quest", ITEM_LOCK_CHANGED = "bags",
    BANKFRAME_OPENED = "bank", BANKFRAME_CLOSED = "bank", PLAYERBANKSLOTS_CHANGED = "bank",
    BANK_TABS_CHANGED = "bank", SKILL_LINES_CHANGED = "skills recipes",
    LEARNED_SPELL_IN_SKILL_LINE = "skills recipes", NEW_RECIPE_LEARNED = "recipes",
    TRADE_SKILL_SHOW = "recipes", TRADE_SKILL_CLOSE = "recipes",
    TRADE_SKILL_LIST_UPDATE = "recipes", TRADE_SKILL_DATA_SOURCE_CHANGED = "recipes",
    UPDATE_FACTION = "reputation", FACTION_STANDING_CHANGED = "",
    GROUP_ROSTER_UPDATE = "group", GROUP_JOINED = "group condition", GROUP_LEFT = "group",
    PLAYER_DEAD = "condition", PLAYER_ALIVE = "condition", PLAYER_UNGHOST = "condition",
    UNIT_CONNECTION = "condition", PLAYER_PVP_FLAG_CHANGED = "condition",
    PARTY_INVITE_REQUEST = "condition", PARTY_INVITE_CANCEL = "condition",
    CONFIRM_SUMMON = "condition", CANCEL_SUMMON = "condition", CALENDAR_UPDATE_EVENT_LIST = "",
    PLAYER_MAP_CHANGED = "map travel", ZONE_CHANGED = "map travel", ZONE_CHANGED_INDOORS = "map travel",
    ZONE_CHANGED_NEW_AREA = "map travel instance", PLAYER_STARTED_MOVING = "map",
    PLAYER_STOPPED_MOVING = "map", PLAYER_CONTROL_LOST = "travel", PLAYER_CONTROL_GAINED = "travel",
    TAXIMAP_OPENED = "travel", TAXIMAP_CLOSED = "travel", TAXI_NODE_STATUS_CHANGED = "travel", HEARTHSTONE_BOUND = "travel",
    UPDATE_INSTANCE_INFO = "locks", PLAYER_DIFFICULTY_CHANGED = "locks instance", ENCOUNTER_END = "locks",
}
local lifecycle = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true,
    PLAYER_LEAVING_WORLD = true, PLAYER_LOGOUT = true }
local questEvents = { QUEST_ACCEPTED = true, QUEST_REMOVED = true, QUEST_TURNED_IN = true,
    QUEST_WATCH_UPDATE = true, QUEST_DATA_LOAD_RESULT = true }

local function affected(event, apply, arg)
    for domain in signals[event]:gmatch("%S+") do apply(domain) end
    if questEvents[event] then apply("quest", id(arg)) end
    if event == "FACTION_STANDING_CHANGED" then apply("reputation", id(arg)) end
end

local function handle(event, arg)
    if ns.blocked then return end
    if lifecycle[event] then
        if event == "ADDON_LOADED" and not ns.Owned(readable(arg)) then
            active = false
            reset()
            return
        end
        if event == "ADDON_LOADED" and (readable(arg) ~= addon or readable(_G.IsLoggedIn()) ~= true) then return end
        reset()
        active = event ~= "PLAYER_LOGOUT" and event ~= "PLAYER_LEAVING_WORLD"
        if active then
            connect()
            if ns.Controls then ns.Controls.Login() end
        end
        return
    end
    if not active or not signals[event] then return end
    if event == "UNIT_CONNECTION" then
        local unit = readable(arg)
        if type(unit) == "string" and unit ~= "player" then return end
    end
    serial = serial + 1
    affected(event, invalidate, arg)
    if event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_HOUSE_CLOSED" then
        auctionOpen = event == "AUCTION_HOUSE_SHOW"
    elseif event == "GOSSIP_SHOW" or event == "GOSSIP_CLOSED" then
        gossipOpen = event == "GOSSIP_SHOW"
    elseif event == "PARTY_INVITE_REQUEST" or event == "PARTY_INVITE_CANCEL" or event == "GROUP_JOINED" then
        invite = event == "PARTY_INVITE_REQUEST"
    elseif event == "CONFIRM_SUMMON" or event == "CANCEL_SUMMON" then
        summon = event == "CONFIRM_SUMMON"
    elseif event == "QUEST_REMOVED" then
        -- A disappearance is a prompt to reconcile, never proof of failure.
        local q = id(arg)
        if not q or (not removed[q] and removedCount >= LIMIT) then
            uncertainRemovals = true
        elseif not removed[q] then
            removed[q], removedCount = true, removedCount + 1
        end
    elseif event == "QUEST_ACCEPTED" then
        local q = id(arg)
        if removed[q] then removed[q], removedCount = nil, removedCount - 1 end
        if timers[q] then timers[q], timerCount = nil, timerCount - 1 end
    elseif event == "QUEST_TURNED_IN" then
        local q, now = id(arg), connect()
        if removed[q] then removed[q], removedCount = nil, removedCount - 1 end
        if q and now and writable() then handIns[q] = now end
    elseif event == "BANKFRAME_OPENED" then
        bankOpen = connect() ~= nil
    elseif event == "BANKFRAME_CLOSED" then
        bankOpen = false
    elseif event == "UPDATE_INSTANCE_INFO" then
        savesAt = connect()
    elseif event == "PLAYER_DIFFICULTY_CHANGED" or event == "ENCOUNTER_END" then
        savesAt = nil
    end
    if ns.Alpha then ns.Alpha.Event(event, arg) end
    if event == "PLAYER_REGEN_ENABLED" and ns.Controls then ns.Controls.Login() end
end

local function listen()
    local frame = _G.CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, arg)
        if not pcall(handle, event, arg) then reset() end
    end)
    local function register(event)
        local result = frame:RegisterEvent(event)
        return result == true or (result == nil and frame:IsEventRegistered(event) == true)
    end
    local complete = true
    for _, events in ipairs({ lifecycle, signals }) do
        for event in pairs(events) do
            local ok, accepted = pcall(register, event)
            if not ok or not accepted then
                if lifecycle[event] then
                    complete = false
                else
                    affected(event, function(domain) untracked[domain] = true end)
                end
            end
        end
    end
    registrations = complete
end

-- No character state is read until login or a late load.
if not ns.blocked and _G.CreateFrame and _G.IsLoggedIn then pcall(listen) end

local function unknown(reason)
    return { state = "unknown", reason = reason }
end

local function read(kind, key, a, b)
    local spec = readers[kind]
    if not spec then return unknown("field") end
    if spec.key then
        if not id(key) and not (kind == "bag" and integer(key) == 0) then return unknown("id") end
    else
        key = nil
    end
    local now, why = connect()
    if not now then return unknown(why) end
    local rev = revision(spec.domain, key)
    local result = { kind = kind, key = key, revision = rev, session = session, at = now, source = "native",
        scope = "character", storage = storage, events = registrations and not untracked[spec.domain] }
    spec.read(result, key, a, b)
    local persist = store and ((kind == "bank" and result.count and not result.state)
        or ((kind == "flags" or kind == "quest") and result.completed == true))
    if persist then
        if not supported() or not writable() then return unknown("changed") end
    elseif player() ~= owner then return unknown("changed") end
    if result.session ~= session or rev ~= revision(spec.domain, key) then return unknown("changed") end
    -- Persist the bank sample only after the same post-read checks as flags.
    if kind == "bank" and persist then
        if bankRoot[key] or bankCount < LIMIT then
            if not bankRoot[key] then bankCount = bankCount + 1 end
            bankRoot[key] = { at = result.at, count = result.count }
        else
            result.storage = "full"
        end
    end
    -- Only a fresh, successful read may tighten the deadline. Removal is
    -- ambiguous. Only observed acceptance starts a new attempt in this session.
    if kind == "timer" and result.deadline then
        local previous = timers[key]
        if previous then
            if now < previous.at then return unknown("time") end
            result.deadline = math.min(result.deadline, previous.deadline)
        else
            if timerCount >= 64 then return unknown("capacity") end
            timerCount = timerCount + 1
        end
        timers[key] = { at = now, deadline = result.deadline }
    end
    -- Additive v2 history. A positive character flag is evidence at read time,
    -- never a fabricated hand-in event, account flag or current reset window.
    if (kind == "flags" or kind == "quest") and store then
        if result.completed == true then
            if not completions then
                completions = {}
                store.completedAt = completions
            end
            completions[key] = now
        end
        local at = store.completedAt and integer(store.completedAt[key], 1)
        if at and at <= now then
            result.completedAt = at
            if result.state == "unknown" then result.state = "partial" end
        end
    end
    if kind == "flags" or kind == "quest" then
        result.removed = removed[key] or uncertainRemovals
        result.timed = timers[key] ~= nil
    end
    if not result.state then result.state = "known" end
    return result
end

function character.Read(...)
    local ok, result = pcall(read, ...)
    if ok then return result end
    return unknown("unreadable")
end

-- A revision is an invalidation guard, never a promise that a location is stationary.
local function current(result)
    local spec = readers[result.kind]
    if not spec or not result.events or result.session ~= session
        or (result.state ~= "known" and result.state ~= "partial") then return false end
    if result.kind == "timer" then
        local latest = timers[result.key]
        if not latest or latest.deadline ~= result.deadline then return false end
    end
    local now = connect()
    return now and result.session == session and now >= result.at and now - result.at <= (spec.ttl or 30)
        and revision(spec.domain, result.key) == result.revision
end

function character.Current(result)
    local ok, valid = pcall(current, result)
    return ok and valid == true
end

-- Cross-domain guard for a short observation batch. Resets and every
-- observed event advance serial, without exposing the character owner.
function character.Stamp()
    local ok, now = pcall(connect)
    if ok and now and registrations then return serial, now end
end

-- An opaque session reference invalidated on owner drift or lifecycle reset.
function character.Session()
    if character.Stamp() and storage == "ready" and writable() then return session end
end

-- Diagnostic reads never connect, mount or retrieve character fields.
function character.Status()
    local events = not registrations and "unavailable" or next(untracked) and "partial" or "ready"
    return storage or "unavailable", events
end

function character.InvalidateReviews()
    if ns.Alpha then ns.Alpha.Suspend("settings") end
    serial = serial + 1
    ledgerChange = serial
    ns.Scheduler.Invalidate("settings")
end

-- Only a player request can replace an invalid, recognized, same-owner root.
-- Preserve history maps intact. Individual timestamps are validated on read.
function character.Repair()
    if not rejected or rejected ~= _G.PolestarCompanionCharDB then return false end
    local serialBefore, now = character.Stamp()
    if not serialBefore or storage ~= "invalid" or store or ns.ClientBuild() ~= "match"
        or readable(_G.UnitAffectingCombat("player")) ~= false then return false end
    local old = _G.PolestarCompanionCharDB
    if old ~= rejected or type(old) ~= "table" or getmetatable(old) ~= nil or old.owner ~= owner
        or (old.version ~= 1 and old.version ~= 2) then return false end
    local legacy = old.version == 1
    for field in next, old do
        if field ~= "owner" and field ~= "version" and field ~= "bank" then
            if legacy then
                if field ~= "bankAt" then return false end
            elseif field ~= "turnedIn" and field ~= "completedAt" and field ~= "settings" then return false end
        end
    end
    local copy = { owner = owner, version = 2, bank = {}, turnedIn = {} }
    for _, key in ipairs({ "turnedIn", "completedAt", "settings" }) do
        if type(old[key]) == "table" then
            if getmetatable(old[key]) ~= nil then return false end
            copy[key] = old[key]
        end
    end
    if type(copy.settings) == "table" and copy.settings.version ~= nil and copy.settings.version ~= 1 then
        return false
    end
    if type(old.bank) == "table" then
        local n = 0
        for item, value in next, old.bank do
            n = n + 1
            if n > LIMIT then return false end
            local sample = legacy and { at = old.bankAt, count = value } or value
            if sampleValid(item, sample, now) then copy.bank[item] = { at = sample.at, count = sample.count } end
        end
    end
    if player() ~= owner or serial ~= serialBefore or _G.PolestarCompanionCharDB ~= old
        or not plain(old) or old.owner ~= owner or old.version ~= (legacy and 1 or 2) then return false end
    store, storage = mount(owner, now, copy)
    if not store then return false end
    rejected = nil
    ns.Settings.Load(store)
    character.InvalidateReviews()
    return true
end

-- Replace only the preference section. Settings changes invalidate the
-- active snapshot, checked action, pending work and older route decisions.
function character.SaveSettings(value, expectedSettingsRevision)
    if not character.Stamp() or not writable()
        or (expectedSettingsRevision and expectedSettingsRevision ~= ns.Settings.Revision())
        or not ns.Settings.Replace(store, value) then return false end
    character.InvalidateReviews()
    return true
end

function character.LedgerStamp()
    if character.Stamp() then return math.max(epoch, ledgerChange) end
end

-- Only the generation of an open, tracked auction window. Never start a
-- query or read a listing here. A changed result invalidates prior quotes.
function character.AuctionStamp()
    if auctionOpen and registrations and not untracked.auction then return revision("auction") end
end

local function bank(result, item, count)
    if count ~= nil then
        result.count = count
        return
    end
    local sample = store and store.bank[item]
    if sample and sample.at <= result.at then
        result.state, result.source, result.count, result.at = "stale", "snapshot", sample.count, sample.at
    else
        result.state = "unknown"
    end
end

-- Private installation surface, consumed once by Observations.lua.
ns.CharacterInputs = {
    readable = readable, integer = integer, id = id, bank = bank,
    bankOpen = function() return bankOpen end,
    gossipOpen = function() return gossipOpen end,
    pending = function() return invite, summon end,
    savesAt = function() return savesAt end,
    handIn = function(q, now)
        local at = store and integer(store.turnedIn[q], 1)
        if at and at <= now then return at end
    end,
    register = function(kind, domain, key, fn, ttl)
        readers[kind] = { domain = domain, key = key, read = fn, ttl = ttl }
    end,
}

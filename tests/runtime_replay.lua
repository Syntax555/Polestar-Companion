-- Run only through verify_runtime.py with verified files. No I/O inside host or addon chunks.
-- The alpha client fixture takes the addon path first and the pack root last.
local folder, toc = (arg[3] == "alpha" and arg[4] or arg[1]) .. "/", arg[2]
local pack, name = "Polestar_QuestDB", "PolestarCompanion"
local function memory()
    collectgarbage("collect")
    collectgarbage("collect")
    return collectgarbage("count")
end

local function bench(label, count, fn)
    local times = {}
    memory()
    for trial = 1, 5 do
        local start = os.clock()
        for i = 1, count do fn(i) end
        times[trial] = (os.clock() - start) * 1000000 / count
    end
    table.sort(times)
    print(("%-24s %8.3f us/op median (%d x 5)"):format(label, times[3], count))
end

local function noop() end
local function hostReplay()
    local loaded, loading, enabled, combat, lite = false, false, false, false, false
    local loads, fired, files, store = 0, 0, 0, nil
    local host = {
        API = { version = 1 }, version = "0.5.1", L = {}, LoadNoted = pcall,
        Get = function(key) return enabled and (key == "qol.questDB" or key == "qol.questTooltips") end,
        LiteMode = function() return lite end,
        Compat = { Readable = function(v) return v end },
        On = noop, OnLogin = noop, RegisterDefaults = noop, RegisterEvent = noop, RegisterCommand = noop,
        Debug = noop, Fire = function(event) assert(event == "QUESTDB_LOADED") fired = fired + 1 end,
    }
    local env = {
        Polestar = host, assert = assert, error = error, pcall = pcall, pairs = pairs, ipairs = ipairs,
        type = type, tonumber = tonumber, tostring = tostring, unpack = unpack, table = table,
        next = next, string = string, math = math, rawget = rawget, setmetatable = setmetatable, getmetatable = getmetatable,
        InCombatLockdown = function() return combat end, SlashCmdList = {}, print = noop,
        C_AddOns = dofile("tests/fixtures/loader.lua")({
            IsAddOnLoaded = function(k) assert(k == pack) return loading or loaded, loaded end,
            GetAddOnMetadata = function(k, key) assert(k == pack and key == "Version") return "0.5.1" end,
        }),
    }
    env._G = env
    local function run(file, addon, ns)
        setfenv(assert(loadfile(folder .. file)), env)(addon, ns)
    end
    run("Polestar/Core/LuaChunks.lua", "Polestar", host)
    run("Polestar/Core/Data.lua", "Polestar", host)
    -- Observe the real weak cache without modifying Get, Raw or decode.
    local new = host.LuaChunks.New
    host.LuaChunks.New = function() store = new() return store end
    run("Polestar/Quests/QuestDB.lua", "Polestar", host)
    host.LuaChunks.New = new
    local q, ns = host.QuestDB, {}
    local base = memory()
    for file in io.lines(folder .. name .. "/" .. toc) do
        if file:match("%.lua$") then run(name .. "/" .. file, name, ns) end
    end
    local idle = memory()
    local access = ns.QuestData
    assert(not q.IsLoaded() and next(store.cache) == nil and loads == 0)
    env.C_AddOns.LoadAddOn = function(k)
        assert(k == pack and not loaded and not combat)
        loads, loading = loads + 1, true
        for file in io.lines(folder .. pack .. "/" .. pack .. ".toc") do
            if file:match("%.lua$") then
                run(pack .. "/" .. file, pack, {})
                files = files + 1
                assert(q.IsLoaded() and access.Status() == "loading")
                local row, state = access.Lookup(555)
                assert(not row and state == "loading" and next(store.cache) == nil)
            end
        end
        loaded, loading = true, false
        return true
    end
    assert(access.Status() == "unloaded")
    local absent, status = access.Lookup(555)
    assert(absent == nil and status == "unloaded" and loads == 0)
    local ok, reason = q.Load()
    assert(not ok and reason == "off")
    enabled, combat = true, true
    ok, reason = q.Load()
    assert(not ok and reason == "combat" and loads == 0)
    combat = false
    local before, start = memory(), os.clock()
    assert(q.Load())
    local elapsed = (os.clock() - start) * 1000
    local after = memory()
    assert(access.Status() == "ready" and loads == 1 and fired == 1 and files == 5)
    assert(q.Load() and next(store.cache) == nil)
    -- Exercise the real pinned PlayerContext through the companion adapter.
    for _, entry in ipairs({
        { "Alliance", "Human", 1 }, { "Alliance", "Dwarf", 4 }, { "Alliance", "NightElf", 8 },
        { "Alliance", "Gnome", 64 }, { "Alliance", "Skyborne", 2 ^ 32 }, { "Horde", "Orc", 2 },
        { "Horde", "Scourge", 16 }, { "Horde", "Tauren", 32 }, { "Horde", "Troll", 128 },
        { "Horde", "Skyborne", 2 ^ 33 }, { nil, "Skyborne" }, { "Horde", "Unknown" },
    }) do
        local class, race = access.Bits({ faction = entry[1], raceToken = entry[2], classToken = "WARRIOR" })
        assert(class == 1 and race == entry[3])
    end
    enabled = false
    assert(access.Status() == "disabled")
    enabled = true
    lite = true
    assert(access.Status() == "disabled")
    lite = false
    print(toc)
    print(("idle companion %.2f KiB, loaded pack %.2f KiB, load %.3f ms"):format(
        idle - base, after - before, elapsed))
    do
        start = os.clock()
        local first = assert(access.Lookup(555))
        local cold = (os.clock() - start) * 1000000
        assert(first.closedBy[1] == 7321 and store.cache.quests[555])
        assert(getmetatable(store.cache.quests).__mode == "v")
        memory()
        assert(store.cache.quests[555] == nil and first.closedBy[1] == 7321)
        print(("first guarded read %.3f us, released weak record after GC"):format(cold))
    end

    local ids = {}
    for line in io.lines(folder .. "quests.tsv") do
        local id, expected = line:match("^(%d+)\t(.*)$")
        id = tonumber(id)
        ids[#ids + 1] = id
        local r, why = access.Lookup(id)
        assert(why == "ok" and r.id == id, tostring(id) .. "/" .. why)
        assert(table.concat({ table.concat(r.any, ","), table.concat(r.all, ","),
                              table.concat(r.closedBy, ","), table.concat(r.doneBy, ",") }, "\t") == expected, id)
    end
    local missing = 0
    for line in io.lines(folder .. "missing.txt") do
        local row, state = access.Lookup(tonumber(line))
        assert(row == nil and state == "unresolved")
        missing = missing + 1
    end
    assert(#ids == 6197 and missing == 396)
    for k in pairs(store.cache) do assert(k == "quests") end
    print(("PASS %d records, four dependency fields, %d unresolved, one host load, no eager decodes"):format(#ids, missing))
    local function ledger()
        env.GetLocale = function() return "enUS" end
        host.OnInit, host.Compat.GetQuestTitle = noop, noop
        for _, namePart in ipairs({ "Polestar/Core/Names", "Polestar/Lookup/Codex", "Polestar_Codex/Meta",
                                     "Polestar_Codex/Quests1", "Polestar_Codex/Quests2" }) do
            run(namePart .. ".lua", "Polestar", host)
        end
        if arg[3] == "world" then return dofile("tools/world.lua")(ns, folder, q, toc:find("Camelot")) end
        if arg[3] == "alpha" then return dofile("tests/alpha_packs.lua")(ns, folder, toc, env) end
        if arg[3] == "performance" then
            local function emit(metric, value) print("PC33", metric, ("%.6f"):format(value)) end
            emit("idleKiB", idle - base)
            dofile("tests/scheduler_bench.lua")(ns, env, ids, emit)
            dofile("tests/dashboard_replay.lua")(ns, env, folder, emit)
            dofile("tests/future_replay.lua")(ns, env, folder, run, emit)
            dofile("tests/performance_replay.lua")(ns, folder, emit)
            memory()
            assert(loads == 1 and not next(store.cache.quests), "unexpected load or retained weak records")
            return
        end
        dofile("tests/ledger_replay.lua")(ns, folder)
        dofile("tests/dashboard_replay.lua")(ns, env, folder)
        assert(loads == 1 and fired == 1)
        dofile("tests/future_replay.lua")(ns, env, folder, run)
        local lines = {}
        env.print = function(line) lines[#lines + 1] = line end
        local command = env.SlashCmdList.POLESTARCOMPANIONDIAG
        command("")
        local report = table.concat(lines, "\n")
        assert(report:find("QuestDB=ready Codex=ready", 1, true), report)
        assert(report:find("catalog=yes itemIndex=yes tips=yes sources=yes", 1, true))
        assert(report:match("dashboard slices=[1-9]") and report:match("materials slices=[1-9]"))
        command("disable")
        assert(access.Status() == "disabled" and ns.CodexStatus() == "disabled")
        command("enable")
        assert(access.Status() == "ready" and ns.CodexStatus() == "ready" and loads == 1)
        print("PASS diagnostics with loaded release, both UI counters and session reader isolation")
    end
    if arg[3] or toc:find("Camelot") then return ledger() end

    local hold = q.QuestRecord(555)
    bench("host record hot", 30000, function() assert(q.QuestRecord(555) == hold) end)
    bench("host GetQuest hot", 30000, function() assert(q.GetQuest(555).id == 555) end)
    bench("guarded hot", 30000, function() assert(access.Lookup(555).id == 555) end)
    bench("guarded miss", 10000, function() assert(not access.Lookup(2955)) end)
    bench("guarded sweep", #ids, function(i) assert(access.Lookup(ids[i])) end)
    dofile("tests/scheduler_bench.lua")(ns, env, ids)
    ids, hold = nil, nil
    local retained = memory() - after
    assert(next(store.cache.quests) == nil)
    print(("after sweeps %.2f KiB over loaded pack, no decoded records retained"):format(retained))
    assert(loads == 1 and fired == 1)
    local prev = memory()
    start = os.clock()
    assert(q.ClosedBy(287))
    local closed = (os.clock() - start) * 1000
    local mid = memory()
    start = os.clock()
    assert(q.FollowUps(155))
    local follow = (os.clock() - start) * 1000
    print(("host first ClosedBy %.3f ms / %.2f KiB, subsequent first FollowUps %.3f ms / %.2f KiB"):format(
        closed, mid - prev, follow, memory() - mid))
    ledger()
end

local function compare()
    local new = dofile("tools/Reverse.lua")
    local keys, expected = {}, {}
    for line in io.lines(folder .. "expected.tsv") do
        local id, other, tag = line:match("^(%d+)\t(%d+)\t(%d+)$")
        id = tonumber(id)
        if not expected[id] then
            keys[#keys + 1] = id
            expected[id] = {}
        end
        table.insert(expected[id], other .. "/" .. tag)
    end
    assert(#keys == 57 and expected[2955][1] == "4604/1")
    local function layout(packed, slots)
        local before = memory()
        local data
        if packed then
            local file = assert(io.open(folder .. "Reverse.bin", "rb"))
            data = file:read("*a")
            file:close()
        else
            data = setfenv(assert(loadfile(folder .. "Reverse.lua")), {})()
        end
        local query = new(data, slots)
        for _, id in ipairs(keys) do
            local found = {}
            local n = query(id, function(other, tag) found[#found + 1] = other .. "/" .. tag end)
            assert(n == #expected[id] and table.concat(found, ",") == table.concat(expected[id], ","))
        end
        assert(query(555, noop) == 0)
        local label = (packed and "compact" or "numeric") .. "/" .. slots
        print(("%s retained %.2f KiB"):format(label, memory() - before))
        bench(label .. " hot", 30000, function() assert(query(2955, noop) == 1) end)
        bench(label .. " rotating", 30000, function(i) assert(query(keys[(i-1) % #keys+1], noop) > 0) end)
    end
    for _, packed in ipairs({ false, true }) do
        for _, slots in ipairs({ 0, 8 }) do layout(packed, slots) end
    end
    print("PASS 78 missing edges, 57 keys, four layouts and unresolved reference")
end

hostReplay()
if not arg[3] and not toc:find("Camelot") then compare() end

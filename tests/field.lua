-- Read-only preflight with the actual reduced archive, no real player or save.
local name, root = "PolestarCompanion", arg[1] .. "/"
local preview = arg[2] == "preview"
local profile = preview and arg[3] == "profile"
local function cpu() return os.clock() * 1000 end
local function exercise(suffix, variant, damaged)
    local f, ns, seen = { build = "71619" }, {}, {}
    local function forbidden()
        f.unsafe = true
        error("private-player")
    end
    local function loaded() f.queries = (f.queries or 0) + 1 return false end
    local host = { version = "0.5.1", API = { version = 1, ReplaceSteps = forbidden },
        Nav = { API = { version = 1, Estimate = forbidden, Navigate = forbidden } },
        Engine = { SetGuide = forbidden }, Lookup = { RegisterPlanner = forbidden, BuildGuide = forbidden },
        RegisterGuide = forbidden, On = forbidden, Off = forbidden,
        QuestDB = { ADDON = "Polestar_QuestDB", IsLoaded = loaded, IsEnabled = loaded, QuestRecord = forbidden },
        Codex = { IsLoaded = loaded, Meta = forbidden, Quest = forbidden } }
    local env = { assert = assert, error = error, ipairs = ipairs, pairs = pairs, pcall = pcall, next = next,
        math = math, type = type, select = select, table = table, tonumber = tonumber,
        GetLocale = function() return f.locale or "enUS" end,
        GetBuildInfo = function() return "1.60.1", f.build, nil, 16001 end,
        issecretvalue = function(v) return v == "secret" end,
        C_AddOns = dofile("tests/fixtures/loader.lua")({ IsAddOnLoaded = function() return false, false end }),
        UnitGUID = forbidden, GetServerTime = forbidden, UnitAffectingCombat = forbidden, Polestar = host, SlashCmdList = {},
        print = function(line) seen[#seen + 1] = line end }
    env._G = env
    local start = profile and cpu()
    for line in io.lines(root .. name .. suffix .. ".toc") do
        assert(not line:find("SavedVariables"))
        if line:match("%.lua$") and not (damaged and line:match("^Field_")) then
            setfenv(assert(loadfile(root .. line)), env)(name, ns)
        end
    end
    local elapsed = profile and (cpu() - start)
    if damaged then
        assert(ns.blocked and not f.unsafe and not next(env.SlashCmdList))
        -- A late marker must not reopen an installation after an incomplete load.
        setfenv(assert(loadfile(root .. "Field_" .. variant .. ".lua")), env)(name, ns)
        assert(ns.blocked and not ns.Owned() and not next(env.SlashCmdList))
        return
    end
    assert(ns.FieldReadOnly == variant and not ns.Character and not ns.Guide and not ns.Alpha)
    local cmd = assert(env.SlashCmdList.POLESTARCOMPANIONDIAG)
    assert(env.SLASH_POLESTARCOMPANIONDIAG1 == "/pcdiag")
    for key in pairs(env.SlashCmdList) do assert(key == "POLESTARCOMPANIONDIAG") end
    local function report(arg, expected)
        seen = {}
        cmd(arg)
        local text = table.concat(seen, "\n")
        assert(text:find(expected, 1, true), text)
        assert(not text:find("private") and not f.unsafe and not env.PolestarCompanionCharDB)
        return text
    end
    local marker = preview and "0.22.0-preview.1  report=1  phase=37C" or "0.22.0-dev  report=1  phase=37B"
    if profile then
        local first = cpu()
        cmd("")
        local mismatch = cpu() - first
        assert(table.concat(seen, "\n"):find("QuestDB=skipped Codex=skipped", 1, true))
        f.build, seen = "70790", {}
        first = cpu()
        cmd("")
        local matching = cpu() - first
        local text = table.concat(seen, "\n")
        assert(text:find(marker, 1, true) and text:find("QuestDB=unloaded Codex=unloaded", 1, true))
        assert(not f.unsafe and not env.PolestarCompanionCharDB)
        print(variant, ("%.6f"):format(elapsed), ("%.6f"):format(mismatch), ("%.6f"):format(matching))
        return
    end
    local current = report("", marker)
    for _, text in ipairs({ "alpha=blocked field=yes variant=" .. variant, "client=different build=71619",
        "QuestDB=skipped Codex=skipped", "storage=omitted scheduler=omitted" }) do
        assert(current:find(text, 1, true), text)
    end
    report("export", "client=different build=71619")
    f.build = "secret"
    report("export", "client=unknown build=?")
    assert(not f.queries)
    f.build = "70790"
    report("", "QuestDB=unloaded Codex=unloaded")
    assert(f.queries == 1)
    host.QuestDB.FollowUpsReady = forbidden
    report("", "QuestDB=incompatible")
    env.Polestar = nil
    report("", "QuestDB=missing Codex=missing")
    for _, command in ipairs({ "repair", "enable", "disable" }) do report(command, "Read-only") end
    f.locale = "deDE"
    report("", "Spieltest gesperrt")
    env.C_AddOns.DoesAddOnExist = function() return true end
    cmd("")
    assert(ns.blocked and not f.unsafe and not env.PolestarCompanionCharDB)
end
if profile then
    print("variant", "load", "mismatch", "matchUnloaded")
    for _ = 1, 100 do
        exercise("", "standard")
        exercise("_Camelot", "Camelot")
    end
    return
end
exercise("", "standard")
exercise("_Camelot", "Camelot")
if preview then
    exercise("", "standard", true)
    exercise("_Camelot", "Camelot", true)
end
print("PASS: both diagnostic manifests, 71619, restricted tuple, loader and host drift, no character or guide calls")

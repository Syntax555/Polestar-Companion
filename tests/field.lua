-- Read-only preflight with the actual reduced archive, no real player or save.
local name, root = "PolestarCompanion", arg[1] .. "/"
local function exercise(suffix, variant)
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
    for line in io.lines(root .. name .. suffix .. ".toc") do
        assert(not line:find("SavedVariables"))
        if line:match("%.lua$") then setfenv(assert(loadfile(root .. line)), env)(name, ns) end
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
    local current = report("", "phase=37B")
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
exercise("", "standard")
exercise("_Camelot", "Camelot")
print("PASS: both diagnostic manifests, 71619, restricted tuple, loader and host drift, no character or guide calls")

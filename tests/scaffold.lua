-- Load each actual packaged manifest under Lua 5.1 with only the allowed client surface.
local name = "PolestarCompanion"
local folder = (arg[1] or ("addon/" .. name)) .. "/"
local makeHost = dofile("tests/fixtures/host.lua")

local function exercise(suffix)
    local printed, reads = {}, 0
    local function client()
        reads = reads + 1
        return "1.60.1", "70790", nil, 16001
    end
    local env = {
        type = type, pcall = pcall, SlashCmdList = {}, C_AddOns = dofile("tests/fixtures/loader.lua")(),
        GetLocale = function() return "enUS" end, GetBuildInfo = client,
        print = function(line) printed[#printed + 1] = line end,
    }
    env._G = env
    local ns = {}
    for file in io.lines(folder .. name .. suffix .. ".toc") do
        if file:match("%.lua$") then
            local chunk = assert(loadfile(folder .. file))
            setfenv(chunk, env)
            chunk(name, ns)
        end
    end
    assert(#printed == 0 and reads == 0)
    assert(env.SLASH_POLESTARCOMPANION1 == "/pcstatus")
    local command = assert(env.SlashCmdList.POLESTARCOMPANION)
    local function line()
        local before = #printed
        command("")
        assert(#printed == before + 1)
        return printed[#printed]
    end
    local initial = line()
    assert(initial:find("matches build 70790") and initial:find("Guide API unavailable"))
    assert(initial:find("Quest coverage unknown") and reads == 1)
    local host, calls = makeHost()
    env.Polestar = host
    local full = ns.Inspect()
    assert(full.guides == "present" and full.estimates == "present" and full.client == "match")
    assert(line():find("Guide API v1 detected"))
    env.GetLocale = function() return "deDE" end
    local german = line()
    assert(german:find("v1 erkannt") and german:find("Questabdeckung unbekannt"))
    host.API.version = 2
    assert(ns.Inspect().guides == "unsupported" and ns.Inspect().estimates == "present")
    assert(line():find("nicht unterstützt"))
    host.API.version = 1
    host.Lookup.RegisterPlanner = false
    host.Nav.API.version = 0
    assert(ns.Inspect().guides == "incomplete" and ns.Inspect().estimates == "unsupported")
    host.Nav.API = { version = 1 }
    assert(ns.Inspect().estimates == "incomplete")
    host.API = { version = "1" }
    host.Nav = nil
    assert(ns.Inspect().guides == "unknown" and ns.Inspect().estimates == "missing")
    assert(full.guides == "present" and full.estimates == "present")
    env.GetBuildInfo = function() return "1.60.1", "70791", nil, 16001 end
    assert(ns.Inspect().client == "different")
    env.GetBuildInfo = function() return "1.60.1", "70790", nil, 16000 end
    assert(ns.Inspect().client == "different")
    env.GetBuildInfo = function() return "", "70790", nil, 16001 end
    assert(ns.Inspect().client == "unknown")
    env.GetBuildInfo = client
    env.issecretvalue = function(value) return value == "70790" end
    assert(ns.Inspect().client == "unknown")
    env.issecretvalue = nil
    env.GetBuildInfo = function() error("private data") end
    env.GetLocale = nil
    env.Polestar = setmetatable({ Nav = { API = { version = 1, Estimate = host.RegisterGuide } } },
        { __index = function() error("private data") end })
    local restricted = line()
    assert(restricted:find("Client unknown") and restricted:find("Guide API unknown"))
    assert(restricted:find("Travel estimates v1 detected") and not restricted:find("private data"))
    env.Polestar, env.GetBuildInfo = nil, nil
    assert(ns.Inspect().client == "unknown")
    env.GetBuildInfo = function() return "", "70790", nil, 16001 end
    assert(ns.Inspect().client == "unknown")
    env.GetBuildInfo = client
    env.GetLocale = function() return "frFR" end
    assert(line() == initial and calls() == 0)
end

exercise("")
exercise("_Camelot")
print("PASS: both TOCs, isolated API checks, restricted reads, locale fallback and no host calls (mock)")

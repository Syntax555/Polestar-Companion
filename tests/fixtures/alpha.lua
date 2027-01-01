-- Isolated certification, pack and quote doubles. No host or client writes.
-- The compact gates and kill targets are checked by verify_alpha.py.
return function(ns, env)
    local d = { ids = { 7, 183, 2955 }, revision = 1, host = env.Polestar,
        reader = true, codex = true, access = true, lossClear = true, cost = 12 }
    local objectives = {
        [7] = { type = "kill", id = 6, count = 10 },
        [183] = { type = "kill", id = 708, count = 12 },
    }
    function ns.AlphaProfile()
        if not d.pending then return d end
    end
    function d.Current() return not d.replaced and d.host == env.Polestar end
    function d.Certified(id) return objectives[id] ~= nil end
    function d.Quote(id, kind, map, x, y)
        if d.fail then error("unavailable price") end
        if d.during then d.during() end
        local serial, at = ns.Character.Stamp()
        assert(objectives[id] and (kind == "accept" or kind == "kill" or kind == "turnIn"))
        assert(map == (id == 7 and 1429 or 1426) and x >= 0 and y >= 0)
        return { serial = serial, at = at, quest = id, kind = kind, zone = map, area = id == 7 and 9 or 132,
            current = true, access = d.access, lossClear = d.lossClear, safe = true, ordinary = true,
            cost = { travel = d.cost, combat = 0, group = 0, revisit = 0, waiting = 0 },
            copper = 0, slots = 0, logComparable = true, source = "simulation" }
    end
    local source = {}
    function source.Quest(id)
        if objectives[id] then return { id = id, objectives = { objectives[id] } } end
    end
    function ns.CodexSource() if d.codex then return source end end
    function ns.CodexStatus() return d.codex and "ready" or "missing" end
    function ns.QuestData.Status() return d.reader and "ready" or "incompatible" end
    function ns.QuestData.Bits() return 1, 1 end
    local function gates(q)
        if objectives[q] then
            return { id = q, side = "A", minLevel = 1, races = 4294967373,
                zone = q == 7 and 1429 or 1426, any = q == 7 and { 783 } or {}, all = {}, closedBy = {} }
        end
    end
    function ns.CodexGates(q) if d.codex then return gates(q) end end
    function ns.QuestData.Lookup(q)
        if not d.reader then return nil, "incompatible" end
        local r = gates(q)
        if not r then return nil, "unresolved" end
        r.timeLimit, r.doneBy, r.starterItems = 0, {}, {}
        return r, "ok"
    end
    return d
end

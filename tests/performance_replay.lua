-- Caller-owned whole-world planner stress. Read rules through the real
-- release readers, without precomputing a second catalog or dropping unknowns.
return function(ns, folder, emit)
    local ids, missing = {}, {}
    for line in io.lines(folder .. "ledger.tsv") do
        local id, known = line:match("^(%d+)%s+(%d)")
        ids[#ids + 1] = assert(tonumber(id))
        if known == "0" then missing[tonumber(id)] = true end
    end
    assert(#ids == 6593)
    local function memory()
        collectgarbage("collect")
        collectgarbage("collect")
        return collectgarbage("count")
    end
    local function observe(kind)
        if kind == "identity" then return { level = 16, classBit = 1024, raceBit = 32, side = "H" } end
        if kind == "flags" then return { active = false, completed = false } end
    end
    local function sweep(plan)
        local unknown, before = 0, os.clock()
        for _, id in ipairs(ids) do
            local row = assert(plan:Refresh(id))
            if missing[id] then
                assert(row.current == "unknown" and row.reason == "unresolved")
                unknown = unknown + 1
            end
        end
        emit("rebuild", (os.clock() - before) * 1000)
        local report = assert(plan:Review())
        assert(unknown == 396 and report.total == 6593 and report.held == 6593 and not report.selected)
        for _, id in ipairs(ids) do assert(plan:Explain(id).quest == id) end
    end
    local base = memory()
    do
        local plan = assert(ns.Planner.New(#ids, ns.Ledger.Rules, observe))
        sweep(plan)
        local retained = memory()
        emit("plannerKiB", retained - base)
        sweep(plan)
        emit("growthKiB", math.max(0, memory() - retained))
    end
    emit("residualKiB", math.max(0, memory() - base))
    dofile("tests/planner_stress.lua")(ns, ids, emit)
end

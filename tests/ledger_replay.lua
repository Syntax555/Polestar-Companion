-- Both real 0.5.1 readers, a digest-checked inventory and simulated character.
return function(ns, folder)
    local ledger, rules, ids = ns.Ledger, {}, {}
    local class, race = ns.QuestData.Bits({ classToken = "DRUID", raceToken = "Tauren", faction = "Horde" })
    assert(class == 1024 and race == 32)
    local _, high = ns.QuestData.Bits({ raceToken = "Skyborne", faction = "Horde" })
    assert(high == 2 ^ 33)
    local function rule(q) return rules[q] end
    local level, rank, done = 16, 50, {}
    local function observe(kind, key)
        if kind == "identity" then return { level = level, classBit = 1024, raceBit = 32, side = "H" } end
        if kind == "flags" then return { active = false, completed = done[key] == true } end
        if kind == "skill" and key == 185 then return { rank = rank } end
    end
    local book, expectedZones = ledger.New(rule, observe), {}
    local missing, disputed, repeated = 0, 0, 0
    local timed, starters, exclusive = 0, 0, 0
    local function check(q, present, zone, conflict, repeatable, skill, threshold, holiday, faction, limit, only, n, ...)
        local r = ledger.Rules(q)
        local data, why = ns.QuestData.Lookup(q, true)
        if present == 1 then
            assert(data and data.timeLimit == limit and data.itemOnly == (only == 1), "timer or item gate " .. q)
            assert(#data.starterItems == n and table.concat(data.starterItems, ",") == table.concat({ ... }, ","), "starters " .. q)
            if limit > 0 then timed = timed + 1 end
            if n > 0 then starters = starters + 1 end
            exclusive = exclusive + only
            assert(r and r.all and r.any and r.doneBy and r.exclSpells, "reader failure " .. q)
            assert((r.skill or 0) == skill and (r.skillRank or 0) == threshold, "skill " .. q)
            assert((r.holiday or 0) == holiday and (r.rep and r.rep.faction or 0) == faction, "gate " .. q)
            assert((r.disputed and 1 or 0) == conflict and (r.repeatable and 1 or 0) == repeatable, "conflict " .. q)
            disputed, repeated = disputed + conflict, repeated + repeatable
        else
            assert(not data and why == "unresolved", "invented timer " .. q)
            assert(not r, "unexpected record " .. q)
            missing = missing + 1
        end
        rules[q], ids[#ids + 1] = r, q
        expectedZones[zone] = (expectedZones[zone] or 0) + 1
        local row = book:Refresh(q)
        assert(row.id == q and row.zone == zone and row.current and row.lifetime and row.reason and row.lifetimeReason, q)
        assert(not row.canAccept and row.current ~= "missed" and row.current ~= "disabled")
        if not r then assert(row.reason == "unresolved" and row.current == "unknown") end
    end
    for line in io.lines(folder .. "ledger.tsv") do
        local values = {}
        for value in line:gmatch("%d+") do values[#values + 1] = tonumber(value) end
        assert(#values == 12 + values[12])
        check(unpack(values))
    end
    local totals = book.totals
    assert(timed == 35 and starters == 486 and exclusive == 410)
    print(("PASS: %d timers, %d quests with item starters, %d item-only starts"):format(timed, starters, exclusive))
    assert(#ids == 6593 and totals.total == #ids and missing == 396 and repeated == 906)
    assert(totals.credited == 0 and totals.goals == 0 and totals.earned == 0)
    local zones, count = 0, 0
    for zone, t in pairs(book.zones) do
        assert(t.total == expectedZones[zone])
        zones, count = zones + 1, count + t.total
    end
    assert(count == #ids and zones == 65 and book.zones[0].total == 565)
    assert(book.rows[555].choice == 7321 and not book.rows[282].choice and rules[282].closedBy[1] == 287)
    assert(book.rows[27].zone == 1412 and book.rows[28].zone == 1450)
    assert(book.rows[17].zone == 1418 and rules[17].zone == 1432)
    -- Real rules have no full live evidence. The index must retain even
    -- unplaced and unresolved rows without producing a recommendation.
    local global = assert(ns.Planner.New(#ids, rule, observe))
    for _, q in ipairs(ids) do assert(global:Refresh(q)) end
    local report = assert(global:Review())
    assert(report.state == "held" and report.total == #ids and report.available == 0)
    for _, q in ipairs(ids) do assert(global:Explain(q).current == book.rows[q].current) end
    dofile("tests/planner_stress.lua")(ns, ids)
    local function compare()
        local rebuilt = ledger.New(rule, observe)
        for _, q in ipairs(ids) do
            local r, b = book.rows[q], rebuilt:Refresh(q)
            for _, field in ipairs({ "id", "zone", "current", "lifetime", "reason", "lifetimeReason", "choice",
                                     "bucket", "canAccept", "repeatable", "ever" }) do assert(r[field] == b[field], field .. q) end
            assert(table.concat(r.reasons, ",") == table.concat(b.reasons, ","), q)
        end
        local function same(t, other)
            assert(t.total == other.total and t.credited == other.credited and t.earned == other.earned and t.goals == other.goals)
            for _, field in ipairs({ "states", "buckets" }) do
                for key, n in pairs(t[field]) do assert(n == (other[field][key] or 0)) end
                for key, n in pairs(other[field]) do assert(n == (t[field][key] or 0)) end
            end
        end
        same(book.totals, rebuilt.totals)
        for zone, t in pairs(book.zones) do same(t, rebuilt.zones[zone]) end
    end
    local function update(kind, key)
        local affected = book:Affected(kind, key)
        for _, q in ipairs(affected) do book:Refresh(q) end
        compare()
        return #affected
    end
    done[27] = true
    local quests = update("flags", 27)
    assert(quests == 2 and totals.credited == 1)
    done[90] = true
    update("flags", 90)
    rank = 0
    local skills = update("skill", 185)
    assert(skills == 13 and totals.credited == 2 and book.rows[90].lifetime == "completed")
    print(("PASS: %d ledger IDs, %d unresolved, %d disputed, %d repeat flags, %d zone buckets, " ..
           "quest delta %d, skill delta %d, three full comparisons"):format(count, missing, disputed, repeated, zones, quests, skills))
end

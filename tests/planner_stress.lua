-- Only the ID set comes from the pinned ledger. Synthetic geography,
-- independent rules and simulated costs isolate the incremental rankings.
return function(ns, ids, emit)
    assert(#ids == 6593)
    local seed, expected, times = 2101, {}, {}
    local function draw(n)
        seed = (seed * 48271) % 2147483647
        return seed % n
    end
    local function observe(kind)
        if kind == "flags" then
            return { active = false, completed = false, repeatable = false, sessionDisabled = false }
        end
    end
    for _, q in ipairs(ids) do
        assert(expected[q] == nil, "duplicate inventory ID")
        expected[q] = false
    end
    collectgarbage("collect")
    local before = collectgarbage("count")
    local p = assert(ns.Planner.New(#ids, function() return { complete = true } end, observe))
    local function update(q, feasible, travel)
        local region = draw(12)
        local zone = region * 8 + draw(8) + 1
        local area = (zone - 1) * 8 + draw(8) + 1
        local cost = { travel = draw(80) + 1, combat = draw(12), waiting = draw(10),
            group = draw(5), revisit = draw(9) }
        if travel then cost = { travel = travel, combat = 0, waiting = 0, group = 0, revisit = 0 } end
        expected[q] = feasible and (cost.travel + cost.combat + cost.waiting + cost.group + cost.revisit)
        p:Refresh(q, { region = region, zone = zone, area = area, current = true,
            safe = true, feasible = feasible, cost = cost })
    end

    -- No acknowledgements. With no dependencies or loss risks, every
    -- feasible quest at tick zero competes on total seconds and numeric ID.
    local peak = 0
    local function compare()
        local winner, best, available = nil, nil, 0
        for _, q in ipairs(ids) do
            local cost = expected[q]
            if cost then
                available = available + 1
                if not best or cost < best or (cost == best and q < winner) then
                    winner, best = q, cost
                end
            end
        end
        local start = os.clock()
        local report = p:Review()
        times[#times + 1] = (os.clock() - start) * 1000
        assert(report.total == #ids and report.available == available, "coverage drift")
        if not winner then
            assert(report.state == "held" and not report.selected)
        else
            local count = #report.candidates
            peak = math.max(peak, count)
            assert(count > 0 and count <= 17, "candidate limit")
            assert(report.state == "feasible" and report.selected.quest == winner,
                ("planner mismatch on review %d, expected %d"):format(#times, winner))
        end
        return winner
    end

    for i = #ids, 1, -1 do update(ids[i], false) end
    compare()
    update(ids[#ids], true, 10)
    update(ids[1], true, 10)
    compare()
    for _, q in ipairs(ids) do update(q, draw(4) ~= 0) end
    collectgarbage("collect")
    local heap = collectgarbage("count") - before
    local winner = compare()
    for i = 1, 128 do
        -- Alternate moving the best row out of contention and updating
        -- arbitrary rows. Random updates alone rarely touch the minimum.
        local q = i % 2 == 0 and winner or ids[draw(#ids) + 1]
        update(q, i % 4 ~= 0, i % 4 == 2 and 200 or nil)
        winner = compare()
    end
    for _, q in ipairs(ids) do assert(p:Explain(q).quest == q, "lost ID " .. q) end
    if emit then
        for _, value in ipairs(times) do emit("ranking", value) end
        emit("rankingKiB", heap)
    end
    table.sort(times)
    print(("PASS: %d planner IDs, %d linear comparisons, peak %d candidates, " ..
        "heap delta %.2f KiB, review p95 %.3f CPU ms"):format(
        #ids, #times, peak, heap, times[math.ceil(#times * 0.95)]))
end

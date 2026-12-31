-- Offline starvation check. Only the ID set comes from the inventory.
-- Independent rules, placements, costs and first-credit eligibility are synthetic.
return function(newPlan, ids)
    local order, served = {}, {}
    for k, id in pairs(ids) do
        assert(type(k) == "number" and k > 0 and k % 1 == 0, "invalid index")
        assert(type(id) == "number" and id > 0 and id <= 2147483647 and id % 1 == 0, "invalid quest ID")
        assert(served[id] == nil, "duplicate quest ID")
        order[#order + 1], served[id] = id, false
    end
    local n = #order
    assert(n > 0 and n <= 8192, "invalid scope")
    for i = 1, n do assert(ids[i], "sparse scope") end
    table.sort(order)

    local function observe(kind)
        if kind == "flags" then
            return { active = false, completed = false, repeatable = false, sessionDisabled = false }
        end
    end
    local p = assert(newPlan(n, function() return { complete = true } end, observe))
    for i, id in ipairs(order) do
        assert(p:Refresh(id, { current = true, safe = true, feasible = true,
            region = i % 4, zone = 1 + i % 32, area = 1 + i % 256,
            cost = { travel = i, combat = 0, waiting = 0, group = 0, revisit = 0 } }))
    end

    -- Keep every served ID in contention. Acknowledgement grants no credit.
    local last, peak = 0, 0
    for tick = 1, n + 4 do
        local report = assert(p:Review())
        assert(report.total == n and report.available == n, "eligibility changed")
        local id = assert(report.selected, "no selection").quest
        assert(served[id] ~= nil, "foreign selection")
        peak = math.max(peak, #report.candidates)
        assert(peak <= 17, "shortlist overflow")
        assert(p:Acknowledge(report), "acknowledgement failed")
        if not served[id] then served[id], last = true, tick end
    end
    for _, id in ipairs(order) do assert(served[id], "starved quest " .. id) end
    return { count = n, ticks = n + 4, last = last, peak = peak }
end

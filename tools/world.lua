-- Run inside the pinned runtime replay. Only these observations are simulated.
return function(ns, folder, host, reverse)
    local ids, rules, levels = {}, {}, {}
    for line in io.lines(folder .. "ledger.tsv") do
        local id, known, zone, disputed, repeatable = line:match("^(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)")
        id = assert(tonumber(id))
        local r = ns.Ledger.Rules(id)
        ids[#ids + 1], rules[id] = id, r
        if known == "1" then
            assert(r and not r.complete and not r.confirmed)
            assert((r.disputed == true) == (disputed == "1") and (r.repeatable == true) == (repeatable == "1"))
            assert((r.logZone or r.zone or 0) == tonumber(zone))
            local level = host.QuestRecord(id)[host.F.LEVEL]
            if level and level > 0 then levels[id] = level end
        else
            assert(known == "0" and not r)
        end
    end
    local output = assert(io.open(folder .. "outcomes.tsv", "w"))
    output:write("profile\tquest\tzone\tcurrent\treason\tlifetime\tlifetimeReason\tbucket\tever\trepeatable\tchoice\tgrey\treasons\n")
    local function rule(id) return rules[id] end
    local function flag(v)
        if v == nil then return "?" end
        return v and "1" or "0"
    end
    local function replay(name, side, faction, race, class, bit, mask, level, ranks, history, season, points)
        level = assert(tonumber(level))
        local cls, rb = ns.QuestData.Bits({ faction = faction, raceToken = race, classToken = class, level = level })
        assert(cls == tonumber(mask) and rb == tonumber(bit))
        local who = { side = side, raceBit = rb, classBit = cls, level = level }
        local skills, done, count = {}, {}, 0
        for key, rank in ranks:gmatch("(%d+)/(%d+)") do skills[tonumber(key)] = tonumber(rank) end
        for key in history:gmatch("%d+") do
            local q = tonumber(key)
            assert(rules[q] and not done[q])
            done[q], count = true, count + 1
        end
        local function observe(kind, key)
            if kind == "identity" then return who end
            if kind == "flags" and rules[key] then
                return { active = false, completed = done[key] == true, sessionDisabled = false }
            end
            if kind == "skill" then return { rank = skills[key] or 0 } end
            if kind == "reputation" and key == 589 and points ~= "-" then
                return { reaction = 4, lower = 0, standing = tonumber(points) }
            end
            if kind == "holiday" and key == 10 and season ~= "-" then return { open = season == "1" } end
        end
        local book = ns.Ledger.New(rule, observe)
        local grey = host.GreyLevel(level)
        for i = 1, #ids do assert(book:Refresh(ids[reverse and (#ids + 1 - i) or i])) end
        assert(book.totals.total == #ids and book.totals.credited == count and book.totals.goals == 0)
        for _, q in ipairs(ids) do
            local r = book.rows[q]
            assert(not r.canAccept and r.current ~= "missed" and r.current ~= "disabled")
            assert(r.reason and r.lifetimeReason and #r.reasons > 0)
            output:write(table.concat({ name, q, r.zone, r.current, r.reason, r.lifetime, r.lifetimeReason,
                r.bucket, flag(r.ever), flag(r.repeatable), r.choice or "-", flag(levels[q] and levels[q] <= grey),
                table.concat(r.reasons, ",") }, "\t"), "\n")
        end
    end
    local fair = dofile("tools/fairness.lua")(ns.Planner.New, ids)
    local summary = assert(io.open(folder .. "fairness.tsv", "w"))
    summary:write("count\tticks\tlast\tpeak\n", table.concat({fair.count, fair.ticks, fair.last, fair.peak}, "\t"), "\n")
    assert(summary:close())
    for line in io.lines(folder .. "profiles.tsv") do
        local fields = {}
        for v in line:gmatch("[^\t]+") do fields[#fields+1] = v end
        assert(#fields == 12)
        replay(unpack(fields))
    end
    assert(output:close())
end

-- Verified fields are exported by tools/simulate.lua --facts. See
-- tests/verify_simulator.py. The experiment below these rows is synthetic.
local function quest(id, giver, ender, xp, fields)
    local q = fields or {}
    q.id, q.giver, q.ender, q.xp = id, giver, ender, xp
    q.minimum, q.copper = q.minimum or 1, q.copper or 0
    q.kind, q.target, q.count = q.kind or "none", q.target or 0, q.count or 0
    return q
end

local alliance = {
    quest(783, 823, 197, 40),
    quest(7, 197, 197, 170, { before = 783, kind = "kill", target = 6, count = 10, copper = 25 }),
    quest(15, 197, 197, 250, { before = 7, kind = "kill", target = 257, count = 10, copper = 40 }),
    quest(18, 823, 823, 360, { before = 783, minimum = 2, kind = "item", target = 752, count = 12 }),
    quest(5261, 823, 196, 85, { before = 783, blocker = 33 }),
    quest(33, 196, 196, 170, { kind = "item", target = 750, count = 8 }),
}
local horde = {
    quest(787, 3144, 3143, 40, { blocker = 788 }),
    quest(4641, 10176, 3143, 40, { blocker = 788 }),
    quest(788, 3143, 3143, 170, { kind = "kill", target = 3098, count = 10 }),
    quest(789, 3143, 3143, 250, { before = 788, kind = "item", target = 4862, count = 10 }),
    quest(4402, 9796, 9796, 380, { before = 788, kind = "item", target = 11583, count = 10, copper = 50 }),
    quest(790, 3287, 3287, 450, { kind = "item", target = 4905, count = 1 }),
    quest(804, 3287, 3143, 110, { before = 790 }),
}

-- Stress conditions, not quest requirements. A pre-existing profession
-- gains one rank from practice. Other work needs that rank and standing.
-- Site coordinates are walking seconds along two axes. Drop rates are
-- assumed percentages, independent of the disputed source estimates.
local conditions = {
    [7] = { site = 1, practice = true },
    [15] = { site = 2 },
    [18] = { site = 3, chance = 35, rank = 2, rep = 30, fee = 20, group = true },
    [33] = { site = 4, chance = 45 },
    [788] = { site = 1, practice = true },
    [789] = { site = 2, chance = 40, rank = 2, rep = 30, fee = 20, group = true },
    [4402] = { site = 3, chance = 100 },
    [790] = { site = 4, chance = 60 },
}
local function world(side, map, quests, start, places)
    for _, q in ipairs(quests) do
        for key, value in pairs(conditions[q.id] or {}) do q[key] = value end
    end
    return { side = side, map = map, quests = quests, start = start, places = places,
        logCap = 2, slots = 1, copper = 0, skills = { [164] = 1 }, skill = 164,
        faction = side == "A" and 72 or 76, groupAt = 600 }
end

return {
    world("A", 1429, alliance, 823, {
        [823] = { 0, 0 }, [197] = { 8, 3 }, [196] = { 4, 5 },
        { 14, 8 }, { 17, 7 }, { 26, 22 }, { 6, 12 },
    }),
    world("H", 1411, horde, 10176, {
        [10176] = { 0, 0 }, [3143] = { 12, 4 }, [3144] = { 3, 6 }, [3287] = { 26, 10 }, [9796] = { 9, 8 },
        { 16, 8 }, { 26, 16 }, { 14, 17 }, { 25, 13 },
    }),
}

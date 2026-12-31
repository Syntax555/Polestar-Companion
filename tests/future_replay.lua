-- Replay the actual sliced reverse index, Codex records and tooltip dispatcher.
return function(ns, env, folder, run, emit)
    local host, pending, ready = env.Polestar
    host.After = function(delay, fn) assert(delay == 0 and not pending) pending = fn end
    host.Fire = function(event) assert(event == "QUESTDB_ITEM_QUESTS") ready = true end
    assert(not ns.QuestData.ItemLinks(2318))
    local slices = 0
    while pending do
        local fn = pending
        pending = nil
        slices = slices + 1
        assert(slices <= 62)
        fn()
    end
    assert(ready and slices == 62)
    local count, total = 0, 0
    for line in io.lines(folder .. "uses.tsv") do
        local item, expected = line:match("^(%d+) (.+)$")
        local rows = assert(ns.QuestData.ItemLinks(tonumber(item)), item)
        local result = {}
        for _, r in ipairs(rows) do
            result[#result + 1] = table.concat({ r.quest, r.role, r.slot or 0, r.count or 0 }, "/")
        end
        assert(table.concat(result, ",") == expected, item)
        count, total = count + 1, total + #rows
    end
    assert(count == 4157)
    for i = 1, 6 do run("Polestar_Codex/Items" .. i .. ".lua", "Polestar", host) end
    local needs = assert(ns.CodexNeeds(96018))
    assert(needs[2].item == 255667 and needs[2].count == 4 and needs[2].role == "spent")
    assert(needs[4].item == 255667 and needs[4].count == 4 and needs[4].role == "spent")
    local found = false
    for _, o in ipairs(assert(ns.CodexSources(2318))) do
        if o.kind == "craft" and o.id == 2881 and o.skill == 165 and o.rank == 1 then found = true end
    end
    assert(found, "Light Leather recipe")
    local function no() return false end
    host.Hidden, host.Compat.IsSecret = no, no
    host.Hook = function(_, fn) return fn end
    local post, lines = nil, {}
    env.Enum = { TooltipDataType = { Item = 0 } }
    env.TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) assert(kind == 0) post = fn end }
    env.GameTooltip = { NumLines = function() return #lines end, AddLine = function(_, line) lines[#lines + 1] = line end }
    run("Polestar/Core/Hooks.lua", "Polestar", host)
    local cmd = env.SlashCmdList.POLESTARCOMPLETIONISTMATERIALS
    env.C_Timer = { After = host.After }
    local times = {}
    local function request(id)
        local function measure(fn)
            local start = os.clock()
            fn()
            times[#times + 1] = (os.clock() - start) * 1000
        end
        measure(function() cmd(id) end)
        while pending do
            local fn = pending
            pending = nil
            measure(fn)
            assert(#times <= 100)
        end
    end
    local printed = 0
    env.print = function() printed = printed + 1 end
    request("15407")
    assert(#times >= 7 and printed == 54, printed)
    table.sort(times)
    print(("49-link command, %d slices median %.3f ms max %.3f ms (mock client)"):format(
        #times, times[math.ceil(#times / 2)], times[#times]))
    if emit then
        -- Keep the first use and nine repeated requests, including all continuations.
        for i = 1, 10 do
            if i > 1 then
                times, printed = {}, 0
                request("15407")
                assert(#times >= 7 and printed == 54)
            end
            for _, value in ipairs(times) do emit("materials", value) end
        end
        times = {}
    end
    request("2318")
    assert(not post)
    cmd("tips on")
    post(env.GameTooltip, { id = 2318 })
    post(env.GameTooltip, { id = 2318 })
    assert(#lines == 1 and lines[1]:find("Item 2318"))
    cmd("tips off")
    lines = {}
    post(env.GameTooltip, { id = 2318 })
    assert(#lines == 0)
    print(("PASS %d reverse item keys, %d links, %d slices, Codex spends, craft and tooltip hook"):format(count, total, slices))
end

-- Optional digest-checked area replay. No login, host, or character facts.
local fixture = dofile("tests/fixtures/character.lua")

for _, suffix in ipairs({ "", "_Camelot" }) do
    local _, frame, _, _, ns = fixture(suffix)
    local areas, empty, groups, readings, conflicts = 0, 0, 0, 0, 0
    local previous
    for line in io.lines(arg[2]) do
        local area, q, slot, count = line:match("^(%S+)\t(%d+)\t(%d+)\t(%d+)$")
        assert(area, line)
        if area ~= previous then areas, previous = areas + 1, area end
        q, slot, count = tonumber(q), tonumber(slot), tonumber(count)
        if count == 0 then
            assert(q == 0 and slot == 0)
            empty = empty + 1
        else
            local row = ns.Readiness.Classify({ quest = q, slot = slot, conflict = count > 1 }, nil)
            assert(row.quest == q and row.slot == slot and row.state == "uncertain", line)
            assert(row.reason == (count > 1 and "conflict" or "evidence"), line)
            groups, readings = groups + 1, readings + count
            if count > 1 then conflicts = conflicts + 1 end
        end
    end
    assert(areas == 111 and empty == 4 and readings == 13769 and groups == 13683 and conflicts == 85)
    assert(frame.reads == 0 and ns.Scheduler.Status().state == "stopped")
end
print("PASS: both manifests, 111 areas, 4 without objectives, 13769 readings, 13683 groups, 85 conflicts")

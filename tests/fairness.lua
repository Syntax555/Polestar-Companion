local fairness = dofile("tools/fairness.lua")
local newPlan = assert(loadfile("tools/simulator.lua"))(arg[1]).newPlan
-- Verified IDs from the Phase 21 planner and Phase 29 starting fixtures.
local ids = { 298, 301, 302, 2041, 2040, 3448, 3449, 3461, 783, 7, 15, 18, 5261, 33,
    788, 789, 4402, 790, 804, 787, 4641 }
local result = fairness(newPlan, ids)
assert(result.count == #ids and result.ticks == #ids + 4)
assert(result.last >= #ids and result.last <= result.ticks and result.peak < #ids)
local reversed = {}
for i, id in ipairs(ids) do reversed[#ids + 1 - i] = id end
local other = fairness(newPlan, reversed)
assert(other.last == result.last and other.peak == result.peak)

local function rejects(factory, scope, reason)
    local ok, err = pcall(fairness, factory, scope)
    assert(not ok and err:find(reason, 1, true), reason)
end
rejects(newPlan, { 298, 298 }, "duplicate quest ID")
rejects(newPlan, { 298, 0 }, "invalid quest ID")
rejects(newPlan, { [2] = 298 }, "sparse scope")
-- Simulate a scheduler that reports success without advancing the clock.
local function frozen(...)
    local p = newPlan(...)
    function p.Acknowledge() return true end
    return p
end
rejects(frozen, { 298, 301 }, "starved quest 301")
print("PASS: bounded first selection, stable order, malformed inputs and simulated starvation")

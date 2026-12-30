-- Run from the repository root with Lua 5.1. No game or host required.
local worlds = dofile("tools/sim_worlds.lua")
local sim = dofile("tools/simulator.lua")

if #arg == 1 and arg[1] == "--facts" then
    for _, w in ipairs(worlds) do
        for _, q in ipairs(w.quests) do
            print(w.side, w.map, q.id, q.minimum, q.before or 0, q.blocker or 0, q.giver, q.ender,
                q.kind, q.target, q.count, q.xp, q.copper)
        end
    end
    return
elseif #arg == 1 and arg[1] == "--xp" then
    print(unpack(sim.xp))
    return
end

local seed, trace, solo, sweep
for _, value in ipairs(arg) do
    if value == "--trace" then trace = true
    elseif value == "--no-group" then solo = true
    elseif value == "--sweep" and #arg == 1 then sweep = true
    elseif not seed and value:match("^%d+$") and tonumber(value) >= 1 and tonumber(value) < 2147483647 then
        seed = tonumber(value)
    else
        io.stderr:write("usage: lua5.1 tools/simulate.lua [seed 1..2147483646] [--trace] [--no-group] | --sweep\n")
        os.exit(2)
    end
end

local seeds = seed and { seed } or { 29, 742, 2026 }
if sweep then for i = 1, 100 do seeds[i] = i end end
print("side", "seed", "policy", "status", "coverage", "level", "travel_s", "visits", "returns",
    "wait_s", "total_s", "copper", "rolls", "log_peak", "bag_peak")
for _, w in ipairs(worlds) do
    if solo then w.groupAt = false end
    for _, n in ipairs(seeds) do
        for _, policy in ipairs(sim.policies) do
            local r = sim.run(w, policy, n)
            print(w.side, n, policy, r.status, r.credited .. "/" .. #r.ids, r.level, r.travel,
                r.visits, r.returns, r.wait, r.seconds, r.copper, r.rolls, r.logPeak, r.bagPeak)
            for _, id in ipairs(r.ids) do
                if not r.done[id] then print("  pending", id, r.pending[id]) end
            end
            if trace then
                print("  second", "action", "quest", "site", "progress", "level", "xp", "copper", "log", "bags", "rank", "rep")
                for _, t in ipairs(r.trace) do
                    print("  " .. t.at, t.action, t.id, t.site, t.progress, t.level, t.xp, t.copper, t.log, t.bags, t.rank, t.rep)
                end
            end
        end
    end
end

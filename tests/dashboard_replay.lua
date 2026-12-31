-- Optional test with pinned readers. Only the client, frame surface and
-- second (offline union) ID source are doubles. Use the packaged ledger.
return function(ns, env, folder, emit)
    local pack, all = {}, {}
    for line in io.lines(folder .. "ledger.tsv") do
        local id, present = line:match("^(%d+)%s+(%d)")
        table.insert(all, tonumber(id))
        if present == "1" then table.insert(pack, tonumber(id)) end
    end
    table.sort(pack)
    table.sort(all)
    assert(#pack == 6197 and #all == 6593)
    assert(ns.CodexItem(151, 1, 8) == 1528 and not ns.CodexItem(151, 1, 7))
    assert(not ns.CodexItem(287, 1, 5) and not ns.CodexItem(151, 65, 8))
    env.UnitAffectingCombat = function() return false end
    ns.Character.Stamp = function() return 1, 100 end
    ns.Character.Read = function(kind, q)
        if kind == "flags" then return { state = "known", active = false, completed = q == 27 or q == 90 } end
        return { state = "unknown" }
    end
    ns.Character.Current = function() return true end
    local ui = dofile("tests/fixtures/dashboard.lua")(env)
    local function memory()
        collectgarbage("collect")
        return collectgarbage("count")
    end
    local function sweep(ids, zones)
        local function sample(name)
            if emit then return function(value) emit(name .. #ids, value) end end
        end
        local before = memory()
        ui.toggle()
        local slices, p95, worst = ui:finish(sample("scan"))
        ui:has(#ids .. " IDs")
        ui:has("2 credited")
        ui:has("One-time goals  ?")
        ui:has("·    " .. zones)
        ui:has("Unassigned")
        ui:has((#ids == 6197 and 169 or 565) .. " IDs")
        if #ids == 6197 then ui:has("396 unresolved") end
        local used = memory()
        ui:walk(ids, sample("paint"))
        ui:search(2955)
        ui:has(#ids == 6197 and "outside this snapshot" or "missing record")
        ui:search(27)
        ui:has("character history")
        ui.toggle()
        assert(not ui.frame.scripts.OnUpdate)
        if emit then
            sample("openKiB")(used - before)
            sample("releasedKiB")(used - memory())
        end
        print(("PASS: dashboard %d IDs, %d pages, 8 rows, %d slices p95 %.3f ms max %.3f ms, open delta %.1f KiB, released %.1f KiB")
            :format(#ids, math.ceil(#ids / 8), slices, p95, worst, used - before, used - memory()))
    end
    sweep(pack, 65)
    local made = ui.made
    local original = ns.QuestData.Catalog
    ns.QuestData.Catalog = function()
        return { count = #all, outside = 0, current = function() return true end, at = function(i) return all[i] end }
    end
    sweep(all, 65)
    ns.QuestData.Catalog = original
    assert(ui.made == made)
    if emit then
        ui.toggle()
        local tick = assert(ui.frame.scripts.OnUpdate)
        tick()
        local diag = env.SlashCmdList.POLESTARCOMPLETIONISTDIAG
        diag("disable")
        tick()
        assert(not ui.frame.scripts.OnUpdate and not ui.frame:IsShown() and not ns.QuestData.Catalog())
        assert(ns.QuestData.Status() == "disabled" and ns.CodexStatus() == "disabled")
        diag("enable")
        assert(ns.QuestData.Status() == "ready" and ns.CodexStatus() == "ready")
    end
end

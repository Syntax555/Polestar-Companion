-- Public guide and navigation signals for the isolated presentation and worker tests.
local normal = "example/guide"
return function(f, env, ns)
    local h = { API = { version = 1 }, Lookup = {}, Engine = {}, Nav = { API = { version = 1, minor = 1 } } }
    local nav = h.Nav.API
    env.Polestar = h
    local d = { f = f, env = env, ns = ns, host = h, api = nav, generation = 0, registrations = 0,
        switches = 0, replacements = 0, revoked = 0, forbidden = 0, valid = true, defs = {} }
    local function forbidden()
        d.forbidden = d.forbidden + 1
        error("unexpected write")
    end
    env.AcceptQuest, env.CompleteQuest, env.GetQuestReward = forbidden, forbidden, forbidden
    nav.Navigate, nav.Cancel = forbidden, forbidden
    function h.On(name, handler)
        assert(name == "GUIDE_CHANGED" and not d.listener)
        d.listener = handler
        return handler
    end
    function h.Off(handle)
        assert(handle == d.listener)
        d.listener = nil
    end
    function d.select(id)
        d.active = id
        d.listener(id)
    end
    function h.Lookup.RegisterPlanner(kind, builder)
        assert(not d.builder and kind == "polestarcompletionistroute")
        d.builder = builder
    end
    function h.Lookup.BuildGuide(kind, key)
        local def = assert(d.builder(key))
        def.id, def.pack = "lookup/" .. kind .. "/" .. key, "lookup"
        if d.build then d.build(def) end
        return def
    end
    function h.RegisterGuide(def)
        assert(not d.defs[def.id] and def.pack == "lookup")
        d.registrations = d.registrations + 1
        d.defs[def.id] = def
        if d.register then d.register() end
        return true
    end
    function h.Engine.SetGuide(id)
        assert(id == normal or d.defs[id])
        d.switches = d.switches + 1
        if not d.silent then d.select(id) end
        return true
    end
    function h.API.ReplaceSteps(id, steps)
        assert(id == d.active and d.defs[id] and d.defs[id].steps ~= steps)
        d.replacements = d.replacements + 1
        if d.replace then d.replace() end
        if d.reason then return false, d.reason end
        d.defs[id].steps = steps
        if not d.silent then d.select(id) end
        return true
    end
    function nav.Active() return d.occupied == true, d.owner end
    function nav.Target() return d.target end
    return d
end

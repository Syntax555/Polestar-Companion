-- Simulate the documented two-result loader independently of data pack state.
return function(api)
    api = api or {}
    local loaded = api.IsAddOnLoaded
    function api.DoesAddOnExist(name)
        assert(name == "PolestarCompletionist")
        return false
    end
    function api.IsAddOnLoaded(name)
        if name == "PolestarCompletionist" then return false, false end
        if loaded then return loaded(name) end
    end
    return api
end

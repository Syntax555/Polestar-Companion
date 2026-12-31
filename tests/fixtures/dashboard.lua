-- Minimal visible frame model. Count allocations, detachments and visible text.
return function(e)
    local ui = { rows = {}, buttons = {}, made = 0 }
    local function noop() end
    local widget = {}
    for _, name in ipairs({ "ClearFocus", "SetAutoFocus", "SetNumeric", "SetMaxLetters", "SetSize", "SetPoint", "SetFrameStrata", "SetClampedToScreen", "SetMovable",
            "EnableMouse", "RegisterForDrag", "EnableMouseWheel", "SetColorTexture", "SetAllPoints", "SetJustifyH" }) do
        widget[name] = noop
    end
    local function object()
        ui.made = ui.made + 1
        return setmetatable({ scripts = {}, lines = {}, visible = true }, { __index = widget })
    end
    function widget:GetText() return self.text end
    function widget:SetScript(name, fn) self.scripts[name] = fn end
    function widget:SetText(value) self.text = value end
    function widget.CreateTexture() return object() end
    function widget:CreateFontString()
        local line = object()
        table.insert(self.lines, line)
        return line
    end
    function widget:Show() self.visible = true end
    function widget:Hide()
        if self.visible and self.scripts.OnHide then self.scripts.OnHide(self) end
        self.visible = false
    end
    function widget:IsVisible() return self.visible end
    widget.IsShown = widget.IsVisible
    function widget:click() assert(self.visible) self.scripts.OnClick(self) end
    e.UIParent = {}
    e.CreateFrame = function(kind, name, parent, template)
        local b = object()
        assert(not name)
        if kind == "Frame" then
            assert(parent == e.UIParent and not ui.frame)
            ui.frame = b
        elseif kind == "EditBox" then
            assert(parent == ui.frame and template == "InputBoxTemplate")
            ui.find = b
        elseif template then
            assert(parent == ui.frame and template == "UIPanelButtonTemplate")
            table.insert(ui.buttons, b)
        else
            assert(parent == ui.frame)
            table.insert(ui.rows, b)
        end
        return b
    end
    function ui:click(caption)
        for _, b in ipairs(self.buttons) do
            if b.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == caption then return b:click() end
        end
        error(caption)
    end
    function ui:screen()
        local lines = {}
        local function read(b)
            if b.visible then
                for _, v in ipairs(b.lines) do table.insert(lines, v.text or "") end
            end
        end
        read(self.frame)
        for _, b in ipairs(self.rows) do read(b) end
        return table.concat(lines, "\n")
    end
    function ui:has(value)
        local s = self:screen()
        assert(s:find(value, 1, true), value .. " missing in " .. s)
    end
    function ui:finish(record)
        local times = {}
        while self.frame.scripts.OnUpdate do
            local before = os.clock()
            self.frame.scripts.OnUpdate()
            times[#times + 1] = (os.clock() - before) * 1000
            assert(#times <= 6600)
        end
        if record then
            for _, value in ipairs(times) do record(value) end
        end
        table.sort(times)
        return #times, times[math.ceil(#times * 0.95)], times[#times]
    end
    function ui:search(id)
        self.find:SetText(id .. "")
        self.find.scripts.OnEnterPressed()
    end
    function ui:walk(ids, record)
        local n, before = 0, self.made
        for page = 1, math.ceil(#ids / 8) do
            local start = os.clock()
            self:click(page == 1 and "Quests" or ">")
            if record then record((os.clock() - start) * 1000) end
            for _, row in ipairs(self.rows) do
                if row.visible then
                    n = n + 1
                    assert(row.lines[1].text == "Quest " .. ids[n], row.lines[1].text)
                end
            end
        end
        assert(n == #ids and before == self.made and #self.rows == 8)
    end
    ui.toggle = assert(e.SlashCmdList.POLESTARCOMPLETIONISTDASH)
    e.debugprofilestop = function() return os.clock() * 1000 end
    return ui
end

-- Simulate only the Settings calls used by both pinned Polestar loaders and
-- documented client frame methods. Never assume a native guide menu hook.
local function attach(env, mode)
    local ui = { buttons = {}, boxes = {}, labels = {}, registered = 0, made = 0, draws = 0 }
    local function noop() end
    local widget = { SetJustifyH = noop, SetFrameStrata = noop, EnableMouse = noop, SetColorTexture = noop,
        SetAllPoints = noop, SetAutoFocus = noop, SetMaxLetters = noop, ClearFocus = noop }
    local function object(parent)
        ui.made = ui.made + 1
        return setmetatable({ scripts = {}, parent = parent, shown = true, enabled = true }, { __index = widget })
    end
    function widget:SetPoint(_, _, _, x, y) self.x, self.y = x, y end
    function widget:SetSize(width, height) self.width, self.height = width, height end
    function widget:SetClampedToScreen(flag) self.clamped = flag end
    function widget:SetEnabled(enabled) self.enabled = enabled end
    function widget:IsEnabled() return self.enabled end
    function widget:SetScript(name, fn)
        assert(name ~= "OnUpdate" and name ~= "OnEvent")
        self.scripts[name] = fn
    end
    function widget:SetText(text) self.text = text ui.draws = ui.draws + 1 end
    function widget:GetText() return self.text end
    function widget:CreateTexture() return object(self) end
    function widget:CreateFontString()
        local label = object(self)
        table.insert(ui.labels, label)
        return label
    end
    function widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function widget:IsShown() return self.shown end
    function widget:Show()
        if self.shown then return end
        self.shown = true
        if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function widget:Hide()
        if not self.shown then return end
        self.shown = false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    local fallback = env.CreateFrame
    env.UIParent = object()
    function env.CreateFrame(kind, name, parent, template)
        if not parent then return fallback(kind, name, parent, template) end
        assert(not name)
        local w = object(parent)
        if kind == "Button" then
            assert(template == "UIPanelButtonTemplate")
            if parent == env.UIParent then assert(not ui.launcher) ui.launcher = w end
            table.insert(ui.buttons, w)
        elseif kind == "EditBox" then
            assert(template == "InputBoxTemplate")
            table.insert(ui.boxes, w)
        else
            assert(kind == "Frame")
            if parent == env.UIParent then ui.panel = w end
        end
        return w
    end
    if mode ~= "missing" then
        local handle = {}
        env.Settings = {}
        function env.Settings.RegisterCanvasLayoutCategory(canvas, name)
            assert(canvas == ui.panel and name == "Polestar Companion" and not ui.canvas)
            ui.canvas = canvas
            if mode ~= "refuseCanvas" then return handle end
        end
        function env.Settings.RegisterAddOnCategory(category)
            assert(category == handle and ui.registered == 0)
            ui.registered = ui.registered + 1
            if mode == "refused" then return false end
            if mode == "throws" then error("incompatible client") end
        end
    end
    function ui:open()
        if self.launcher then self:click("Polestar Companion") else self.canvas:Show() end
    end
    function ui:hide() self.panel:Hide() end
    function ui:button(caption)
        for _, b in ipairs(self.buttons) do
            if b:IsVisible() and b.text == caption then return b end
        end
        error(caption)
    end
    function ui:click(caption)
        local b = self:button(caption)
        assert(b.enabled, caption .. " disabled")
        b.scripts.OnClick(b)
    end
    function ui:has(text)
        for _, label in ipairs(self.labels) do
            if label:IsVisible() and label.text and label.text:find(text, 1, true) then return end
        end
        error(text)
    end
    return ui
end

if ... == "helper" then return attach end

local fixture = dofile("tests/fixtures/character.lua")
local function panel(suffix, mode, german, db)
    local _, f, e, _, ns = fixture(suffix, db)
    f.locale = german and "deDE" or "enUS"
    local ui = attach(e, mode)
    local s, calls, resumeFollow = { state = "off", reason = "pending" }, {}
    local function noop() end
    ns.Alpha = { Status = function() return s end, Reset = noop, Event = noop, Suspend = noop }
    for key, state in pairs({ Start = "ready", Follow = "following", Pause = "paused", Resume = "ready",
            Stop = "stopped", Return = "off" }) do
        ns.Alpha[key] = function()
            calls[#calls + 1] = key
            if key == "Pause" then resumeFollow = s.follow end
            s.state = key == "Resume" and resumeFollow and "following" or state
            s.reason = s.state == "ready" and "protect" or s.state == "paused" and "paused" or nil
            s.stale, s.follow, s.canReturn = s.state == "paused", s.state == "following", s.state ~= "off"
            s.kind, s.quest, s.available, s.held = "accept", 7, 1, 2
            return true
        end
    end
    ns.ToggleDashboard = function() ui.details = true end
    f:login()
    assert(ui.launcher or ui.canvas)
    ns.Controls.Login()
    ui:open()
    return ui, s, calls, ns, f, e
end

local function layout(ui)
    -- Button geometry in UI units, no client glyph or scale assumptions.
    for i, b in ipairs(ui.buttons) do
        if b:IsVisible() and b ~= ui.launcher then
            assert(b.x >= 0 and b.x + b.width <= 464 and -b.y + b.height <= 406)
            for j = 1, i - 1 do
                local c = ui.buttons[j]
                assert(not c:IsVisible() or b.parent ~= c.parent or b.x + b.width <= c.x
                    or c.x + c.width <= b.x or b.y - b.height >= c.y or c.y - c.height >= b.y)
            end
        end
    end
end

local function actions(suffix, german)
    local ui, s, calls, ns, f, env = panel(suffix, nil, german)
    assert(ui.registered == 1 and not ui.launcher and #calls == 0 and #f.captures == 0)
    layout(ui)
    ui:has(german and "Live-Start gesperrt" or "Live start is locked")
    local start, follow = german and "Starten" or "Start", german and "Folgen" or "Follow"
    local pause, resume = german and "Pausieren" or "Pause", german and "Fortsetzen" or "Resume"
    local stop, back = german and "Stoppen" or "Stop", german and "Zurück" or "Return"
    assert(not ui:button(follow).enabled and not ui:button(back).enabled)
    ui:button(follow).scripts.OnClick()
    assert(#calls == 0)
    f.combat = true
    ui:click(start)
    ui:has(german and "Kampfende" or "combat")
    assert(#calls == 0)
    f.combat = false
    ui:click(start)
    ui:has(german and "Verlust vermeiden" or "Prevent loss")
    ui:has(german and "Angebot prüfen" or "Review the offer")
    ui:has(german and "2 zurückgestellt" or "2 held")
    ui:click(pause)
    ui:click(resume)
    assert(ui:button(follow).enabled)
    ui:click(follow)
    local made = ui.made
    local hidden = ui:button(stop)
    ui:hide()
    local draws = ui.draws
    s.kind = "kill"
    ns.Controls.Refresh()
    hidden.scripts.OnClick()
    assert(ui.draws == draws and #calls == 4)
    ui:open()
    ui:has(german and "Questziel erledigen" or "Work on the objective")
    assert(ui.made == made and #calls == 4)
    f.combat = true
    ui:click(pause)
    ui:has(german and "die Wahl für Folgen" or "Follow choice")
    ui:has(german and "Veraltet" or "Out of date")
    assert(not pcall(ui.has, ui, "Quest 7") and ui:button(resume).enabled)
    ui:click(resume)
    assert(#calls == 5)
    f.combat = false
    ui:click(resume)
    assert(not ui:button(follow).enabled)
    env.UnitAffectingCombat = function() return "secret" end
    ui:click(stop)
    ui:click(back)
    assert(#calls == 7)
    env.UnitAffectingCombat = function() return false end
    ui:click(back)
    assert(table.concat(calls, "/") == "Start/Pause/Resume/Follow/Pause/Resume/Stop/Return")
    ui:click(german and "Übersicht" or "Dashboard")
    assert(ui.details and #calls == 8)
    s.state, s.reason = "held", "chapter"
    ns.Controls.Refresh()
    ui:has(german and "Kapitel" or "Chapter")
    s.reason = "private"
    ns.Controls.Refresh()
    ui:has(german and "Keine verlässlichen" or "No reliable")
    assert(not pcall(ui.has, ui, "private"))
end

local function settings(suffix, german)
    local ui, _, calls, ns, f, env = panel(suffix, nil, german)
    local options = german and "Einstellungen" or "Settings"
    local save = german and "Speichern" or "Save"
    local cancel = german and "Abbrechen" or "Cancel"
    local db = env.PolestarCompanionCharDB
    local old, revision = db.settings, ns.Settings.Revision()
    ui:click(options)
    layout(ui)
    assert(#ui.boxes == 3 and ui:button(save).enabled)
    local budget, scope, point = unpack(ui.boxes)
    budget:SetText("120")
    scope:SetText("1429")
    point:SetText("1429 0,3 0.8")
    ui:click(german and "Auktionshaus  •  aus" or "Auction House  •  off")
    ui:click(german and "PvP  •  erlaubt" or "PvP  •  allowed")
    ui:click(german and "Gruppe  •  erlaubt" or "Group  •  allowed")
    ui:click(german and "Stabilität  •  ausgewogen" or "Stability  •  balanced")
    ui:click(german and "Leistung  •  normal" or "Performance  •  normal")
    assert(db.settings == old)
    f.combat = true
    ui:click(save)
    assert(db.settings == old)
    f.combat = false
    ui:click(save)
    assert(db.settings ~= old and ns.Settings.Revision() == revision + 1)
    local value = db.settings
    assert(value.budget == 120 and value.ah and value.scope == 1429 and value.pvp == "defer" and value.group == "defer")
    assert(value.stability == "steady" and value.performance == "low")
    assert(value.destination.map == 1429 and value.destination.x == 0.3 and value.destination.y == 0.8)
    ui:click(options)
    local count = ui.made
    point:SetText("1429 0,3 1.2")
    ui:click(save)
    ui:has(german and "Eingaben prüfen" or "Check the values")
    assert(db.settings == value)
    ui:click(cancel)
    ui:click(options)
    assert(ui.made == count and budget:GetText() == "120" and scope:GetText() == "1429")
    budget:SetText("800")
    ui:hide()
    ui:open()
    ui:click(options)
    assert(budget:GetText() == "120")
    ns.Settings.Load(db)
    ui:click(save)
    assert(db.settings == value)
    ui:has(german and "Einstellungen geändert" or "Settings changed")
    ui:click(cancel)
    ui:click(options)
    budget:SetText("")
    scope:SetText("")
    point:SetText("")
    ui:click(save)
    assert(db.settings.budget == "wallet" and db.settings.scope == "world" and not db.settings.destination)
    ui:click(options)
    ui:click(german and "Standard" or "Defaults")
    assert(db.settings.ah)
    ui:click(save)
    assert(not db.settings.ah and #calls == 0 and #f.captures == 0)
    ui:click(options)
    old = db.settings
    env.C_AddOns.DoesAddOnExist = function() return true end
    ui:click(save)
    assert(db.settings == old and ns.blocked and #calls == 0)
end

local function faults(suffix)
    local _, light, bare, _, core = fixture(suffix)
    local extra = 0
    bare.CreateFrame = function() extra = extra + 1 error("unexpected control frame") end
    light:login()
    core.Controls.Login()
    core.Controls.Refresh()
    assert(extra == 0)
    for _, mode in ipairs({ "missing", "refused", "refuseCanvas", "throws" }) do
        local ui, _, calls, ns = panel(suffix, mode)
        assert(ui.launcher and ui.launcher.clamped and ui.panel.clamped and #calls == 0)
        local made = ui.made
        ui:click("Close")
        assert(not ui.panel:IsVisible())
        ns.Controls.Login()
        ui:open()
        assert(ui.made == made and #calls == 0)
        ui:click("Start")
        assert(#calls == 1)
    end
    local _, f, env, _, ns = fixture(suffix)
    local ui = attach(env)
    f.combat = true
    f:login()
    assert(not ui.canvas and not ui.launcher)
    f.combat = false
    f:fire("PLAYER_REGEN_ENABLED")
    assert(ui.registered == 1)
    local _, bad, e = fixture(suffix)
    local other = attach(e)
    bad.build = "70888"
    bad:login()
    assert(not other.canvas and not other.launcher and not e.PolestarCompanionCharDB)
    assert(not ns.blocked)
    local db = { version = 2, owner = "private-player", bank = {}, turnedIn = {}, settings = false }
    local broken = panel(suffix, nil, false, db)
    broken:click("Settings")
    broken:button("Save").scripts.OnClick()
    assert(not broken:button("Save").enabled and not db.settings)
    broken:click("Defaults")
    broken:click("Save")
    assert(db.settings.version == 1)
    db.settings.version = 2
    local future = panel(suffix, nil, false, db)
    future:click("Settings")
    future:has("Newer settings")
    assert(db.settings.version == 2 and #future.boxes == 3 and not future.boxes[1]:IsVisible())
end

for _, suffix in ipairs({ "", "_Camelot" }) do
    for _, german in ipairs({ false, true }) do
        actions(suffix, german)
        settings(suffix, german)
    end
    faults(suffix)
end
print("PASS: both manifests, click-only controls, English/German layouts, settings, combat and fallback")

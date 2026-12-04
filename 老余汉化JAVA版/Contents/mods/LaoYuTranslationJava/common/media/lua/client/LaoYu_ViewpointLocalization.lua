-- Viewpoint's added vanilla settings row. Keep FPS numbers and saved indices intact.
local Patch = { combos = setmetatable({}, { __mode = "k" }), labels = setmetatable({}, { __mode = "k" }),
    windows = setmetatable({}, { __mode = "k" }), enabled = false, revision = 0 }

local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name() == "CN"
end

local function active()
    return getActivatedMods and getActivatedMods():contains("Viewpoint")
end

local function refreshMenu(self, force)
    local combo = self.viewpointMenuCombo or self.LaoYuViewpointMenuCombo
    if force and not self.viewpointMenuCombo then
        for _, option in ipairs(self.gameOptions and self.gameOptions.options or {}) do
            if option.name == "viewpointMenuFramerate" then
                combo = option.control
                self.LaoYuViewpointMenuCombo = combo
                break
            end
        end
    end
    if not combo or not combo.options then return end
    local panel = self.mainPanel
    local children = panel and panel.children
    local cn = chinese()
    local state = Patch.windows[self]
    if not force and state and state.combo == combo and state.panel == panel and state.children == children
            and state.options == combo.options and state.cn == cn and state.revision == Patch.revision then return end
    if not state or force or state.combo ~= combo or state.panel ~= panel or state.children ~= children then
        state = { combo = combo, panel = panel, children = children, labels = {} }
        Patch.windows[self] = state
        for _, child in pairs(children or {}) do
            if child.name == "Menu framerate" then Patch.labels[child] = child.name end
            if Patch.labels[child] then state.labels[#state.labels + 1] = child end
        end
    end
    state.cn, state.revision, state.options = cn, Patch.revision, combo.options
    local original = Patch.combos[combo]
    local first = combo.options[1]
    local caption = type(first) == "table" and first.text or first
    if not original and caption == "Same as in-game" then
        original = caption
        Patch.combos[combo] = original
    end
    if original then
        local translated = Patch.enabled and cn and getText("UI_LaoYu_Viewpoint_SameAsGame") or original
        if type(first) == "table" then first.text = translated else combo.options[1] = translated end
    end
    for _, child in ipairs(state.labels) do
        local source = Patch.labels[child]
        if source and type(child.setName) == "function" then
            child:setName(Patch.enabled and cn and getText("UI_LaoYu_Viewpoint_MenuFramerate") or source)
        end
    end
end

local function install()
    Patch.enabled = active() or false
    Patch.revision = Patch.revision + 1
    if Patch.installed or not Patch.enabled or not MainOptions or type(MainOptions.addCombo) ~= "function" then return end
    -- Viewpoint calls a captured base function for its extra row. Refresh the
    -- constructed controls after it returns instead of relying on that nested call.
    local previous = MainOptions.addCombo
    function MainOptions:addCombo(x, y, w, h, name, options, selected, target, onchange)
        local result = previous(self, x, y, w, h, name, options, selected, target, onchange)
        refreshMenu(self, true)
        return result
    end
    if type(MainOptions.addDisplayPanel) == "function" then
        local previousDisplay = MainOptions.addDisplayPanel
        function MainOptions:addDisplayPanel(...)
            local result = previousDisplay(self, ...)
            refreshMenu(self, true)
            return result
        end
    end
    local previousRender = MainOptions.prerender
    if type(previousRender) == "function" then
        function MainOptions:prerender(...)
            refreshMenu(self)
            return previousRender(self, ...)
        end
    end
    Patch.installed = true
end

Events.OnGameBoot.Add(install)
Events.OnMainMenuEnter.Add(install)
Events.OnGameStart.Add(install)

require "LaoYu_ViewpointKeysData"
local names = {}
for _, row in pairs(LaoYuViewpointKeyLabels or {}) do names[row.source] = row.key end
local hooked = false
local enabled = false
local lastData, lastChinese, lastEnabled

local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name() == "CN"
end

local function active()
    return getActivatedMods and getActivatedMods():contains("Viewpoint")
end

local function refreshLabels(force)
    if not (PZAPI and PZAPI.ModOptions) then return end
    local data = PZAPI.ModOptions.Data
    local cn = chinese()
    if not force and data == lastData and cn == lastChinese and enabled == lastEnabled then return end
    lastData, lastChinese, lastEnabled = data, cn, enabled
    for _, page in ipairs(data or {}) do
        if page.modOptionsID == "Viewpoint" then
            for _, option in ipairs(page.data or {}) do
                local row = LaoYuViewpointKeyLabels[option.id]
                local label = row and type(option.element) == "table" and option.element.txt
                if label and option.name == row.source then
                    -- ISLabel supports a separate display string; getName and the
                    -- key-capture lookup continue using the unmodified English name.
                    label.translation = enabled and cn and getText(row.key) or nil
                end
            end
        end
    end
end

local function install()
    -- Activated mods change at lifecycle events; avoid checking the list per frame.
    enabled = active() or false
    if hooked then refreshLabels(true); return end
    if not enabled or not MainOptions then return end
    local previousBuild = MainOptions.addModOptionsPanel
    if type(previousBuild) ~= "function" then return end
    function MainOptions:addModOptionsPanel(...)
        local result = previousBuild(self, ...)
        refreshLabels(true)
        return result
    end
    local previousRender = MainOptions.prerender
    if type(previousRender) == "function" then
        function MainOptions:prerender(...)
            refreshLabels()
            return previousRender(self, ...)
        end
    end
    if ISSetKeybindDialog and type(ISSetKeybindDialog.createChildren) == "function" then
        local previousChildren = ISSetKeybindDialog.createChildren
        function ISSetKeybindDialog:createChildren(...)
            local original = self.keybindName
            local key = self.isModBind and names[original]
            if key and enabled and chinese() then
                self.keybindName = getText(key)
                local ok, result = pcall(previousChildren, self, ...)
                self.keybindName = original
                if not ok then error(result) end
                return result
            end
            return previousChildren(self, ...)
        end
    end
    hooked = true
end

Events.OnGameBoot.Add(install)
Events.OnMainMenuEnter.Add(install)
Events.OnGameStart.Add(install)

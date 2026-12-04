require "OptionScreens/MainOptions"

AutoFullscreenWindow = AutoFullscreenWindow or {}

local CONFIG_FILE = "AutoFullscreenWindow.ini"
local OPTION_NAME = "autoFullscreenWindow"

local function readEnabled()
    local reader = getFileReader(CONFIG_FILE, true)
    if not reader then
        return false
    end

    local enabled = false
    while true do
        local line = reader:readLine()
        if line == nil then
            break
        end

        local key, value = string.match(line, "^%s*([^=]+)%s*=%s*(.-)%s*$")
        if key == "enabled" then
            enabled = value == "true"
        end
    end

    reader:close()
    return enabled
end

local function writeEnabled(enabled)
    local writer = getFileWriter(CONFIG_FILE, true, false)
    if not writer then
        return
    end

    writer:write("version=1\r\n")
    writer:write("enabled=" .. tostring(enabled) .. "\r\n")
    writer:close()
end

AutoFullscreenWindow.enabled = readEnabled()

if not AutoFullscreenWindow.patched then
    AutoFullscreenWindow.patched = true

    local originalAddCombo = MainOptions.addCombo
    local originalPrerender = MainOptions.prerender

    function MainOptions:addCombo(x, y, w, h, name, options, selected, target, onchange)
        local combo = originalAddCombo(self, x, y, w, h, name, options, selected, target, onchange)

        if name == getText("UI_optionscreen_resolution") and not self.autoFullscreenWindowControl then
            local buttonHeight = self.style and self.style.buttonHeight or h
            local tickBox = self:addYesNo(
                x,
                y,
                buttonHeight,
                buttonHeight,
                getText("UI_AutoFullscreenWindow_Name"))

            tickBox.tooltip = getText("UI_AutoFullscreenWindow_Tooltip")
            self.autoFullscreenWindowControl = tickBox

            local option = GameOption:new(OPTION_NAME, tickBox)
            function option.toUI(gameOption)
                AutoFullscreenWindow.enabled = readEnabled()
                gameOption.control:setSelected(1, AutoFullscreenWindow.enabled)
            end
            function option.storeCurrentValue(gameOption)
                gameOption.originalValue = AutoFullscreenWindow.enabled
            end
            function option.restoreOriginalValue(gameOption)
                if gameOption.originalValue ~= nil then
                    gameOption.control:setSelected(1, gameOption.originalValue)
                end
            end
            function option.apply(gameOption)
                AutoFullscreenWindow.enabled = gameOption.control:isSelected(1)
                writeEnabled(AutoFullscreenWindow.enabled)
            end

            self.gameOptions:add(option)
        end

        return combo
    end

    function MainOptions:prerender()
        originalPrerender(self)

        local tickBox = self.autoFullscreenWindowControl
        local displayMode = self.gameOptions and self.gameOptions:get("displayMode")
        if tickBox and displayMode and displayMode.control then
            local windowed = displayMode.control.selected == 3
            tickBox:disableOption("", not windowed)
        end
    end
end

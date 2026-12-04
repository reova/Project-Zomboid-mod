require "OptionScreens/SandboxOptions"
require "ISUI/ISButton"
require "ISUI/ISLabel"
require "ISUI/ISModalDialog"
require "ISUI/ISPanelJoypad"
require "ISUI/ISTextBox"
require "ISUI/ISTextEntryBox"
require "CustomSandboxSettingsShare/Codec"

CustomSandboxSettingsShare = CustomSandboxSettingsShare or {}

local Mod = CustomSandboxSettingsShare
local Codec = Mod.Codec
local UI_BORDER_SPACING = 10
local BUTTON_HGT = getTextManager():getFontHeight(UIFont.Small) + 6
local IMPORTED_PRESET_NAME = "CustomSandboxSettingsShare_Imported"
local EXPORT_FILENAME = "CustomSandboxSettingsShare.txt"

local function translatedError(code)
    local key = "UI_CSSS_Error_" .. tostring(code or "unknown")
    local translated = getText(key)
    if translated == key then return getText("UI_CSSS_Error_unknown") end
    return translated
end

local function showMessage(text)
    local screenW = getCore():getScreenWidth()
    local screenH = getCore():getScreenHeight()
    local width = math.min(620, screenW - 80)
    local height = 180
    local modal = ISModalDialog:new((screenW - width) / 2, (screenH - height) / 2,
        width, height, text, false, nil, nil)
    modal:initialise()
    modal:setAlwaysOnTop(true)
    modal:setCapture(true)
    modal:addToUIManager()
    return modal
end

local function saveExportString(text)
    local writer = nil
    local ok = pcall(function()
        writer = getFileWriter(EXPORT_FILENAME, true, false)
        if writer == nil then error("export_writer_unavailable") end
        writer:write(text)
        writer:close()
        writer = nil
    end)
    if writer ~= nil then pcall(function() writer:close() end) end
    return ok
end

Mod.ShareWindow = ISPanelJoypad:derive("CSSSShareWindow")

function Mod.ShareWindow:initialise()
    ISPanelJoypad.initialise(self)
    self:createChildren()
end

function Mod.ShareWindow:createChildren()
    local titleHeight = getTextManager():getFontHeight(UIFont.Medium)
    local label = ISLabel:new(UI_BORDER_SPACING, UI_BORDER_SPACING + titleHeight + 8,
        getTextManager():getFontHeight(UIFont.Small),
        getText("UI_CSSS_ExportSummary", tostring(self.optionCount)),
        1, 1, 1, 1, UIFont.Small, true)
    label:initialise()
    self:addChild(label)

    local manualHint = ISLabel:new(UI_BORDER_SPACING, label:getBottom() + 4,
        getTextManager():getFontHeight(UIFont.Small),
        getText("UI_CSSS_ManualCopy"),
        0.8, 0.9, 1, 1, UIFont.Small, true)
    manualHint:initialise()
    self:addChild(manualHint)

    local backupKey = self.fileSaved and "UI_CSSS_BackupSaved" or "UI_CSSS_BackupFailed"
    local backupLabel = ISLabel:new(UI_BORDER_SPACING, manualHint:getBottom() + 4,
        getTextManager():getFontHeight(UIFont.Small),
        getText(backupKey),
        self.fileSaved and 0.3 or 1, self.fileSaved and 1 or 0.75,
        self.fileSaved and 0.5 or 0.35, 1, UIFont.Small, true)
    backupLabel:initialise()
    self:addChild(backupLabel)

    local backupPath = ISLabel:new(UI_BORDER_SPACING, backupLabel:getBottom() + 2,
        getTextManager():getFontHeight(UIFont.Small),
        getText("UI_CSSS_BackupPath", EXPORT_FILENAME),
        self.fileSaved and 0.3 or 1, self.fileSaved and 1 or 0.75,
        self.fileSaved and 0.5 or 0.35, 1, UIFont.Small, true)
    backupPath:initialise()
    self:addChild(backupPath)

    local entryY = backupPath:getBottom() + UI_BORDER_SPACING
    local buttonY = self.height - UI_BORDER_SPACING - BUTTON_HGT
    self.entry = ISTextEntryBox:new(self.shareString, UI_BORDER_SPACING, entryY,
        self.width - UI_BORDER_SPACING * 2,
        buttonY - entryY - UI_BORDER_SPACING)
    self.entry.font = UIFont.Small
    self.entry:initialise()
    self.entry:instantiate()
    self.entry:setMultipleLine(true)
    self.entry:setMaxLines(512)
    self.entry:setMaxTextLength(Codec.MAX_INPUT_LENGTH)
    self.entry:setEditable(true)
    self.entry:setSelectable(true)
    self:addChild(self.entry)

    local selectText = getText("UI_CSSS_SelectAll")
    local closeText = getText("UI_btn_close")
    local selectWidth = math.max(100,
        getTextManager():MeasureStringX(UIFont.Small, selectText) + 30)
    local closeWidth = math.max(100, getTextManager():MeasureStringX(UIFont.Small, closeText) + 30)
    local totalWidth = selectWidth + closeWidth + UI_BORDER_SPACING
    local buttonX = (self.width - totalWidth) / 2

    self.selectButton = ISButton:new(buttonX, buttonY, selectWidth, BUTTON_HGT,
        selectText, self, self.onSelectAll)
    self.selectButton:initialise()
    self.selectButton:instantiate()
    self.selectButton:enableAcceptColor()
    self:addChild(self.selectButton)

    self.closeButton = ISButton:new(self.selectButton:getRight() + UI_BORDER_SPACING,
        buttonY, closeWidth, BUTTON_HGT, closeText, self, self.onClose)
    self.closeButton:initialise()
    self.closeButton:instantiate()
    self.closeButton:enableCancelColor()
    self:addChild(self.closeButton)

    self:insertNewLineOfButtons(self.selectButton, self.closeButton)

    -- Read-only UITextBox2 instances can be mouse-selected, but they do not
    -- reliably retain keyboard focus for Ctrl+A/C. Keep this temporary export
    -- field editable, focus it, and preselect everything without touching the
    -- system clipboard. The saved backup remains the canonical original.
    self.entry:focus()
    self.entry:selectAll()

    self.resolutionHandler = function(_, _, newWidth, newHeight)
        if self:isReallyVisible() then
            self:setX((newWidth - self.width) / 2)
            self:setY((newHeight - self.height) / 2)
        end
    end
    Events.OnResolutionChange.Add(self.resolutionHandler)
end

function Mod.ShareWindow:onSelectAll()
    self.entry:focus()
    self.entry:selectAll()
end

function Mod.ShareWindow:onClose()
    if self.entry and self.entry:isFocused() then self.entry:unfocus() end
    if self.resolutionHandler then
        Events.OnResolutionChange.Remove(self.resolutionHandler)
        self.resolutionHandler = nil
    end
    self:setVisible(false)
    self:removeFromUIManager()
    if Mod.shareWindow == self then Mod.shareWindow = nil end
end

function Mod.ShareWindow:prerender()
    self:drawRect(0, 0, self.width, self.height,
        self.backgroundColor.a, self.backgroundColor.r, self.backgroundColor.g, self.backgroundColor.b)
    self:drawRectBorder(0, 0, self.width, self.height,
        self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
    self:drawTextCentre(getText("UI_CSSS_ExportTitle"), self.width / 2,
        UI_BORDER_SPACING, 1, 1, 1, 1, UIFont.Medium)
end

function Mod.ShareWindow:onGainJoypadFocus(joypadData)
    ISPanelJoypad.onGainJoypadFocus(self, joypadData)
    self:setISButtonForA(self.selectButton)
    self:setISButtonForB(self.closeButton)
end

function Mod.ShareWindow:new(x, y, width, height, shareString, optionCount, fileSaved)
    local o = ISPanelJoypad:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.borderColor = { r = 1, g = 1, b = 1, a = 0.25 }
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.95 }
    o.shareString = shareString
    o.optionCount = optionCount
    o.fileSaved = fileSaved
    return o
end

function Mod.openExport(screen)
    local options = SandboxOptions.new()
    screen:settingsFromUI(options)
    local shareString, optionCountOrError = Codec.encodeOptions(options)
    if shareString == nil then
        showMessage(getText("UI_CSSS_ExportFailed") .. "\n" .. translatedError(optionCountOrError))
        return
    end

    local fileSaved = saveExportString(shareString)
    print(string.format("[CustomSandboxSettingsShare] exported=%d chars=%d backupSaved=%s",
        optionCountOrError, #shareString, tostring(fileSaved)))

    if Mod.shareWindow then Mod.shareWindow:onClose() end
    local screenW = getCore():getScreenWidth()
    local screenH = getCore():getScreenHeight()
    local width = math.min(900, screenW - 80)
    local height = math.min(520, screenH - 80)
    local window = Mod.ShareWindow:new((screenW - width) / 2, (screenH - height) / 2,
        width, height, shareString, optionCountOrError, fileSaved)
    window:initialise()
    window:instantiate()
    window:addToUIManager()
    window:bringToTop()
    window:setCapture(true)
    window.entry:focus()
    window.entry:selectAll()
    Mod.shareWindow = window
end

function Mod.setImportedPreset(screen, options)
    local index = screen.csssImportedPresetIndex
    local preset = index and screen.presets[index] or nil
    if preset == nil or preset.name ~= IMPORTED_PRESET_NAME then
        screen.presetList:addOption(getText("UI_CSSS_ImportedPreset"))
        preset = { name = IMPORTED_PRESET_NAME, options = options, userDefined = false }
        table.insert(screen.presets, preset)
        index = #screen.presets
        screen.csssImportedPresetIndex = index
    else
        preset.options = options
    end
    screen.presetList.selected = index
    screen:settingsToUI(options)
    screen:syncStartDay()
end

function Mod.onImportDialog(screen, button)
    if button.internal ~= "OK" then return end

    local options = SandboxOptions.new()
    screen:settingsFromUI(options)
    local result, importError = Codec.importIntoOptions(button.parent.entry:getText(), options)
    if result == nil then
        showMessage(getText("UI_CSSS_ImportFailed") .. "\n" .. translatedError(importError))
        return
    end

    Mod.setImportedPreset(screen, options)
    local skippedInvalid = result.invalid + result.typeMismatch
    showMessage(getText("UI_CSSS_ImportSuccess",
        tostring(result.applied), tostring(result.unknown), tostring(skippedInvalid)))
    print(string.format("[CustomSandboxSettingsShare] imported=%d unknown=%d invalid=%d typeMismatch=%d",
        result.applied, result.unknown, result.invalid, result.typeMismatch))
end

function Mod.openImport(screen)
    local screenW = getCore():getScreenWidth()
    local screenH = getCore():getScreenHeight()
    local width = math.min(760, screenW - 80)
    local height = math.min(420, screenH - 80)
    local modal = ISTextBox:new((screenW - width) / 2, (screenH - height) / 2,
        width, height, getText("UI_CSSS_ImportTitle"), "", screen, Mod.onImportDialog)
    modal:setMultipleLine(true)
    modal:setNumberOfLines(10)
    modal:setMaxLines(512)
    modal.maxChars = Codec.MAX_INPUT_LENGTH
    modal:initialise()
    modal.entry:setMaxTextLength(Codec.MAX_INPUT_LENGTH)
    modal:setAlwaysOnTop(true)
    modal:setCapture(true)
    modal:addToUIManager()
    modal:bringToTop()
end

function Mod.attachButtons(screen)
    if screen.csssExportButton or not screen.presetPanel then return end

    local panel = screen.presetPanel
    local advanced = screen.advancedCheckBox
    local startX = screen.deletePresetButton:getRight() + UI_BORDER_SPACING
    if screen.devPresetButton then startX = screen.devPresetButton:getRight() + UI_BORDER_SPACING end

    local exportText = getText("UI_CSSS_Export")
    local importText = getText("UI_CSSS_Import")
    local exportWidth = math.max(66, getTextManager():MeasureStringX(UIFont.Small, exportText) + 20)
    local importWidth = math.max(66, getTextManager():MeasureStringX(UIFont.Small, importText) + 20)

    screen.csssExportButton = ISButton:new(startX, 0, exportWidth, BUTTON_HGT,
        exportText, screen, screen.onOptionMouseDown)
    screen.csssExportButton.internal = "CSSS_EXPORT"
    screen.csssExportButton:initialise()
    screen.csssExportButton:instantiate()
    screen.csssExportButton:setFont(UIFont.Small)
    screen.csssExportButton:ignoreWidthChange()
    screen.csssExportButton:ignoreHeightChange()
    panel:addChild(screen.csssExportButton)

    screen.csssImportButton = ISButton:new(screen.csssExportButton:getRight() + UI_BORDER_SPACING,
        0, importWidth, BUTTON_HGT, importText, screen, screen.onOptionMouseDown)
    screen.csssImportButton.internal = "CSSS_IMPORT"
    screen.csssImportButton:initialise()
    screen.csssImportButton:instantiate()
    screen.csssImportButton:setFont(UIFont.Small)
    screen.csssImportButton:ignoreWidthChange()
    screen.csssImportButton:ignoreHeightChange()
    panel:addChild(screen.csssImportButton)

    advanced:setX(screen.csssImportButton:getRight() + UI_BORDER_SPACING)
    panel:setWidth(advanced:getRight() +
        getTextManager():MeasureStringX(UIFont.Small, getText("Sandbox_Advanced")))
    panel:setX(screen.width / 2 - panel:getWidth() / 2)
    panel:insertNewLineOfButtons(screen.csssExportButton, screen.csssImportButton)
end

if not Mod.patchedSandboxOptionsScreen then
    Mod.patchedSandboxOptionsScreen = true
    local originalCreate = SandboxOptionsScreen.create
    local originalOnOptionMouseDown = SandboxOptionsScreen.onOptionMouseDown

    function SandboxOptionsScreen:create(...)
        originalCreate(self, ...)
        Mod.attachButtons(self)
    end

    function SandboxOptionsScreen:onOptionMouseDown(button, ...)
        if button.internal == "CSSS_EXPORT" then
            Mod.openExport(self)
            return
        elseif button.internal == "CSSS_IMPORT" then
            Mod.openImport(self)
            return
        end
        return originalOnOptionMouseDown(self, button, ...)
    end
end

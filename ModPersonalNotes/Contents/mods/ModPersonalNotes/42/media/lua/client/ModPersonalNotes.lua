if isServer and isServer() then return end
require "OptionScreens/ModSelector/ModSelector"
require "OptionScreens/ModSelector/ModSelectorModel"
require "OptionScreens/ModSelector/ModInfoPanelDesc"
require "ISUI/ISTextEntryBox"
require "ISUI/ISButton"
require "ISUI/ISResizeWidget"
require "OptionScreens/ModSelector/ModInfoPanelInteractionParam"

local Store = require "ModPersonalNotes/Store"
ModPersonalNotes = ModPersonalNotes or { drafts = {} }
local Notes = ModPersonalNotes
Notes.Store = Store

local function text(key)
    return getText("UI_MPN_" .. key)
end

local function setStatus(panel, key)
    panel.mpnStatusKey = key
    panel.mpnStatus = text(key)
end

function Notes.refreshLanguage(panel)
    if not panel.mpnEntry then return end
    local editText = text("Edit")
    if panel.mpnEdit.title == editText then return end
    panel.mpnToggle:setTitle(text(panel.mpnShowNotes and "Original" or "Notes"))
    panel.mpnEdit:setTitle(editText)
    panel.mpnSave:setTitle(text("Save"))
    panel.mpnCancel:setTitle(text("Cancel"))
    panel.mpnEntry:setPlaceholderText(text("Empty"))
    if panel.mpnStatusKey then setStatus(panel, panel.mpnStatusKey) end
end

function Notes.layout(panel)
    if not panel.mpnEntry then return end
    local width = math.max(80, panel.width - 222)
    local fontHeight = getTextManager():getFontHeight(UIFont.Small)
    local height = fontHeight + 8
    local x, y = 11, 11
    for _, button in ipairs(panel.mpnButtons) do
        local bw = math.min(width, math.max(54, getTextManager():MeasureStringX(UIFont.Small, button.title) + 20))
        if x > 11 and x + bw > width + 11 then x, y = 11, y + height + 4 end
        button:setX(x)
        button:setY(y)
        button:setWidth(bw)
        button:setHeight(height)
        x = x + bw + 5
    end
    local top = y + height + 7
    panel.mpnMinimumHeight = math.max(222, top + fontHeight + 42)
    -- Reserve the actual font height and bottom padding for the status line.
    panel.mpnStatusY = panel.height - fontHeight - 11
    local contentHeight = math.max(24, panel.mpnStatusY - top - 7)
    for _, content in ipairs({panel.richText, panel.mpnEntry}) do
        content:setX(11)
        content:setY(top)
        content:setWidth(width)
        content:setHeight(contentHeight)
    end
    if panel.mpnLayoutWidth ~= width or panel.mpnLayoutTop ~= top then
        panel.mpnLayoutWidth, panel.mpnLayoutTop = width, top
        panel.richText:paginate()
    end
end

function Notes.reflow(owner, force)
    local viewport, desc = owner.mpnDetails, owner.descPanel
    if not viewport or not desc then return end
    owner.model = owner.parent and owner.parent.model or owner.model
    local key = table.concat({tostring(owner:getWidth()), tostring(owner:getHeight()),
        tostring(owner.mpnPreferredHeight), tostring(getTextManager():getFontHeight(UIFont.Small)),
        desc.mpnToggle.title, desc.mpnEdit.title}, "|")
    if not force and owner.mpnReflowKey == key then return end
    desc:setWidth(owner:getWidth())
    Notes.layout(desc)
    local barHeight = getTextManager():getFontHeight(UIFont.Small) + 8
    local top = owner.titlePanel:getBottom() - 1
    desc:setY(top)
    local minimum = desc.mpnMinimumHeight or 222
    local available = owner:getHeight() - top - barHeight
    local lowerMinimum = math.min(96, math.max(16, available - minimum))
    local maximum = math.max(minimum, available - lowerMinimum)
    local desired = owner.mpnPreferredHeight or 222
    local height = math.max(minimum, math.min(maximum, desired))
    desc:setWidth(owner:getWidth())
    desc:setHeight(height)
    Notes.layout(desc)
    owner.mpnDivider:setX(0)
    owner.mpnDivider:setY(desc:getBottom())
    owner.mpnDivider:setWidth(owner:getWidth())
    owner.mpnDivider:setHeight(barHeight)
    viewport:setY(owner.mpnDivider:getBottom())
    viewport:setWidth(owner:getWidth())
    viewport:setHeight(math.max(0, owner:getHeight() - viewport:getY()))
    local width = math.max(1, owner:getWidth() - viewport.vscroll:getWidth())
    local y = 0
    for _, child in ipairs(owner.mpnDetailRows) do
        if child == owner.incompatiblePanel then
            child:setHeight(child.mpnNaturalHeight or getTextManager():getFontHeight(UIFont.Small) + 6)
        end
        child:setX(0)
        child:setY(y)
        child:setWidth(width)
        if child.borderX then child.borderX = width / 4 end
        y = child:getBottom() - 1
    end
    viewport:setScrollHeight(math.max(0, y + 1))
    -- Growing/shrinking the viewport clamps any previously scrolled position.
    viewport:setYScroll(viewport:getYScroll())
    owner.mpnReflowKey = key
end

function Notes.attachResize(owner)
    if owner.mpnDetails or not owner.descPanel then return end
    local viewport = ISPanelJoypad:new(0, 0, owner:getWidth(), 100)
    viewport:initialise()
    viewport:instantiate()
    viewport:noBackground()
    viewport:setScrollChildren(true)
    viewport.javaObject:setRenderClippedChildren(false)
    viewport.prerender = function(self)
        self:setStencilRect(0, 0, self.width, self.height)
    end
    viewport:addScrollBars()
    viewport.onMouseWheel = function(self, delta)
        self:setYScroll(self:getYScroll() - delta * 40)
        return true
    end
    viewport.updateView = function(self, info) return owner:updateView(info) end
    -- The original thumbnail renderer stores its preview in its parent.
    viewport.thumbnailPanel = owner.thumbnailPanel
    viewport.render = function(self)
        local tex = self.thumbnailPreviewImage
        if tex then
            local y = self.thumbnailPanel:getBottom() + self:getYScroll() + 16
            local height = self.height - y - 10
            if height > 0 then
                local width = math.min(self:getScrollAreaWidth(), tex:getWidth() * height / tex:getHeight())
                self:drawTextureScaledAspect(tex, (self.width - width) / 2, y, width, height, 1, 1, 1, 1)
            end
        end
        self:clearStencilRect()
    end
    owner.mpnDetails = viewport
    owner:addChild(viewport)
    owner.mpnDetailRows = {owner.thumbnailPanel}
    for _, key in ipairs(owner.modInfoParams) do
        owner.mpnDetailRows[#owner.mpnDetailRows + 1] = owner[key]
    end
    owner.mpnDetailRows[#owner.mpnDetailRows + 1] = owner.dependenciesPanel
    owner.mpnDetailRows[#owner.mpnDetailRows + 1] = owner.incompatiblePanel
    for _, child in ipairs(owner.mpnDetailRows) do viewport:addChild(child) end
    -- The title, cover and description stay fixed; only details scroll.
    owner:removeScrollBars()
    owner.vscroll, owner.hscroll = nil, nil
    owner:setScrollChildren(false)
    owner:setYScroll(0)
    local divider = ISResizeWidget:new(0, 0, owner.width, 24, owner.descPanel, true)
    divider:initialise()
    divider:instantiate()
    divider:setAnchorLeft(true)
    divider:setAnchorRight(false)
    divider:setAnchorTop(true)
    divider:setAnchorBottom(false)
    divider.resizeFunction = function(target, width, height)
        owner.mpnPreferredHeight = height
        Notes.reflow(owner)
    end
    divider.render = function(self)
        local alpha = (self.mouseOver or self.resizing) and 0.35 or 0.15
        self:drawRect(0, 0, self.width, self.height, alpha, 0.7, 0.7, 0.7)
        self:drawTextCentre(text("Resize"), self.width / 2, 4, 0.7, 0.7, 0.7, 1, UIFont.Small)
    end
    owner.mpnDivider = divider
    owner.descPanel.minimumWidth = 0
    owner.descPanel.minimumHeight = 222
    owner:addChild(divider)
    Notes.reflow(owner)
end

function Notes.remember(panel)
    if panel.mpnId and panel.mpnEditing then
        Notes.drafts[panel.mpnId] = panel.mpnEntry:getInternalText()
    end
end

function Notes.show(panel)
    local id = panel.mpnId
    if not id then return end
    local saved, readError = Store.get(id)
    local draft = Notes.drafts[id]
    panel.mpnEditing = draft ~= nil
    panel.mpnEntry:setText(draft or saved)
    panel.mpnEntry:setEditable(panel.mpnEditing)
    panel.mpnEntry:setVisible(panel.mpnShowNotes)
    if not panel.mpnShowNotes then panel.mpnEntry:unfocus() end
    panel.richText:setVisible(not panel.mpnShowNotes)
    panel.mpnToggle:setTitle(text(panel.mpnShowNotes and "Original" or "Notes"))
    panel.mpnEdit:setEnable(panel.mpnShowNotes and not panel.mpnEditing)
    panel.mpnSave:setEnable(panel.mpnShowNotes and panel.mpnEditing)
    panel.mpnCancel:setEnable(panel.mpnShowNotes and panel.mpnEditing)
    setStatus(panel, readError and "ReadError" or (panel.mpnEditing and "Draft" or "Hint"))
    Notes.refreshLanguage(panel)
    Notes.layout(panel)
end

function Notes.onButton(panel, button)
    if not panel.mpnId then return end
    local id = panel.mpnId
    Notes.remember(panel)
    if button.internal == "toggle" then
        panel.mpnShowNotes = not panel.mpnShowNotes
    elseif button.internal == "edit" then
        Notes.drafts[id] = Store.get(id)
    elseif button.internal == "cancel" then
        Notes.drafts[id] = nil
        panel.mpnEntry:unfocus()
    elseif button.internal == "save" then
        local ok = Store.save(id, panel.mpnEntry:getInternalText())
        if not ok then setStatus(panel, "SaveError"); return end
        Notes.drafts[id] = nil
        panel.mpnEntry:unfocus()
        Notes.show(panel)
        setStatus(panel, "Saved")
        -- Refresh the same list, allowing ModFolders to rebuild its rows.
        local selector = ModSelector.instance
        if selector and selector.modListPanel then selector.modListPanel:updateView() end
        return
    end
    Notes.show(panel)
    if button.internal == "edit" then panel.mpnEntry:focus() end
end

function Notes.create(panel)
    if panel.mpnEntry then return end
    panel.mpnShowNotes = panel.mpnShowNotes == true
    panel.mpnButtons = {}
    for _, spec in ipairs({{"Toggle", "Notes", "toggle"}, {"Edit", "Edit", "edit"},
            {"Save", "Save", "save"}, {"Cancel", "Cancel", "cancel"}}) do
        local button = ISButton:new(11, 11, 60, 26, text(spec[2]), panel, Notes.onButton)
        button.internal = spec[3]
        button:initialise()
        button:instantiate()
        panel:addChild(button)
        panel["mpn" .. spec[1]] = button
        panel.mpnButtons[#panel.mpnButtons + 1] = button
    end
    local entry = ISTextEntryBox:new("", 11, 45, 100, 120)
    entry:initialise()
    entry:instantiate()
    entry:setMultipleLine(true)
    entry:setMaxLines(Store.MAX_LENGTH + 1)
    entry:setMaxTextLength(Store.MAX_LENGTH)
    entry:setSelectable(true)
    entry:setEditable(false)
    entry:setVisible(false)
    entry:setPlaceholderText(text("Empty"))
    entry.onTextChange = function()
        Notes.remember(panel)
        if panel.mpnEditing then setStatus(panel, "Draft") end
    end
    panel.mpnEntry = entry
    panel:addChild(entry)
    Notes.layout(panel)
end

function Notes.installUI()
    local desc = ModInfoPanel and ModInfoPanel.Desc
    if not desc or desc.mpnInstalled then return end
    desc.mpnInstalled = true
    local createInfo = ModInfoPanel.createChildren
    if createInfo then
        local updateInfo = ModInfoPanel.updateView
        ModInfoPanel.updateView = function(self, ...)
            -- The selector finishes parenting the panel and adding its original
            -- scrollbar before the first selection; reparent details only then.
            Notes.attachResize(self)
            self.model = self.parent and self.parent.model or self.model
            local result = updateInfo(self, ...)
            Notes.reflow(self, true)
            self.mpnDetails:setYScroll(0)
            return result
        end
        local recalcInfo = ModInfoPanel.recalcSize
        ModInfoPanel.recalcSize = function(self, ...)
            recalcInfo(self, ...)
            Notes.reflow(self, true)
        end
        local prerenderInfo = ModInfoPanel.prerender
        ModInfoPanel.prerender = function(self, ...)
            Notes.reflow(self)
            return prerenderInfo(self, ...)
        end
        local interaction = ModInfoPanel.InteractionParam
        local setInteraction = interaction.setModInfo
        interaction.setModInfo = function(self, ...)
            local result = setInteraction(self, ...)
            self.mpnNaturalHeight = self:getHeight()
            return result
        end
    end
    local onKeyRelease = ModSelector.onKeyRelease
    if onKeyRelease then
        ModSelector.onKeyRelease = function(self, key, ...)
            local panel = self.modInfoPanel and self.modInfoPanel.descPanel
            if panel and panel.mpnEditing and panel.mpnShowNotes and panel.mpnEntry:isFocused() then
                if key == Keyboard.KEY_ESCAPE then Notes.onButton(panel, panel.mpnCancel) end
                return
            end
            return onKeyRelease(self, key, ...)
        end
    end
    local create = desc.createChildren
    desc.createChildren = function(self, ...)
        create(self, ...)
        Notes.create(self)
    end
    local setInfo = desc.setModInfo
    desc.setModInfo = function(self, info, ...)
        Notes.remember(self)
        setInfo(self, info, ...)
        Notes.create(self)
        self.mpnId = info:getId()
        self.mpnEntry:unfocus()
        Notes.show(self)
        self.richText:setYScroll(0)
        self.mpnEntry:setYScroll(0)
    end
    local render = desc.render
    desc.render = function(self, ...)
        render(self, ...)
        Notes.refreshLanguage(self)
        Notes.layout(self)
        if self.mpnStatus then
            self:drawText(self.mpnStatus, 11, self.mpnStatusY, 0.7, 0.7, 0.7, 1, UIFont.Small)
        end
    end
end

function Notes.installSearch()
    local model = ModSelector and ModSelector.Model
    if not model or not model.filterMods or model.filterMods == Notes.searchWrapper then return end
    local original = model.filterMods
    local wrapper = function(self, category, searchWord, favoriteMode, onlyEnabled, ...)
        if not searchWord or searchWord == "" then
            return original(self, category, searchWord or "", favoriteMode, onlyEnabled, ...)
        end
        -- Let earlier extensions choose candidates with every non-search filter.
        -- Literal matching also permits Lua pattern characters in notes/queries.
        original(self, category, "", favoriteMode, onlyEnabled, ...)
        local result, query = {}, string.lower(searchWord)
        for _, data in ipairs(self.currentMods) do
            local info = data.modInfo
            if info and (Store.contains(info:getName(), query)
                    or Store.contains(info:getId(), query)
                    or Store.contains(tostring(info:getWorkshopID()), query)
                    or Store.contains(data.name, query)
                    or Store.contains(Store.get(info:getId()), query)) then
                result[#result + 1] = data
            end
        end
        for i = #self.currentMods, 1, -1 do self.currentMods[i] = nil end
        for i, data in ipairs(result) do self.currentMods[i] = data end
    end
    Notes.searchWrapper = wrapper
    model.filterMods = wrapper
end

local function install()
    Notes.installUI()
    Notes.installSearch()
end

install()
-- Client load order varies with enabled UI extensions. Re-wrap only when
-- another extension replaces the search method; normal ticks do no work.
Events.OnMainMenuEnter.Add(install)
Events.OnFETick.Add(install)

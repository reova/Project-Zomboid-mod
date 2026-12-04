require "ISUI/ISPanel"
require "ISUI/ISButton"
require "FIA/Regions"
require "FIA/Selection"
require "FIA/Layout"
local FIA = ForceIndoorArea
FIA.panels = FIA.panels or {}
FIAManager = ISPanel:derive("FIAManager")

function FIA.refreshOverlay()
    if FIA.Native and FIA.Native.renderOverlay then FIA.Native.renderOverlay() end
end

-- Update through the Lua bridge as well as the native renderer hook. This
-- keeps markers submitted when a renderer takes a different drawing path.
Events.OnPreUIDraw.Add(FIA.refreshOverlay)
Events.OnRenderTick.Add(FIA.refreshOverlay)

function FIA.stopEditing(playerNum)
    local drag = getCell():getDrag(playerNum)
    if drag and drag.fiaTool then getCell():setDrag(nil, playerNum) end
    local panel = FIA.panels[playerNum]
    if panel then panel.mode = nil end
end

function FIA.editingStopped(playerNum)
    local panel = FIA.panels[playerNum]
    if panel then panel.mode = nil end
end

function FIAManager:createChildren()
    ISPanel.createChildren(self)
    local function button(x, y, w, text, callback)
        local b = ISButton:new(x, y, w, self.buttonHeight, getText(text), self, callback)
        b:initialise()
        self:addChild(b)
        return b
    end
    self.closeButton = button(self.width - self.layout.closeWidth - 6, 5, self.layout.closeWidth, "IGUI_FIA_Close", FIAManager.close)
    self.showButton = button(12, self.buttonsY, self.width - 24, "IGUI_FIA_HideAreas", FIAManager.toggleAreas)
    local deleteWidth = self.layout.stacked and self.width - 24 or (self.width - 32) / 2
    self.areaButton = button(12, self.buttonsY + self.buttonHeight + 8, deleteWidth,
        "IGUI_FIA_DeleteArea", FIAManager.deleteArea)
    self.tileButton = button(self.layout.stacked and 12 or 20 + deleteWidth,
        self.buttonsY + (self.buttonHeight + 8) * (self.layout.stacked and 2 or 1), deleteWidth,
        "IGUI_FIA_EraseTiles", FIAManager.eraseTiles)
    self.stopButton = button(12, self.buttonsY + (self.buttonHeight + 8) * (self.layout.stacked and 3 or 2), self.width - 24,
        "IGUI_FIA_StopEditing", FIAManager.stopEditing)
end

function FIAManager:applyLayout(layout)
    self.layout = layout
    self.lineHeight, self.buttonHeight, self.infoY, self.buttonsY = layout.lineHeight, layout.buttonHeight, layout.infoY, layout.buttonsY
    self.textScroll = 0
    self:setWidth(layout.width)
    self:setHeight(layout.height)
    if self.showButton then
        local function place(button, x, y, width)
            button:setX(x); button:setY(y); button:setWidth(width); button:setHeight(layout.buttonHeight)
        end
        place(self.closeButton, self.width - layout.closeWidth - 6, 5, layout.closeWidth)
        place(self.showButton, 12, self.buttonsY, self.width - 24)
        local width = layout.stacked and self.width - 24 or (self.width - 32) / 2
        local step = self.buttonHeight + 8
        place(self.areaButton, 12, self.buttonsY + step, width)
        place(self.tileButton, layout.stacked and 12 or 20 + width, self.buttonsY + step * (layout.stacked and 2 or 1), width)
        place(self.stopButton, 12, self.buttonsY + step * (layout.stacked and 3 or 2), self.width - 24)
        self.closeButton:setTitle(getText("IGUI_FIA_Close"))
        self.areaButton:setTitle(getText("IGUI_FIA_DeleteArea"))
        self.tileButton:setTitle(getText("IGUI_FIA_EraseTiles"))
        self.stopButton:setTitle(getText("IGUI_FIA_StopEditing"))
    end
    local left, top = getPlayerScreenLeft(self.playerNum), getPlayerScreenTop(self.playerNum)
    local maxX = left + getPlayerScreenWidth(self.playerNum) - self.width - 12
    local maxY = top + getPlayerScreenHeight(self.playerNum) - self.height - 12
    if self.x > maxX then self:setX(maxX) end
    if self.y > maxY then self:setY(maxY) end
    if self.x < left then self:setX(left) end
    if self.y < top then self:setY(top) end
end

function FIAManager:onMouseWheel(delta)
    if not self.maxTextScroll or self.maxTextScroll == 0 then return false end
    self.textScroll = math.floor(self.textScroll - delta * 3)
    if self.textScroll < 0 then self.textScroll = 0 end
    if self.textScroll > self.maxTextScroll then self.textScroll = self.maxTextScroll end
    return true
end

function FIAManager:toggleAreas()
    self.showAreas = not self.showAreas
    FIA.Native.setHighlightsVisible(self.playerNum, self.showAreas)
    FIA.refreshOverlay()
    if not self.showAreas then FIA.stopEditing(self.playerNum) end
end

function FIAManager:setMode(mode)
    local cursor = FIA.newSelection(self.playerNum, mode)
    if not cursor then FIA.notify(self.playerNum, "CursorUnavailable"); return end
    self.showAreas = true
    FIA.Native.setHighlightsVisible(self.playerNum, true)
    FIA.refreshOverlay()
    getCell():setDrag(cursor, self.playerNum)
    self.mode = mode
end

function FIAManager:deleteArea() self:setMode("area") end
function FIAManager:eraseTiles() self:setMode("tile") end
function FIAManager:stopEditing() FIA.stopEditing(self.playerNum) end

function FIAManager:close()
    FIA.stopEditing(self.playerNum)
    self.showAreas = false
    FIA.Native.setHighlightsVisible(self.playerNum, false)
    FIA.refreshOverlay()
    self:setVisible(false)
    self:removeFromUIManager()
    FIA.panels[self.playerNum] = nil
end

function FIAManager:render()
    ISPanel.render(self)
    FIA.refreshOverlay()
    local player = getSpecificPlayer(self.playerNum)
    if not player then self:close(); return end
    local visible = FIA.nearby(self.playerNum)
    local tm = getTextManager()
    if self.layout.title ~= getText("IGUI_FIA_ManagerTitle") or self.layout.small ~= tm:getFontHeight(UIFont.Small)
            or self.layout.medium ~= tm:getFontHeight(UIFont.Medium)
            or self.layout.viewWidth ~= getPlayerScreenWidth(self.playerNum)
            or self.layout.viewHeight ~= getPlayerScreenHeight(self.playerNum) then
        self:applyLayout(FIA.managerLayout(self.playerNum))
    end
    for index, text in ipairs(self.layout.titleLines) do
        self:drawText(text, 12, 9 + (index - 1) * (self.layout.medium + 2), 1, 1, 1, 1, UIFont.Medium)
    end
    local rows = {}
    local function append(lines, r, g, b)
        for _, text in ipairs(lines) do rows[#rows + 1] = {text=text,r=r,g=g,b=b} end
    end
    append(FIA.wrapText(getText("IGUI_FIA_Nearby") .. " " .. #visible .. "   |   "
        .. getText("IGUI_FIA_Floor") .. " " .. math.floor(player:getZ()), UIFont.Small, self.width - 24), 0.8, 0.9, 0.8)
    for _, key in ipairs({"OnlyManual", "ClickToDelete", "CancelEditing"}) do append(self.layout.bodies[key], 0.8, 0.8, 0.8) end
    local status = self.mode == "area" and "AreaMode" or (self.mode == "tile" and "TileMode" or "ViewMode")
    append(self.layout.statuses[status], 1, 0.7, 0.5)
    self.maxTextScroll = #rows - self.layout.visibleRows
    if self.maxTextScroll < 0 then self.maxTextScroll = 0 end
    if self.textScroll > self.maxTextScroll then self.textScroll = self.maxTextScroll end
    for index = 1, self.layout.visibleRows do
        local row = rows[index + self.textScroll]
        if row then self:drawText(row.text, 12, self.infoY + (index - 1) * self.lineHeight, row.r, row.g, row.b, 1, UIFont.Small) end
    end
    self.showButton:setTitle(getText(self.showAreas and "IGUI_FIA_HideAreas" or "IGUI_FIA_ShowAreas"))
    local enabled = self.showAreas and #visible > 0 and FIA.loaded and FIA.available()
    self.areaButton:setEnable(enabled)
    self.tileButton:setEnable(enabled)
    self.stopButton:setEnable(self.mode ~= nil)
end

function FIAManager:new(playerNum)
    local layout = FIA.managerLayout(playerNum)
    local o = ISPanel.new(self, getPlayerScreenLeft(playerNum) + 24, getPlayerScreenTop(playerNum) + 110, layout.width, layout.height)
    o.playerNum = playerNum
    o:applyLayout(layout)
    o.showAreas = true
    o.moveWithMouse = true
    o.backgroundColor = {r=0.07, g=0.08, b=0.07, a=0.95}
    return o
end

function FIA.openManager(playerNum)
    FIA.recover()
    local panel = FIA.panels[playerNum]
    if not panel then
        panel = FIAManager:new(playerNum)
        FIA.panels[playerNum] = panel
        panel:initialise()
        panel:addToUIManager()
    end
    panel.showAreas = true
    FIA.Native.setHighlightsVisible(playerNum, true)
    FIA.refreshOverlay()
    panel:setVisible(true)
    panel:bringToTop()
    return panel
end

Events.OnGameStart.Add(function()
    for _, panel in pairs(FIA.panels) do panel:close() end
    FIA.panels = {}
end)

require "FIA/State"
require "FIA/Regions"
local FIA = ForceIndoorArea
local function overManager(playerNum)
    local panel = FIA.panels and FIA.panels[playerNum]
    return panel and panel:isMouseOver() or false
end

-- B42 loads client scripts before its server-side building classes.
local function selectionClass()
    if FIASelection then return FIASelection end
    if not ISBuildingObject then require "BuildingObjects/ISBuildingObject" end
    if not ISBuildingObject then return nil end
    FIASelection = ISBuildingObject:derive("FIASelection")

    function FIASelection:pickSquare(screenX, screenY)
        local x = math.floor(screenToIsoX(self.player, screenX, screenY, self.level))
        local y = math.floor(screenToIsoY(self.player, screenX, screenY, self.level))
        return getCell():getGridSquare(x, y, self.level), x, y, self.level
    end

    function FIASelection:bounds(x, y)
        local _, ex, ey = self:pickSquare(getMouseX(), getMouseY())
        if x > ex then x, ex = ex, x end
        if y > ey then y, ey = ey, y end
        return x, y, ex, ey
    end

    function FIASelection:isValid(square)
        if overManager(self.player) then return false end
        if not square or square:getZ() ~= self.level then return false end
        if math.floor(self.character:getZ()) ~= self.level then return false end
        if self.mode ~= "add" then
            local _, x, y = self:pickSquare(getMouseX(), getMouseY())
            return FIA.manualAt(x, y, self.level) ~= nil
        end
        local x1, y1, x2, y2 = self:bounds(square:getX(), square:getY())
        local w, h = x2 - x1 + 1, y2 - y1 + 1
        return w <= 128 and h <= 128 and w * h <= 4096
    end

    function FIASelection:render(x, y, z, square)
        if math.floor(self.character:getZ()) ~= self.level then
            getCell():setDrag(nil, self.player)
            return
        end
        if overManager(self.player) then return end
        if self.mode ~= "add" then
            local _, px, py = self:pickSquare(getMouseX(), getMouseY())
            local _, record = FIA.manualAt(px, py, self.level)
            if record and self.mode == "area" then
                FIA.highlight(self.player, record.parts, 1, 0.15, 0.15, 0.6)
            else
                addAreaHighlightForPlayer(self.player, px, py, px + 1, py + 1, self.level,
                    1, record and 0.15 or 0.6, record and 0.15 or 0.6, 0.6)
            end
            return
        end
        local x1, y1, x2, y2 = self:bounds(x, y)
        local valid = self:isValid(square)
        addAreaHighlightForPlayer(self.player, x1, y1, x2 + 1, y2 + 1, self.level,
            valid and 0.15 or 1, valid and 0.85 or 0.15, 0.25, 0.45)
    end

    function FIASelection:create(x, y, z)
        if overManager(self.player) or not FIA.loaded or not FIA.available() then return end
        if math.floor(self.character:getZ()) ~= self.level then return end
        if self.mode == "add" then
            local x1, y1, x2, y2 = self:bounds(x, y)
            FIA.notify(self.player, FIA.add(x1, y1, x2, y2, self.level) and "Added" or "Error")
            getCell():setDrag(nil, self.player)
            return
        end
        local _, px, py = self:pickSquare(getMouseX(), getMouseY())
        local index = FIA.manualAt(px, py, self.level)
        if index then
            local ok
            if self.mode == "area" then ok = FIA.remove(index)
            else ok = FIA.erase(px, py, self.level) end
            FIA.notify(self.player, ok and (self.mode == "area" and "Removed" or "Erased") or "Error")
        end
        self:reinit()
    end

    function FIASelection:deactivate()
        if FIA.editingStopped then FIA.editingStopped(self.player) end
    end

    function FIASelection:new(playerNum, mode)
        local o = ISBuildingObject.new(self)
        o.player = playerNum
        o.character = getSpecificPlayer(playerNum)
        o.level = math.floor(o.character:getZ())
        o.mode = mode or "add"
        o.fiaTool = true
        o.skipBuildAction, o.skipWalk2, o.noNeedHammer = true, true, true
        o.dragNilAfterPlace = false
        return o
    end

    function FIASelection:getLBPrompt() return nil end
    function FIASelection:getRBPrompt() return nil end
    function FIASelection:getAPrompt()
        return getText(self.mode == "add" and "IGUI_FIA_Select"
            or (self.mode == "area" and "IGUI_FIA_DeleteArea" or "IGUI_FIA_EraseTiles"))
    end
    return FIASelection
end

function FIA.newSelection(playerNum, mode)
    local class = selectionClass()
    if not class then
        print("[ForceIndoorArea] ISBuildingObject unavailable when starting selection")
        return nil
    end
    return class:new(playerNum, mode)
end

return FIA

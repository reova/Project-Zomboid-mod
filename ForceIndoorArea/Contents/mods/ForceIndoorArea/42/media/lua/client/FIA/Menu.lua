require "FIA/State"
require "FIA/Selection"
require "ISUI/ISToolTip"

local FIA = ForceIndoorArea

function FIA.notify(playerNum, key)
    local text = getText("IGUI_FIA_" .. key)
    if key == "Error" and FIA.Native then
        text = getTextOrNull("IGUI_FIA_Error_" .. FIA.Native.getError()) or text
    end
    HaloTextHelper.addText(getSpecificPlayer(playerNum), text)
end

local function start(playerNum)
    local cursor = FIA.newSelection(playerNum)
    if not cursor then
        FIA.notify(playerNum, "CursorUnavailable")
        return
    end
    getCell():setDrag(cursor, playerNum)
    FIA.notify(playerNum, "Instructions")
end

local function remove(playerNum, index)
    FIA.notify(playerNum, FIA.remove(index) and "Removed" or "Error")
end

local function manage(playerNum)
    require "FIA/Manager"
    FIA.openManager(playerNum)
end

function FIA.context(playerNum, context, worldobjects, test)
    if test then return ISWorldObjectContextMenu.setTest() end
    local root = context:addOption(getText("IGUI_FIA_Title"))
    local menu = ISContextMenu:getNew(context)
    context:addSubMenu(root, menu)
    local option = menu:addOption(getText("IGUI_FIA_Select"), playerNum, start)
    local tooltip = ISToolTip:new()
    tooltip:initialise()
    tooltip.description = getText("IGUI_FIA_Instructions") .. " <LINE> " .. getText("IGUI_FIA_Limits")
    option.toolTip = tooltip
    if not FIA.available() or not FIA.loaded then
        option.notAvailable = true
        tooltip.description = getText((isClient() or isServer()) and "IGUI_FIA_SinglePlayer" or "IGUI_FIA_Bridge")
        return
    end
    menu:addOption(getText("IGUI_FIA_Manage"), playerNum, manage)
    local count = FIA.Native.getCount()
    if count == 0 then return end
    local square
    for _, object in ipairs(worldobjects) do
        if object.getSquare and object:getSquare() then square = object:getSquare(); break end
    end
    if square then
        local index = FIA.Native.findAt(square:getX(), square:getY(), square:getZ())
        if index > 0 then menu:addOption(getText("IGUI_FIA_RemoveHere"), playerNum, remove, index) end
    end
    menu:addOption(getText("IGUI_FIA_UndoLast"), playerNum, remove, count)
end

Events.OnFillWorldObjectContextMenu.Add(FIA.context)
print("[ForceIndoorArea] Context menu registered")

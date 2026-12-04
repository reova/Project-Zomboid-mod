-- Compatibility for the installed DebugMenu's old SP item-transfer calls.
-- Only the carrier's local single-player debug actions are adapted.
VCDDebugMenuCompat={}
local C=VCDDebugMenuCompat
local function eligible(player,part)
    return not isClient() and not isServer() and part and part:getVehicle():getScriptName()=='Base.VCD_Carrier'
        and QNW_DMUtil and QNW_DMUtil.isAdmin(player,true)
end
local function refresh(player,vehicle,part)
    vehicle:updateTotalMass();vehicle:transmitPartItem(part)
    if part:getWindow() then vehicle:transmitPartWindow(part) end
    if VCDCabin then VCDCabin.update(vehicle,0) end
    local ui=getPlayerMechanicsUI and getPlayerMechanicsUI(player:getPlayerNum())
    if ui and ui.vehicle==vehicle then ui:initParts() end
end
function C.install()
    if C.installed or not QNW_DMVehicle or not QNW_DMVehicle.uninstallPart or not QNW_DMVehicle.install then return end
    local uninstall=QNW_DMVehicle.uninstallPart
    local install=QNW_DMVehicle.install
    QNW_DMVehicle.uninstallPart=function(player,part)
        if not eligible(player,part) then return uninstall(player,part) end
        local item=part:getInventoryItem()
        if not item then return end
        local vehicle=part:getVehicle();local amount=part:getContainerContentAmount()
        item:setItemCapacity(amount)
        part:setInventoryItem(nil)
        local tab=part:getTable('uninstall')
        if tab and tab.complete then VehicleUtils.callLua(tab.complete,vehicle,part,item) end
        player:getInventory():AddItem(item)
        refresh(player,vehicle,part)
    end
    QNW_DMVehicle.install=function(player,part,itemType)
        if not eligible(player,part) then return install(player,part,itemType) end
        if part:getInventoryItem() then return end
        local item=instanceItem(itemType)
        if not item then return end
        local vehicle=part:getVehicle();part:setInventoryItem(item,10)
        local tab=part:getTable('install')
        if tab and tab.complete then VehicleUtils.callLua(tab.complete,vehicle,part) end
        if item.getMaxCapacity and part.setContainerContentAmount then part:setContainerContentAmount(item:getMaxCapacity()) end
        refresh(player,vehicle,part)
    end
    C.installed=true
end
Events.OnGameStart.Add(C.install)

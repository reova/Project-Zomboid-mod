require 'Vehicles/ISUI/ISVehicleMenu'
VCDRadial={}
function VCDRadial.isNearby(player,v)
    if not player or not v or not v.getScriptName or v:getScriptName()~='Base.VCD_Carrier' then return false end
    if v:isRemovedFromWorld() or not v:getSquare() then return false end
    local dx,dy=player:getX()-v:getX(),player:getY()-v:getY()
    return player:getZ()==v:getZ() and dx*dx+dy*dy<=81
end
function VCDRadial.nearCarrier(player,preferred)
    if VCDRadial.isNearby(player,preferred) then return preferred end
    local best,distance=nil,82
    local cell=getCell()
    if not cell then return nil end
    local it=cell:getVehicles():iterator()
    while it:hasNext() do
        local v=it:next()
        if VCDRadial.isNearby(player,v) then
            local d=(player:getX()-v:getX())^2+(player:getY()-v:getY())^2
            if d<distance then best,distance=v,d end
        end
    end
    return best
end
function VCDRadial.install()
    if VCDRadial.installed or not ISVehicleMenu then return end
    local fill=ISVehicleMenu.FillPartMenu
    local target=ISVehicleMenu.getVehicleToInteractWith
    if not fill or not target then return end
    -- Populate the native outside menu without changing its toggle behavior.
    ISVehicleMenu.FillPartMenu=function(index,context,radial,vehicle)
        fill(index,context,radial,vehicle)
        local player=getSpecificPlayer(index)
        local carrier=player and not player:getVehicle() and VCDRadial.nearCarrier(player,vehicle)
        if radial and carrier then
            radial:addSlice(getText('UI_VCD_ControlPanel'),getTexture('media/ui/vehicles/vehicle_repair.png'),
                function() VCD.showControls(player,carrier) end)
        end
    end
    ISVehicleMenu.getVehicleToInteractWith=function(player)
        local found=target(player)
        if not found and not player:getVehicle() then return VCDRadial.nearCarrier(player) end
        return found
    end
    VCDRadial.installed=true
end

require 'Vehicles/ISUI/ISVehicleMechanics'
VCDMechanicsLifetime={}
local L=VCDMechanicsLifetime
local function isCarrier(v)
    return v and v:getScriptName()=='Base.VCD_Carrier'
end
local function loaded(v)
    if v:isRemovedFromWorld() or not v:getSquare() then return false end
    local cell=getCell()
    return cell and cell:getVehicles():contains(v)
end
local function nearby(player,v)
    local point=v:getLocalPos(player:getX(),player:getY(),player:getZ(),Vector3f.new())
    local script=v:getScript();local size=script:getExtents();local center=script:getCenterOfMassOffset()
    local dx=math.abs(point:x()-center:x())-size:x()/2
    local dz=math.abs(point:z()-center:z())-size:z()/2
    if dx<0 then dx=0 end
    if dz<0 then dz=0 end
    return dx*dx+dz*dz<=2.25
end
function L.install()
    if not ISVehicleMechanics or not ISVehicleMechanics.update or ISVehicleMechanics.update==L.updateHook then return end
    local original=ISVehicleMechanics.update
    L.updateHook=function(ui)
        local v=ui.vehicle
        if not isCarrier(v) then return original(ui) end
        -- The loaded vehicle set is authoritative when the tile list is stale.
        if not ui.chr or ui.chr:isDead() or not loaded(v) or not nearby(ui.chr,v) then
            ui:close()
        else
            ui:recalculGeneralCondition()
        end
    end
    ISVehicleMechanics.update=L.updateHook
end
L.install()

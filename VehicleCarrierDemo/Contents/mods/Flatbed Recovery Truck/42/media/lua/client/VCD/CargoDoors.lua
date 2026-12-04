require 'Vehicles/TimedActions/ISUnlockVehicleDoor'
require 'Vehicles/TimedActions/ISOpenVehicleDoor'
require 'Vehicles/TimedActions/ISCloseVehicleDoor'
VCDCargoDoors={}
local C=VCDCargoDoors
local function passengerDoor(v,seat)
    if not v or (v.getScriptName and v:getScriptName()=='Base.VCD_Carrier') or not v.getPassengerDoor then return nil end
    local part=v:getPassengerDoor(seat)
    return part and part:getInventoryItem() and part:getDoor() and part or nil
end
function C.open(player,v,seat)
    local part=passengerDoor(v,seat)
    if part and not part:getDoor():isOpen() then
        if part:getDoor():isLocked() then ISTimedActionQueue.add(ISUnlockVehicleDoor:new(player,part)) end
        ISTimedActionQueue.add(ISOpenVehicleDoor:new(player,v,part))
    end
end
function C.close(player,v,seat)
    local part=passengerDoor(v,seat)
    if part then ISTimedActionQueue.add(ISCloseVehicleDoor:new(player,v,part)) end
end
function C.beginEntry(action)
    local animations=DAMN and DAMN.EnterAnimations
    if animations and type(animations.onEnterVehicleStart)=='function' then
        -- Use the installed library's setup without its early seat reservation.
        animations:onEnterVehicleStart(action,function()end)
        action.cargoAnimationSetup=true
    end
end
function C.cancelEntry(action)
    local animations=DAMN and DAMN.EnterAnimations
    if action.cargoAnimationSetup and animations and type(animations.clearPlayerVars)=='function' then
        animations:clearPlayerVars(action.character)
    end
end

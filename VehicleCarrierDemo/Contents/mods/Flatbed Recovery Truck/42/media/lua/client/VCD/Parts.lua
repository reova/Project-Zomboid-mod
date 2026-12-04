VCDParts={}
local replacements={SeatFrontLeft='Base.VCDSeat',SeatFrontRight='Base.VCDSeat',TruckBedOpen='Base.VCDToolbox',VCDRamp='Base.VCDDeckAssembly',VCDWinchRig='Base.VCDWinchAssembly'}
replacements['Battery']='Base.CarBattery2'
replacements['GasTank']='Base.NormalGasTank2'
replacements['Muffler']='Base.NormalCarMuffler2'
replacements['EngineDoor']='Base.EngineDoor2'
replacements['Windshield']='Base.Windshield2'
replacements['DoorFrontLeft']='Base.FrontCarDoor2'
replacements['DoorFrontRight']='Base.FrontCarDoor2'
replacements['WindowFrontLeft']='Base.FrontWindow2'
replacements['WindowFrontRight']='Base.FrontWindow2'
replacements['TireFrontLeft']='Base.NormalTire2'
replacements['BrakeFrontLeft']='Base.NormalBrake2'
replacements['SuspensionFrontLeft']='Base.NormalSuspension2'
replacements['TireFrontRight']='Base.NormalTire2'
replacements['BrakeFrontRight']='Base.NormalBrake2'
replacements['SuspensionFrontRight']='Base.NormalSuspension2'
replacements['TireRearLeft']='Base.NormalTire2'
replacements['BrakeRearLeft']='Base.NormalBrake2'
replacements['SuspensionRearLeft']='Base.NormalSuspension2'
replacements['TireRearRight']='Base.NormalTire2'
replacements['BrakeRearRight']='Base.NormalBrake2'
replacements['SuspensionRearRight']='Base.NormalSuspension2'
function VCDParts.ensure(vehicle)
    local toolbox=vehicle:getPartById('TruckBedOpen')
    local container=toolbox and toolbox.getItemContainer and toolbox:getItemContainer()
    if container and (not container.getType or container:getType()~='VCDSideToolbox') then container:setType('VCDSideToolbox') end
    if not instanceItem or vehicle:getModData().VCDPartsRevision==1 then return end
    for id,itemType in pairs(replacements) do
        local part=vehicle:getPartById(id)
        if part then
            local old=part:getInventoryItem()
            local introduced=id=='VCDRamp' or id=='VCDWinchRig' or id=='TruckBedOpen'
            if (old and old:getFullType()~=itemType) or (not old and introduced) then
                local item=instanceItem(itemType)
                if not item then return end
                if old then
                    item:setCondition(old:getCondition())
                    for k,v in pairs(old:getModData())do item:getModData()[k]=v end
                end
                local amount=part:getContainerContentAmount()
                if old and old.getCurrentUsesFloat and item.setCurrentUsesFloat then item:setCurrentUsesFloat(old:getCurrentUsesFloat()) end
                part:setInventoryItem(item)
                if amount and amount>0 then part:setContainerContentAmount(amount) end
            end
        end
    end
    local tank=vehicle:getPartById('GasTank')
    if tank then tank:setContainerCapacity(90) end
    vehicle:updateTotalMass()
    vehicle:setEngineFeature(vehicle:getEngineQuality(),vehicle:getEngineLoudness(),4450)
    vehicle:getModData().VCDPartsRevision=1
    vehicle:setPreviouslyMoved(true)
end

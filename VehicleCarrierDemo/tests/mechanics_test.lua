require=function()end
getText=function(k)return k end
ISCarMechanicsOverlay={CarList={},PartList={Engine={img='stock'}}}
local stock=ISCarMechanicsOverlay.PartList.Engine
ISVehicleMechanics={initParts=function(self)self.vehiclePart={bodywork={parts={{name='stock trunk',part={getId=function()return 'TruckBedOpen'end}}}}}end}
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Mechanics.lua')
assert(ISCarMechanicsOverlay.CarList['Base.VCD_Carrier'].PartList.VCDRamp,'missing flatbed region')
assert(ISCarMechanicsOverlay.PartList.Engine==stock,'other vehicle global overlay overwritten')
local ui={vehicle={getScriptName=function()return 'Base.VCD_Carrier'end}}
ISVehicleMechanics.initParts(ui);assert(ui.vehiclePart.bodywork.parts[1].name=='IGUI_VCDPartTruckBedOpen','toolbox name not localized')
ui.vehicle.getScriptName=function()return 'Base.Other'end
ISVehicleMechanics.initParts(ui);assert(ui.vehiclePart.bodywork.parts[1].name=='stock trunk','unrelated mechanics UI changed')
local function item(kind,condition)
 local t={kind=kind,condition=condition or 100,md={},charge=.42}
 function t:getFullType()return self.kind end
 function t:getCondition()return self.condition end
 function t:setCondition(v)self.condition=v end
 function t:getModData()return self.md end
 function t:getCurrentUsesFloat()return self.charge end
 function t:setCurrentUsesFloat(v)self.charge=v end
 return t
end
local created=0
instanceItem=function(kind)created=created+1;return item(kind)end
local parts={}
for _,id in ipairs({'SeatFrontLeft','SeatFrontRight','TruckBedOpen','VCDRamp','VCDWinchRig','GasTank','Battery'})do
 local p={item=item('Base.Old',47),amount=37,contents={kept=true}}
 p.item.md.userNote='keep'
 function p:getInventoryItem()return self.item end
 function p:setInventoryItem(v)self.item=v end
 function p:getContainerContentAmount()return self.amount end
 function p:setContainerContentAmount(v)self.amount=v end
 function p:setContainerCapacity(v)self.capacity=v end
 parts[id]=p
end
local v={md={}}
function v:getModData()return self.md end
function v:getPartById(id)return parts[id]end
function v:updateTotalMass()self.massUpdated=true end
function v:getEngineQuality()return 73 end
function v:getEngineLoudness()return 120 end
function v:setEngineFeature(q,l,p)assert(q==73 and l==120 and p==4450);self.engineUpdated=true end
function v:setPreviouslyMoved()end
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Parts.lua')
VCDParts.ensure(v)
assert(parts.SeatFrontLeft.item.kind=='Base.VCDSeat' and parts.SeatFrontLeft.item.condition==47,'seat migration lost condition')
assert(parts.SeatFrontLeft.item.md.userNote=='keep' and parts.SeatFrontLeft.contents.kept,'migration lost metadata or contents')
assert(parts.GasTank.capacity==90 and parts.GasTank.amount==37,'fuel/capacity migration failed')
assert(parts.Battery.item.charge==.42,'battery charge lost')
local before=created;VCDParts.ensure(v);assert(created==before and v.massUpdated and v.engineUpdated,'migration repeats or misses engine/mass')
parts.Battery.item=nil;v.md.VCDPartsRevision=nil;VCDParts.ensure(v)
assert(parts.Battery.item==nil,'upgrade must not replace an intentionally removed battery')
local container={setType=function(self,t)self.kind=t end}
parts.TruckBedOpen.getItemContainer=function()return container end
VCDParts.ensure(v);assert(container.kind=='VCDSideToolbox','existing upgraded toolbox label not refreshed')
print('PASS mechanics overlay/localization and state-preserving commercial component migration')

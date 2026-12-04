require=function()end
local count=0
local function check(v,label)count=count+1;assert(v,label)end
ISCollapsableWindow={derive=function()return {}end}
UIFont={Small=1,Medium=2}
getTextManager=function()return {getFontHeight=function()return 16 end}end
Events={OnMechanicActionDone={Add=function()end}}
dofile('E:/Steam/steamapps/common/ProjectZomboid/media/lua/client/Vehicles/ISUI/ISVehicleMechanics.lua')
local originalUpdate=ISVehicleMechanics.update
ISBaseTimedAction={derive=function()return {}end,perform=function(self)self.finished=true end}
dofile('E:/Steam/steamapps/common/ProjectZomboid/media/lua/client/Vehicles/TimedActions/ISOpenMechanicsUIAction.lua')
local position={}
function position:x()return self.px end
function position:z()return self.pz end
Vector3f={new=function()return position end}
local function vector(x,y,z)return {x=function()return x end,z=function()return z end}end
local v={x=0,y=0}
function v:getX()return self.x end
function v:getY()return self.y end
function v:getScriptName()return self.other and 'Base.Other' or 'Base.VCD_Carrier'end
function v:getSquare()return self.unloaded and nil or {getMovingObjects=function()return {indexOf=function()return -1 end}end}end
function v:isRemovedFromWorld()return self.removed==true end
function v:getScript()return {getExtents=function()return vector(2.46,1.2,9.18)end,getCenterOfMassOffset=function()return vector(0,.25,-.725)end}end
function v:getLocalPos(x,y,z,out)out.px=x-self.x;out.pz=y-self.y;return out end
local inCell=true
getCell=function()return {getVehicles=function()return {contains=function(_,vehicle)return inCell and vehicle==v end}end}end
local p={x=0,y=4.5}
function p:getPlayerNum()return 0 end
function p:getX()return self.x end
function p:getY()return self.y end
function p:getZ()return 0 end
function p:isDead()return false end
function p:DistTo(x,y)return math.sqrt((self.x-x)^2+(self.y-y)^2)end
local ui={vehicle=v,chr=p}
function ui:close()self.visible=false;self.closed=(self.closed or 0)+1 end
function ui:initParts()self.initialized=true end
function ui:setVisible(value)self.visible=value end
function ui:addToUIManager()self.added=true end
function ui:recalculGeneralCondition()self.updates=(self.updates or 0)+1 end
getPlayerMechanicsUI=function()return ui end
JoypadState={players={}}
local function completeExamination()
 local action={character=p,vehicle=v}
 ISOpenMechanicsUIAction.perform(action)
 check(ui.visible and ui.initialized and action.finished,'stock examination completion opens native information window')
end
completeExamination();originalUpdate(ui)
check(not ui.visible,'reproduced stock auto-close with live vehicle missing from tile moving-object list')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/MechanicsLifetime.lua')
completeExamination()
for i=1,60 do ISVehicleMechanics.update(ui)end
check(ui.visible and ui.updates==60,'window stays visible after E inspection completion despite stale tile registration')
p.y=-6.4
ISVehicleMechanics.update(ui)
check(ui.visible,'long truck rear remains accessible when more than six tiles from origin')
p.y=8
ISVehicleMechanics.update(ui)
check(not ui.visible,'walking away still closes window')
p.y=4.5;completeExamination();inCell=false;ISVehicleMechanics.update(ui)
check(not ui.visible,'unloaded vehicle closes window even if square still exists')
inCell=true;completeExamination();v.removed=true;ISVehicleMechanics.update(ui)
check(not ui.visible,'removed vehicle closes window')
v.removed=false;completeExamination();v.other=true;ISVehicleMechanics.update(ui)
check(not ui.visible,'ordinary vehicles retain exact stock validation')
v.other=false;ui.visible=true
ISVehicleMechanics.update=originalUpdate
VCDMechanicsLifetime.install();ISVehicleMechanics.update(ui)
check(ui.visible,'late replacement of vanilla UI update is handled on next install')
local hook=ISVehicleMechanics.update
VCDMechanicsLifetime.install()
check(ISVehicleMechanics.update==hook,'lifetime hook remains idempotent')
print('PASS native mechanics lifetime assertions',count)

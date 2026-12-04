require=function()end
local count=0
local function check(v,label)count=count+1;assert(v,label)end
ISBaseTimedAction={}
function ISBaseTimedAction:derive(name)local c={Type=name};c.__index=c;return setmetatable(c,{__index=self})end
function ISBaseTimedAction:new(player)return setmetatable({character=player},self)end
function ISBaseTimedAction:perform()self.performed=true end
function ISBaseTimedAction:stop()self.stopped=true end
ISEnterVehicle={start=function()end,perform=function()end,stop=function()end}
Events={}
for _,name in ipairs({'OnGameStart','OnExitVehicle','OnEnterVehicle','OnSwitchVehicleSeat'})do Events[name]={Add=function()end}end
isServer=function()return false end
isClient=function()return false end
DAMN={vehicleIsManaged=function(_,script)return script=='Base.92fordCV'end,itemIsInArray=function(_,items,value)for _,v in ipairs(items)do if v==value then return true end end;return false end}
local p={variables={}}
getPlayer=function()return p end
function p:setVariable(k,v)self.variables[k]=v end
function p:ClearVariable(k)self.variables[k]=nil end
function p:getVehicle()return nil end
function p:PlayAnim()end
local door={open=false,isOpen=function(self)return self.open end,isLocked=function(self)return self.locked==true end}
local part={getInventoryItem=function()return true end,getDoor=function()return door end,getId=function()return 'DoorFrontLeft'end,getContainerSeatNumber=function()return 0 end}
local v={animations={},getScriptName=function()return 'Base.92fordCV'end,getScript=function()return {getFullName=function()return 'Base.92fordCV'end}end,getId=function()return 11 end,getSeat=function()return 0 end,getPassengerDoor=function()return part end}
function v:playPartAnim(part,name)self.animations[#self.animations+1]=name end
function v:playPartSound()end
function v:playPassengerAnim()end
function v:setModelVisible()error('foreign vehicle model mutated')end
local commands={}
sendClientCommand=function(player,module,name,args)
 commands[#commands+1]={module=module,name=name,args=args}
 if module=='vehicle' and name=='setDoorOpen' then door.open=args.open end
end
local queue={}
ISTimedActionQueue={add=function(action)queue[#queue+1]=action end}
local game='E:/Steam/steamapps/common/ProjectZomboid/media/lua/shared/Vehicles/TimedActions/'
dofile(game..'ISOpenVehicleDoor.lua');dofile(game..'ISCloseVehicleDoor.lua');dofile(game..'ISUnlockVehicleDoor.lua')
local library='E:/Steam/steamapps/workshop/content/108600/3171167894/mods/damnlib/42.20/media/lua/'
dofile(library..'shared/Kludges/VanillaDoorAnimationSync.lua')
dofile(library..'client/Hooks/DAMN_EnterAnimations.lua')
DAMN.EnterAnimations:registerVehicleScript('Base.92fordCV','basic')
local root='Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/'
dofile(root..'CargoDoors.lua');dofile(root..'Cabin.lua')
VCDCargoDoors.open(p,v,0)
check(#queue==1 and queue[1].Type=='ISOpenVehicleDoor','loaded cargo uses stock open-door action')
local action=queue[1]
action.action={setOverrideAnimation=function()end,setAllowedWhileDraggingCorpses=function()end,setTime=function()end}
action:start();action:perform()
check(v.animations[1]=='Open','native opening part animation runs')
check(commands[1].module=='that_damn_lib' and commands[1].name=='syncPartAnimation','real DAMN opening synchronization hook runs')
check(door.open and action.performed,'door state and native action completion preserved')
VCDCargoDoors.close(p,v,0)
action=queue[2];action.action=queue[1].action;action:start();action:perform()
check(v.animations[2]=='Close' and not door.open,'native closing animation and state restored')
check(commands[3].name=='syncPartAnimation' and commands[3].args.animation=='Close','real DAMN closing synchronization hook runs')
local entry={character=p,vehicle=v,seat=0}
VCDCargoDoors.beginEntry(entry)
check(p.variables.damnVehicle=='True' and p.variables.damnPosition=='driver','real DAMN entry variables configured while still outside')
VCDCargoDoors.cancelEntry(entry)
check(not p.variables.damnVehicle and not p.variables.damnPosition,'cancel restores DAMN player variables')
function v:isRemovedFromWorld()return false end
function v:getPartById()error('custom carrier mesh access on KI5 vehicle')end
VCDCabin.update(v,1/60);VCDCabin.setDoor(v,0,true)
check(not VCDCabin.states[v],'carrier-only renderer never touches KI5 models')
local saved=DAMN;DAMN=nil
VCDCargoDoors.beginEntry({character=p,vehicle=v,seat=0})
check(true,'vanilla vehicles work without DAMN dependency')
DAMN=saved
function part:getVehicle()return v end
door.locked=true;local queued=#queue
VCDCargoDoors.open(p,v,0)
check(queue[queued+1].Type=='ISUnlockVehicleDoor' and queue[queued+2].Type=='ISOpenVehicleDoor','locked cargo door uses native permission check before animation')
print('PASS native KI5/DAMN cargo-door compatibility assertions',count)

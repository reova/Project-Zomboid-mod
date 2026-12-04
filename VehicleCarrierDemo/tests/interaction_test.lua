local count=0
local function check(v,label)count=count+1;assert(v,label)end
local time=1000
getTimestampMs=function()return time end
local player={}
local truck={getScriptName=function()return 'Base.VCD_Carrier'end}
local other={getScriptName=function()return 'Base.Other'end}
Keyboard={KEY_ESCAPE=1}
local ui={visible=false,toggles=0,vehicle=truck,chr=player}
ISVehicleMechanics={onKeyRelease=function(self,key)if key==21 or key==Keyboard.KEY_ESCAPE then self.visible=false end end}
local nativeEntries=0;local controlledEntries={}
VCD={carrier=truck,requestCabinEntry=function(p,v,seat)controlledEntries[#controlledEntries+1]=seat;return true end}
ISVehicleMenu={onEnter=function()nativeEntries=nativeEntries+1 end,onEnter2=function()nativeEntries=nativeEntries+1 end,
 onMechanic=function()ui.visible=not ui.visible;ui.toggles=ui.toggles+1 end}
Vehicles={Use={EngineDoor=function(v,part,p)ISVehicleMenu.onMechanic(p,v)end}}
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/InteractionGate.lua')
VCDInteractionGate.install()
local hook=ISVehicleMenu.onEnter
VCDInteractionGate.install()
check(ISVehicleMenu.onEnter==hook,'install once')
Vehicles.Use.EngineDoor(truck,{},player)
check(ui.visible and ui.toggles==1,'front E opens mechanics including nested native call')
ISVehicleMenu.onMechanic(player,truck)
Vehicles.Use.EngineDoor(truck,{},player)
check(ui.visible and ui.toggles==1,'same physical interaction cannot immediately close mechanics')
ISVehicleMechanics.onKeyRelease(ui,21)
check(ui.visible,'release of opening mechanics key does not flash-close the UI')
ISVehicleMechanics.onKeyRelease(ui,Keyboard.KEY_ESCAPE)
check(not ui.visible,'Escape closes immediately even after opening')
ui.visible=true
time=time+400
Vehicles.Use.EngineDoor(truck,{},player)
check(not ui.visible and ui.toggles==2,'later E can close normally')
ISVehicleMenu.onEnter(player,truck,0)
ISVehicleMenu.onEnter2(player,truck,1)
check(#controlledEntries==2 and controlledEntries[1]==0 and controlledEntries[2]==1 and nativeEntries==0,'both native seat entries use cancellable truck entry')
ISVehicleMenu.onEnter(player,other,0)
check(nativeEntries==1,'ordinary vehicle entry delegated')
ISVehicleMenu.onMechanic(player,other);ISVehicleMenu.onMechanic(player,other)
check(ui.toggles==4,'ordinary mechanics toggle behavior unchanged')
print('PASS interaction gate assertions',count)

require=function()end
local n=0
local function check(v,m)n=n+1;assert(v,m)end
getText=function(k)return k end;getTexture=function()return {}end
local carrier={getX=function()return 0 end,getY=function()return 0 end,getZ=function()return 0 end}
function carrier:getScriptName()return 'Base.VCD_Carrier'end
function carrier:isRemovedFromWorld()return false end
function carrier:getSquare()return {}end
local fleet={carrier}
getCell=function()return {getVehicles=function()return {iterator=function()local i=0;return {hasNext=function()return i<#fleet end,next=function()i=i+1;return fleet[i]end}end}end}end
local player={x=0,getX=function(self)return self.x end,getY=function()return 0 end,getZ=function()return 0 end,getVehicle=function(self)return self.vehicle end}
getSpecificPlayer=function()return player end
local menu={visible=false,slices={}}
function menu:addSlice(label,tex,fn,p)self.slices[#self.slices+1]={action=fn,player=p}end
local opened=0;VCD={carrier=carrier,showControls=function()opened=opened+1 end}
local nativeTarget=carrier
ISVehicleMenu={FillPartMenu=function(i,c,m,v)if m then m:addSlice('mechanics',nil,function()end)end end,getVehicleToInteractWith=function()return nativeTarget end}
local function outside()
 if menu.visible then menu.visible=false;return end
 menu.slices={};local v=ISVehicleMenu.getVehicleToInteractWith(player)
 if v then ISVehicleMenu.FillPartMenu(0,nil,menu,v)end
 menu.visible=#menu.slices>0
end
ISVehicleMenu.showRadialMenuOutside=outside;ISVehicleMenu.showRadialMenu=outside
local originalInside=ISVehicleMenu.showRadialMenu
local originalOutside=ISVehicleMenu.showRadialMenuOutside
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Radial.lua');VCDRadial.install()
check(ISVehicleMenu.showRadialMenu==originalInside and ISVehicleMenu.showRadialMenuOutside==originalOutside,'native menu open/close functions remain untouched')
local hook=ISVehicleMenu.FillPartMenu;VCDRadial.install();check(hook==ISVehicleMenu.FillPartMenu,'one population hook')
outside();check(menu.visible and #menu.slices==2,'outside menu keeps native mechanics plus panel')
menu.slices[2].action(player);check(opened==1,'control panel action')
outside();check(not menu.visible,'native second press closes once')
nativeTarget={};outside();check(menu.visible and #menu.slices==2,'cargo nearby does not hide controls')
outside();nativeTarget=nil;outside();check(menu.visible and #menu.slices==2,'long rear with no native target uses carrier')
outside();player.x=20;outside();check(not menu.visible,'no menu or remote panel outside range')
local context={};ISVehicleMenu.FillPartMenu(0,context,nil,carrier);check(not menu.visible,'context menu does not reopen radial')
player.x=0;VCD.carrier=nil;menu.visible=false;nativeTarget=carrier
outside();check(#menu.slices==2,'fresh unbound truck gets controls')
local second=setmetatable({getX=function()return 4 end},{__index=carrier})
fleet={carrier,second};nativeTarget=second;menu.visible=false
local selected
VCD.showControls=function(p,v)selected=v end
outside();menu.slices[2].action()
check(selected==second,'menu selects the exact generated truck despite other carriers')
VCD.carrier=carrier;player.x=7;nativeTarget=nil
check(VCDRadial.nearCarrier(player)==second,'nearest truck independent of old active binding')
print('PASS radial menu assertions',n)

require=function()end
local n=0
local function check(v,m)n=n+1;assert(v,m)end
local function vector()return {a=0,b=0,c=0,x=function(self)return self.a end,y=function(self)return self.b end,z=function(self)return self.c end,set=function(self,x,y,z)self.a,self.b,self.c=x,y,z end}end
local function part(kind)
 local p={shown={},models={},item=true}
 function p:getInventoryItem()return self.item end
 function p:getScriptPart()return self end
 function p:getModelById(id)if not self.models[id]then local r,o=vector(),vector();self.models[id]={getRotate=function()return r end,getOffset=function()return o end}end;return self.models[id]end
 function p:setModelVisible(id,v)self.shown[id]=v end
 if kind=='door'then p.native={open=false,isOpen=function(self)return self.open end,setOpen=function(self,v)self.open=v end}end
 if kind=='window'then p.window={open=false,destroyed=false,isOpen=function(self)return self.open end,isDestroyed=function(self)return self.destroyed end}end
 function p:getDoor()return self.native end
 function p:getWindow()return self.window end
 return p
end
local parts={VCDCabinShade=part(),VCDRamp=part(),DoorFrontLeft=part('door'),DoorFrontRight=part('door'),WindowFrontLeft=part('window'),WindowFrontRight=part('window'),Windshield=part('window')}
local vehicle={getScriptName=function()return 'Base.VCD_Carrier'end,getPartById=function(self,id)return parts[id]end,isRemovedFromWorld=function()return false end,transmitPartDoor=function()end,playPartSound=function()end}
getPlayer=function()return {}end
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Cabin.lua')
VCDCabin.update(vehicle,1/60)
check(parts.VCDCabinShade.shown.shade==true,'low-poly interior shade explicitly visible after vehicle load')
parts.VCDCabinShade.shown.shade=false;VCDCabin.update(vehicle,1/60)
check(parts.VCDCabinShade.shown.shade==true,'shade visibility restored after model refresh')
for seat=0,1 do
 local suffix=seat==0 and 'Left' or 'Right'
 VCDCabin.setDoor(vehicle,seat,true)
 VCDCabin.update(vehicle,1/60)
 local model=parts['DoorFront'..suffix]:getModelById('vcdDoor')
 check(math.abs(model:getRotate():y())>0 and math.abs(model:getRotate():y())<70,'door begins rotating instead of popping')
 for i=1,30 do VCDCabin.update(vehicle,1/60)end
 check(math.abs(model:getRotate():y())==70,'native open flag fully opens matching door')
 check(parts['WindowFront'..suffix]:getModelById('vcdWindow'):getRotate():y()==model:getRotate():y(),'glass follows its door')
 parts['WindowFront'..suffix].window.open=true
 for i=1,30 do VCDCabin.update(vehicle,1/60)end
 check(not parts['WindowFront'..suffix].shown.vcdWindow,'V-menu open state retracts glass')
 parts['WindowFront'..suffix].window.open=false
 for i=1,30 do VCDCabin.update(vehicle,1/60)end
 check(parts['WindowFront'..suffix].shown.vcdWindow and parts['WindowFront'..suffix]:getModelById('vcdWindow'):getOffset():y()==0,'window closes back to frame')
 VCDCabin.setDoor(vehicle,seat,false)
 for i=1,30 do VCDCabin.update(vehicle,1/60)end
 check(model:getRotate():y()==0,'door closes after seating')
 parts['WindowFront'..suffix].window.destroyed=true;VCDCabin.update(vehicle,1/60)
 check(not parts['WindowFront'..suffix].shown.vcdWindow,'destroyed side glass is hidden')
end
for _,id in ipairs({'WindowFrontLeft','WindowFrontRight','Windshield'}) do
 local part=parts[id];part.window.destroyed=false;part.item=nil
 VCDCabin.update(vehicle,1/60)
 local model=id=='Windshield' and 'vcdGlass' or 'vcdWindow'
 check(not part.shown[model],'removed intact glass must be invisible')
 part.item=true;VCDCabin.update(vehicle,1/60)
 check(part.shown[model],'reinstalled glass visible')
end
parts.Windshield.window.destroyed=true;VCDCabin.update(vehicle,1/60)
check(not parts.Windshield.shown.vcdGlass,'destroyed windshield is hidden')
print('PASS cabin state/animation assertions',n)


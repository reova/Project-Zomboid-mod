require=function()end
local function vec(x,y,z)return {x=function()return x end,y=function()return y end,z=function()return z end}end
local names={'FrontLeft','FrontRight','RearLeft','RearRight'}
local body=''
for _,name in ipairs(names)do body=body..'wheel '..name..' { radius = 0.35f, }\n' end
local script={}
function script:getLoadedScriptBodies()return {size=function()return 1 end,get=function()return body end}end
function script:getModelScale()return .9 end
function script:getExtents()return vec(1.8667*.9,1,5.4222*.9)end
function script:getModel()return {getOffset=function()return vec(0,.6333*.9,0)end}end
function script:getWheelCount()return 4 end
function script:getWheel(i)return {getId=function()return names[i+1]end,getOffset=function()return vec(0,-.6222*.9,(i<2 and 1.6 or -1.3667)*.9)end}end
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/Cargo.lua')
-- Script text parsing is covered by native AssetProbe; this fixture isolates coordinates.
VCDCargo.radii=function()return {FrontLeft=.315,FrontRight=.315,RearLeft=.315,RearRight=.315}end
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/RampMotion.lua')
local profile=VCDCargo.profile({getScript=function()return script end})
assert(math.abs(profile.wheels[1].nominalY-.00999)<.00001,'model vertical offset omitted or scaled twice')
local ground=.24914813;VCDCargo.calibrate(profile,ground)
for step=0,100 do
 local progress=step/100
 local z,y,pitch=VCDRampMotion.cargo(progress,1.18,-2.1,ground)
 local _,supported=VCDRampMotion.support(z,y,pitch,progress,1.18,profile.wheels)
 assert(supported-y<.03,'contact correction recreates the half-metre hover')
end
print('PASS Crown Victoria nonzero model-offset and measured ground-contact regression, 101 bed poses')

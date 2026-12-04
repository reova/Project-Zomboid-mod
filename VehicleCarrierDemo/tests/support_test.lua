dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/RampMotion.lua')
local R=VCDRampMotion
local count=0
local wheels={{z=1.55,y=-.16,radius=.39},{z=-1.35,y=-.12,radius=.35}}
for step=0,100 do
 local progress=step/100
 local z,y,pitch=R.cargo(progress,1.183501046,-2.1,.14)
 z,y,pitch=R.support(z,y,pitch,progress,1.183501046,wheels)
 local bed=R.pose(progress,1.183501046)
 for _,wheel in ipairs(wheels)do
  local wy=y+wheel.z*math.sin(pitch)+wheel.y*math.cos(pitch)
  local wz=z+wheel.z*math.cos(pitch)-wheel.y*math.sin(pitch)
  local distance=(wy-bed.worldY)*math.cos(bed.pitch)-(wz-bed.z)*math.sin(bed.pitch)
  assert(distance>=wheel.radius+.0119,'tyre crosses rigid deck')
  count=count+1
 end
 local floor=R.cableFloor(progress,1.183501046,bed.z-2)
 assert(floor and floor>bed.worldY-2*math.tan(bed.pitch),'cable support must stay above plate')
 count=count+1
end
for i=0,200 do
 local pathZ=-10+i*8.8/200
 local z,y,pitch=R.drive(pathZ,1.183501046,.14,2.9)
 z,y,pitch=R.support(z,y,pitch,1,1.183501046,wheels)
 local bed=R.pose(1,1.183501046)
 for _,wheel in ipairs(wheels)do
  local wy=y+wheel.z*math.sin(pitch)+wheel.y*math.cos(pitch)
  local wz=z+wheel.z*math.cos(pitch)-wheel.y*math.sin(pitch)
  local along=(wz-bed.z)*math.cos(bed.pitch)+(wy-bed.worldY)*math.sin(bed.pitch)
  if along>=-6 and along<=0 then
   local distance=(wy-bed.worldY)*math.cos(bed.pitch)-(wz-bed.z)*math.sin(bed.pitch)
   assert(distance>=wheel.radius-.00001,'transition tyre enters plate: '..distance..' radius='..wheel.radius..' path='..pathZ)
   count=count+1
  end
 end
end
print('PASS wheel/deck and cable-floor checks',count)

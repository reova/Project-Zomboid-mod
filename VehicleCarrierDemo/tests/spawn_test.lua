require=function() end
local zones={'parkingstall','medium','junkyard','trafficjams','military','police'}
VehicleZoneDistribution={}
for _,name in ipairs(zones) do VehicleZoneDistribution[name]={vehicles={['Base.Other']={spawnChance=9}}} end
local file='Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/SpawnList.lua'
dofile(file)
for name,weight in pairs({parkingstall=2,medium=1,junkyard=1,trafficjams=1}) do
 local entry=VehicleZoneDistribution[name].vehicles['Base.VCD_Carrier']
 assert(entry and entry.spawnChance==weight and entry.index==-1,name)
 assert(VehicleZoneDistribution[name].vehicles['Base.Other'].spawnChance==9)
end
assert(not VehicleZoneDistribution.military.vehicles['Base.VCD_Carrier'])
assert(not VehicleZoneDistribution.police.vehicles['Base.VCD_Carrier'])
dofile(file)
assert(VehicleZoneDistribution.parkingstall.vehicles['Base.VCD_Carrier'].spawnChance==2)
VehicleZoneDistribution.medium=nil
dofile(file)
assert(VehicleZoneDistribution.junkyard.vehicles['Base.VCD_Carrier'].spawnChance==1)
print('PASS spawn weights, existing entries, reload and missing optional zone')

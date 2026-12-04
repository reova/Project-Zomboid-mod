-- Match KI5 93 Ford F350 civilian truck zone weights (42.13).
-- Standalone registration: KI5 is a reference, not a required dependency.
require 'VehicleZoneDefinition'
local weights={parkingstall=2,medium=1,junkyard=1,trafficjams=1}
for name,weight in pairs(weights) do
    local zone=VehicleZoneDistribution[name]
    if zone and zone.vehicles then
        zone.vehicles['Base.VCD_Carrier']={index=-1,spawnChance=weight}
    end
end

Events={OnGameStart={Add=function()end}}
isClient=function()return false end;isServer=function()return false end
local player={inventory={items={}}}
function player.inventory:AddItem(item)self.items[#self.items+1]=item end
function player:getInventory()return self.inventory end
function player:getPlayerNum()return 0 end
function player:sendObjectChange()error('removed B42 API must not be called')end
local vehicle={name='Base.VCD_Carrier'}
function vehicle:getScriptName()return self.name end
function vehicle:updateTotalMass()end;function vehicle:transmitPartItem()end;function vehicle:transmitPartWindow()end
local function item()return {setItemCapacity=function(self,n)self.capacity=n end}end
local part={item=item(),amount=34}
function part:getVehicle()return vehicle end
function part:getInventoryItem()return self.item end
function part:setInventoryItem(i)self.item=i end
function part:getContainerContentAmount()return self.amount end
function part:getTable()return {complete='callback'}end
function part:getWindow()return {}end
local delegated,callbacks,visuals=0,0,0
QNW_DMUtil={isAdmin=function()return true end}
QNW_DMVehicle={uninstallPart=function()delegated=delegated+1 end,install=function()delegated=delegated+1 end}
VehicleUtils={callLua=function()callbacks=callbacks+1 end}
VCDCabin={update=function()visuals=visuals+1 end}
instanceItem=function()return item()end
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/DebugMenuCompat.lua')
VCDDebugMenuCompat.install();local handler=QNW_DMVehicle.uninstallPart;VCDDebugMenuCompat.install();assert(handler==QNW_DMVehicle.uninstallPart)
local old=part.item;QNW_DMVehicle.uninstallPart(player,part)
assert(part.item==nil and #player.inventory.items==1 and player.inventory.items[1]==old and old.capacity==34)
QNW_DMVehicle.uninstallPart(player,part);assert(#player.inventory.items==1,'double removal duplicates item')
QNW_DMVehicle.install(player,part,'Base.FrontWindow2');assert(part.item and callbacks==2 and visuals==2)
vehicle.name='Base.Other';QNW_DMVehicle.uninstallPart(player,part);assert(delegated==1,'other vehicles changed')
vehicle.name='Base.VCD_Carrier';isClient=function()return true end;QNW_DMVehicle.uninstallPart(player,part);assert(delegated==2,'MP behavior changed')
print('PASS scoped DebugMenu SP uninstall/install without obsolete object-change API')

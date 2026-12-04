VCDInteractionGate={}
local G=VCDInteractionGate
local recent=setmetatable({}, {__mode='k'})
local active=setmetatable({}, {__mode='k'})
local function carrier(v)
    return v and ((VCD and v==VCD.carrier) or (v.getScriptName and v:getScriptName()=='Base.VCD_Carrier'))
end
local function mechanics(original,player,vehicle,...)
    if not carrier(vehicle) then return original(player,vehicle,...) end
    if active[player] then return original(player,vehicle,...) end
    local now=getTimestampMs();local last=recent[player]
    if last and last.vehicle==vehicle and now-last.time<350 then return end
    recent[player]={vehicle=vehicle,time=now};active[player]=true
    local ok,result=pcall(original,player,vehicle,...)
    active[player]=nil
    if not ok then error(result) end
    return result
end
function G.install()
    if ISVehicleMenu then
        for _,name in ipairs({'onEnter','onEnter2'}) do
            G.enterHooks=G.enterHooks or {}
            if not G.enterHooks[name] and ISVehicleMenu[name] then
                local original=ISVehicleMenu[name]
                G.enterHooks[name]=function(player,vehicle,seat,...)
                    if carrier(vehicle) and VCD and VCD.requestCabinEntry and VCD.requestCabinEntry(player,vehicle,seat) then return end
                    return original(player,vehicle,seat,...)
                end
                ISVehicleMenu[name]=G.enterHooks[name]
            end
        end
        if not G.mechanicsHook and ISVehicleMenu.onMechanic then
            local original=ISVehicleMenu.onMechanic
            G.mechanicsHook=function(player,vehicle,...)return mechanics(original,player,vehicle,...)end
            ISVehicleMenu.onMechanic=G.mechanicsHook
        end
    end
    if not G.releaseHook and ISVehicleMechanics and ISVehicleMechanics.onKeyRelease then
        local original=ISVehicleMechanics.onKeyRelease
        G.releaseHook=function(ui,key)
            local last=ui.chr and recent[ui.chr]
            if key~=Keyboard.KEY_ESCAPE and carrier(ui.vehicle) and last and last.vehicle==ui.vehicle and getTimestampMs()-last.time<350 then return end
            return original(ui,key)
        end
        ISVehicleMechanics.onKeyRelease=G.releaseHook
    end
    if not G.engineHook and Vehicles and Vehicles.Use and Vehicles.Use.EngineDoor then
        local original=Vehicles.Use.EngineDoor
        G.engineHook=function(vehicle,part,player)
            return mechanics(function(p,v)return original(v,part,p)end,player,vehicle)
        end
        Vehicles.Use.EngineDoor=G.engineHook
    end
end

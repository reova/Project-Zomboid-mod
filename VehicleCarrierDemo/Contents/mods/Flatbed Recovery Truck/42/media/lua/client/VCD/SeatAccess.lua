VCDSeatAccess={}
local A=VCDSeatAccess
function A.outside(vehicle,seat)
    local position=vehicle:getPassengerPosition(seat,'outside')
    if not position then return nil end
    local world=Vector3f.new()
    vehicle:getWorldPos(position:getOffset(),world)
    return {x=world:x(),y=world:y()}
end
function A.ground(vehicle,seat)
    if vehicle:isExitBlocked(seat) then return nil end
    local point=A.outside(vehicle,seat)
    if not point then return nil end
    local square=getCell():getGridSquare(math.floor(point.x),math.floor(point.y),0)
    if not square or not square:isFree(false) then return nil end
    point.sq=square
    return point
end
function A.nearestSeat(vehicle,player)
    local best,nearest=nil,math.huge
    for seat=0,vehicle:getScript():getPassengerCount()-1 do
        if vehicle:isSeatInstalled(seat) and not vehicle:isSeatOccupied(seat) then
            local point=A.outside(vehicle,seat)
            if point then
                local distance=(player:getX()-point.x)^2+(player:getY()-point.y)^2
                if distance<nearest then best,nearest=seat,distance end
            end
        end
    end
    return best,nearest
end

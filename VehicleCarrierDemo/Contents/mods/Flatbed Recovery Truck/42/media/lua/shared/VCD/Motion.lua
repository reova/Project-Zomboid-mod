VCDMotion = {}
local M = VCDMotion
M.rear = -4.0
M.toe = -7.5
M.park = -2.101540841
M.start = -9.6 -- The cargo's nose must clear the toe before the folding cycle begins.
M.wheelbase = 2.35
function M.clamp(x,a,b) if x<a then return a elseif x>b then return b else return x end end
function M.surface(z,height)
    return height * M.clamp((z-M.toe)/(M.rear-M.toe),0,1)
end
function M.pose(z,height)
    local front=M.surface(z+M.wheelbase/2,height)
    local rear=M.surface(z-M.wheelbase/2,height)
    return (front+rear)/2, math.atan2(front-rear,M.wheelbase)
end
function M.step(z,speed,input,brake,dt)
    dt=M.clamp(dt,0,0.05)
    if brake then speed=0
    elseif input==0 then
        local drag=2.5*dt
        if math.abs(speed)<=drag then speed=0
        else speed=speed-(speed>0 and drag or -drag) end
    else speed=M.clamp(speed+input*1.6*dt,-0.85,0.85) end
    local nextZ=M.clamp(z+speed*dt,M.start,M.park)
    if nextZ==M.start or nextZ==M.park then speed=0 end
    return nextZ,speed
end
-- Euler XYZ for yaw(Y) followed by local pitch(X), matching BaseVehicle.setAngles.
function M.euler(yaw,pitch)
    local sy,cy=math.sin(yaw/2),math.cos(yaw/2)
    local sp,cp=math.sin(-pitch/2),math.cos(-pitch/2)
    local x,y,z,w=cy*sp,sy*cp,-sy*sp,cy*cp
    local d=180/math.pi
    return math.atan2(2*(x*w-y*z),1-2*(x*x+y*y))*d,
        math.asin(M.clamp(2*(x*z+y*w),-1,1))*d,
        math.atan2(2*(z*w-x*y),1-2*(y*y+z*z))*d
end

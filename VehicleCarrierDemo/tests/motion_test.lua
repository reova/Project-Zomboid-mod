dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/Motion.lua')
local M=VCDMotion
local n=0
local function check(x,msg) n=n+1; assert(x,msg) end
local y,p=M.pose(M.start,1.5)
check(y==0 and p==0,'ground pose')
y,p=M.pose(M.park,1.5)
check(y==1.5 and p==0,'deck pose')
local z,s=M.start,0
local previous=0
for i=1,1500 do
    z,s=M.step(z,s,1,false,1/60)
    y,p=M.pose(z,1.5)
    check(y>=previous-0.000001 and y<=1.5,'continuous ascent')
    check(math.abs(p)<0.5,'bounded pitch')
    previous=y
end
check(z==M.park and s==0,'front stop')
for i=1,1500 do z,s=M.step(z,s,-1,false,1/60) end
check(z==M.start and s==0,'reverse to ground')
z,s=M.step(-6,0.8,0,true,1/60)
check(z==-6 and s==0,'brake immediate')
for i=1,120 do z,s=M.step(-6,0,0,false,1/60) end
check(z==-6 and s==0,'hold on ramp')
for deg=-180,180,5 do
    local yaw=deg*math.pi/180
    for pitch=0,0.4,0.1 do
        local ax,ay,az=M.euler(yaw,pitch)
        ax=ax*math.pi/180; ay=ay*math.pi/180; az=az*math.pi/180
        -- Third column of Rx*Ry*Rz: forward vector, independent of Z.
        local fx,fy,fz=math.sin(ay),-math.sin(ax)*math.cos(ay),math.cos(ax)*math.cos(ay)
        check(math.abs(fx-math.sin(yaw)*math.cos(pitch))<0.00001,'yaw forward x')
        check(math.abs(fy-math.sin(pitch))<0.00001,'pitch forward y')
        check(math.abs(fz-math.cos(yaw)*math.cos(pitch))<0.00001,'yaw forward z')
    end
end
print('PASS motion assertions',n)

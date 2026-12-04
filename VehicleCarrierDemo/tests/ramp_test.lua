dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/RampMotion.lua')
local R=VCDRampMotion
local n=0
local function check(b,m) n=n+1; assert(b,m) end
local function near(a,b) return math.abs(a-b)<0.00001 end
local closed=R.pose(0,1.5)
check(closed.angle==0 and closed.z==R.front and closed.y==R.deck,'closed bed is level on chassis')
for cy=.4,1.2,.1 do
    local height=cy+R.deck
    local z,y=R.point(1,height,R.rear)
    check(near(y,0),'whole bed tail meets road')
    check(z<-6,'whole bed slides behind chassis')
    for i=0,200 do
        local p=i/200
        local rear,ry=R.point(p,height,R.rear)
        local front,fy=R.point(p,height,R.front)
        check(near((front-rear)^2+(fy-ry)^2,R.length^2),'bed remains rigid six metres')
        check(ry>=-0.00001,'tail never penetrates road')
        local cargo,hy,pitch=R.cargo(p,height,-1.2,.14)
        local pose=R.pose(p,height)
        local localZ=R.unproject(p,height,cargo+.14*math.sin(pitch))
        check(near(localZ,-1.2),'cargo position remains fixed relative to bed')
        local _,surface=R.point(p,height,localZ)
        check(near(hy-surface,.14*math.cos(pitch)),'cargo height follows bed normal')
    end
    local dz,dy,dp=R.drive(-1.2,height,.14,2.35)
    local cz,chy,cp=R.cargo(1,height,-1.2,.14)
    check(near(dz,cz) and near(dy,chy) and near(dp,cp),'fixing car does not snap its pose')
end
local t=0
for i=1,365 do local old=t; t=R.step(t,1,1/60); check(t>=old and t<=1,'monotonic deployment') end
check(t==1,'deployment completes')
for i=1,365 do local old=t; t=R.step(t,0,1/60); check(t<=old and t>=0,'monotonic retraction') end
check(t==0,'retraction completes')
check(R.step(.5,1,0)==.5,'pause freezes animation')
check(R.step(.5,0,1/60)<.5,'reversing is continuous')
print('PASS rigid flatbed geometry and animation assertions',n)

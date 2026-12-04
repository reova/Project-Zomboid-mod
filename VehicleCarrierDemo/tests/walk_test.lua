dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/WalkMath.lua')
local W=VCDWalkMath
local n=0
local function check(b,m) n=n+1; assert(b,m) end
local toe=-7.72
local x,z,done=W.constrain(5,-1.2,.98,-1.2,-1.2,true,toe)
check(x==1.18 and not done,'rail')
x,z=W.constrain(0,-1.2,.98,-1.2,-1.2,true,toe)
check(x==.98,'car side')
x,z=W.constrain(0,-2.9,0,-3.2,-1.2,true,toe)
check(z==-2.95,'rear bumper')
x,z=W.constrain(0,-4.3,0,-3.9,-1.2,true,toe)
check(z==-4.3,'solid deck allows central rear walkway')
x,z=W.constrain(.72,-4.3,.72,-3.9,-1.2,false,toe)
check(z==-4.3,'closed deck permits walking within its edge')
local previous=1.47
for i=0,100 do
    local zz=-4+(toe+4)*i/100
    local h=W.height(zz,1.47,toe)
    check(h<=previous+.000001 and h>=0,'monotonic foot height')
    previous=h
end
check(math.abs(previous)<.000001,'ground endpoint')
x,z,done=W.constrain(.72,toe-.2,.72,toe,-1.2,true,toe)
check(done,'leave walking support after toe')
-- Side corridor should slide past bumper corners in both directions.
for _,side in ipairs({-1,1}) do
    local px,pz=side*.98,-1.2
    for i=1,150 do
        local xx,zz=W.constrain(px-side*.07,pz-.035,px,pz,-1.2,true,toe)
        check(zz<pz,'backward side movement must not stick at rear bumper')
        px,pz=xx,zz
    end
end
print('PASS walking geometry assertions',n)

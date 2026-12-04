-- One rigid rollback bed; carrier-local metre coordinates.
VCDRampMotion={duration=6,front=0.798459159,rear=-5.201540841,deck=0.483501046,length=6,slide=3.8,lift=0.85}
local R=VCDRampMotion
local function clamp(x,a,b) if x<a then return a elseif x>b then return b else return x end end
local function smooth(x) x=clamp(x,0,1); return x*x*(3-2*x) end
function R.step(p,target,dt)
    local d=clamp(dt,0,0.05)/R.duration
    if target>p then return clamp(p+d,p,target) end
    return clamp(p-d,target,p)
end
function R.pose(progress,deckHeight)
    local slide=smooth(progress/0.60)*R.slide
    local tilt=smooth((progress-0.20)/0.80)
    local pitch=math.asin(clamp((deckHeight+R.lift)/R.length,0,0.8))*tilt
    return {y=R.deck+R.lift*tilt,z=R.front-slide,pitch=pitch,angle=-pitch*180/math.pi,
        worldY=deckHeight+R.lift*tilt}
end
function R.point(progress,deckHeight,z)
    local p=R.pose(progress,deckHeight)
    return p.z+(z-R.front)*math.cos(p.pitch),p.worldY+(z-R.front)*math.sin(p.pitch),p.pitch
end
function R.unproject(progress,deckHeight,z)
    local p=R.pose(progress,deckHeight)
    return R.front+(z-p.z)/math.cos(p.pitch)
end
function R.path(z,deckHeight)
    if z>=R.rear then return R.point(1,deckHeight,z) end
    local tail=R.point(1,deckHeight,R.rear)
    return tail+z-R.rear,0,0
end
function R.pathAtWorldZ(z,deckHeight)
    local tail=R.point(1,deckHeight,R.rear)
    if z<=tail then return R.rear+z-tail end
    return R.unproject(1,deckHeight,z)
end
function R.drive(z,deckHeight,clearance,wheelbase)
    local fz,fy=R.path(z+wheelbase/2,deckHeight)
    local rz,ry=R.path(z-wheelbase/2,deckHeight)
    local pitch=math.atan2(fy-ry,fz-rz)
    return (fz+rz)/2-clearance*math.sin(pitch),(fy+ry)/2+clearance*math.cos(pitch),pitch
end
function R.cargo(progress,deckHeight,z,clearance)
    local wz,wy,pitch=R.point(progress,deckHeight,z)
    return wz-clearance*math.sin(pitch),wy+clearance*math.cos(pitch),pitch
end

-- Enforce tyre-circle separation from the actual tilted deck, not only the
-- captured body-origin height. Different mods use different wheel offsets/radii.
function R.support(z,y,pitch,progress,deckHeight,wheels)
    if not wheels or #wheels<2 then return z,y,pitch end
    local front,rear=wheels[1],wheels[1]
    for _,wheel in ipairs(wheels) do
        if wheel.z>front.z then front=wheel end
        if wheel.z<rear.z then rear=wheel end
    end
    if front.z-rear.z<.1 then return z,y,pitch end
    local bed=R.pose(progress,deckHeight)
    local c,s=math.cos(bed.pitch),math.sin(bed.pitch)
    local toe=bed.z-R.length*c
    local function heightAt(centerZ,radius)
        local ground=radius
        if centerZ>=toe-radius and centerZ<=bed.z+radius then
            local plate=bed.worldY+(centerZ-bed.z)*s/c+radius/c
            if plate>ground then return plate,true end
        end
        return ground,false
    end
    -- Solve axle centre contacts, so lifting the front wheel at the toe does
    -- not simply lift the rear wheel off the ground by the same amount.
    for iteration=1,8 do
        local cp,sp=math.cos(pitch),math.sin(pitch)
        local fz=z+front.z*cp-front.y*sp
        local rz=z+rear.z*cp-rear.y*sp
        local fy=heightAt(fz,front.radius)
        local ry=heightAt(rz,rear.radius)
        pitch=math.atan2(fy-ry,fz-rz)-math.atan2(front.y-rear.y,front.z-rear.z)
        cp,sp=math.cos(pitch),math.sin(pitch)
        y=((fy-front.z*sp-front.y*cp)+(ry-rear.z*sp-rear.y*cp))/2
    end
    local lift=0
    for _,wheel in ipairs(wheels) do
        local cp,sp=math.cos(pitch),math.sin(pitch)
        local centerZ=z+wheel.z*cp-wheel.y*sp
        local needed,onPlate=heightAt(centerZ,wheel.radius)
        if onPlate then needed=needed+.012/c end
        local gap=needed-(y+wheel.z*sp+wheel.y*cp)
        if gap>lift then lift=gap end
    end
    return z,y+lift,pitch
end
function R.cableFloor(progress,deckHeight,z)
    local bed=R.pose(progress,deckHeight)
    local toe=R.point(progress,deckHeight,R.rear)
    if z<toe or z>bed.z then return nil end
    return bed.worldY+(z-bed.z)*math.tan(bed.pitch)+.045
end

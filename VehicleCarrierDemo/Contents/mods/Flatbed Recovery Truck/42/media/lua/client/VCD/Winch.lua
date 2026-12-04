-- Native towing relationship + a kinematically controlled loading path.
VCDWinch={speed=.32,maxCable=18,radius=0.0643342205009103,
    center={-0.011913744537205609,0.6702672676631876,0.6035502982548361},
    fairlead={0.07982208839927758,0.6207060903884122,0.46225328804357757}}
local U=VCDWinch
function U.hold(v)
    v:setPhysicsActive(true,true); v:setPhysicsActive(false,true)
end
function U.release(v)
    v:setPhysicsActive(true,true); v:setPhysicsActive(false,false)
end
function U.nativeAnchor(a,b)
    local point=b:getTowedByLocalPos('trailerfront',Vector3f.new())
    if not point then return false end
    b:getWorldTransform(Transform.new()):transform(point)
    local inverse=a:getWorldTransform(Transform.new());inverse:inverse();inverse:transform(point)
    local anchor=a:getScript():getAttachmentById('VCDWinchNative')
    if not anchor then return false end
    anchor:getOffset():set(point)
    return true
end
function U.attach(a,b,player)
    if a:getTowingPartner() or b:getTowingPartner() then return false,'busy' end
    if not a:attachmentExist('VCDWinchNative') or not b:attachmentExist('trailerfront') then return false,'anchor' end
    U.hold(a);U.hold(b)
    if not U.nativeAnchor(a,b) then return false,'anchor' end
    a:addPointConstraint(player,b,'VCDWinchNative','trailerfront')
    U.hold(a);U.hold(b)
    if a:getVehicleTowing()~=b or b:getVehicleTowedBy()~=a then U.release(b);return false,'native' end
    return true
end
function U.connected(a,b)
    return a and b and a:getVehicleTowing()==b and b:getVehicleTowedBy()==a and a:getTowAttachmentSelf()=='VCDWinchNative'
end
function U.refresh(a,b,player,force)
    if not U.connected(a,b) then return false end
    local endPoint=b:getTowedByLocalPos('trailerfront',Vector3f.new())
    b:getWorldTransform(Transform.new()):transform(endPoint)
    local anchor=a:getTowingLocalPos('VCDWinchNative',Vector3f.new())
    a:getWorldTransform(Transform.new()):transform(anchor)
    local dx,dy,dz=endPoint:x()-anchor:x(),endPoint:y()-anchor:y(),endPoint:z()-anchor:z()
    if force or dx*dx+dy*dy+dz*dz>.49 then
        U.hold(a);U.hold(b);U.nativeAnchor(a,b)
        a:addPointConstraint(player,b,'VCDWinchNative','trailerfront')
        U.hold(a);U.hold(b)
    end
    return U.connected(a,b)
end
function U.detach(a,b)
    if U.connected(a,b) then a:breakConstraint(true,false) end
    if b then U.release(b) end
end
-- Coordinates measured from the supplied model. Drum angle survives save/reload.
function U.animation(a)
    local md=a:getModData()
    if type(md.VCDWinchAnimation)~='table' then md.VCDWinchAnimation={angle=0} end
    return md.VCDWinchAnimation
end
function U.anchor(a,progress)
    local R=VCDRampMotion
    local height=a:getWorldTransform(Transform.new()):getOrigin():y()
    local pose=R.pose(progress,height+R.deck)
    local function point(v,mesh)
        local z,y=R.point(progress,height+R.deck,v[3])
        local lift=v[2]-R.deck
        return mesh and -v[1] or v[1],y-height+lift*math.cos(pose.pitch),z-lift*math.sin(pose.pitch)
    end
    local anchor=a:getScript():getAttachmentById('VCDWinch')
    local x,y,z=point(U.fairlead,false)
    if anchor then anchor:getOffset():set(x,y,z) end
    local rig=a:getPartById('VCDWinchRig')
    if rig then
        local drum=rig:getScriptPart():getModelById('drum')
        x,y,z=point(U.center,true)
        drum:getOffset():set(x,y,z)
        drum:getRotate():set(pose.angle+U.animation(a).angle,0,0)
        rig:setModelVisible('drum',true)
        local stowed=rig:getScriptPart():getModelById('stowed')
        stowed:getOffset():set(0,pose.y,pose.z);stowed:getRotate():set(pose.angle,0,0)
    end
end
function U.paint(a,b,visible)
    local part=a and a:getPartById('VCDWinchCable')
    if not part then return end
    local rig=a:getPartById('VCDWinchRig')
    local animation=U.animation(a)
    U.anchor(a,a:getModData().VCDBedProgress or 0)
    if rig then rig:setModelVisible('stowed',not visible or not b);rig:setModelVisible('hook',visible and b~=nil) end
    if not visible or not b then
        animation.length=nil;animation.targetId=nil
        for i=1,96 do part:setModelVisible('cable'..i,false) end
        return
    end
    local start=a:getTowingLocalPos('VCDWinch',Vector3f.new())
    local finish=b:getTowedByLocalPos('trailerfront',Vector3f.new())
    if not start or not finish then return end
    b:getWorldTransform(Transform.new()):transform(finish)
    local inverse=a:getWorldTransform(Transform.new());inverse:inverse();inverse:transform(finish)
    local dx,dy,dz=finish:x()-start:x(),finish:y()-start:y(),finish:z()-start:z()
    local length=math.sqrt(dx*dx+dy*dy+dz*dz)
    local id=b:getSqlId()
    if animation.length and animation.targetId==id then
        local delta=animation.length-length
        -- Discontinuous recovery/teleport is not cable travel.
        if math.abs(delta)<1 and math.abs(delta)>.000001 then
            animation.angle=(animation.angle+delta/U.radius*180/math.pi)%360
        end
    end
    animation.length=length;animation.targetId=id
    U.anchor(a,a:getModData().VCDBedProgress or 0)
    local count=math.ceil(length/.20)
    if count>96 then count=96 end
    -- PZ uses rotateXYZ and negates the script Y angle. Solve that order,
    -- rather than yaw/pitch for a different matrix convention.
    local forward=dz>=0 and 1 or -1
    local yaw=math.atan2(dx,forward*math.sqrt(dy*dy+dz*dz))*180/math.pi
    local pitch=math.atan2(-dy*forward,math.abs(dz))*180/math.pi
    if rig then
        local hook=rig:getScriptPart():getModelById('hook')
        hook:getOffset():set(finish:x(),finish:y(),finish:z())
        hook:getRotate():set(pitch,yaw,0)
    end
    local height=a:getWorldTransform(Transform.new()):getOrigin():y()
    local progress=a:getModData().VCDBedProgress or 0
    local function routed(t)
        local x,y,z=start:x()+dx*t,start:y()+dy*t,start:z()+dz*t
        local floor=VCDRampMotion.cableFloor(progress,height+VCDRampMotion.deck,z)
        if floor and math.abs(x)<1.2 and y<floor-height then y=floor-height end
        return x,y,z
    end
    for i=1,96 do
        local show=i<=count
        part:setModelVisible('cable'..i,show)
        if show then
            local t0=count>1 and (i-1)/(count-1)*(length-.22)/length or 0
            local t1=i==count and 1 or i/(count-1)*(length-.22)/length
            local x0,y0,z0=routed(t0);local x1,y1,z1=routed(t1)
            local vx,vy,vz=x1-x0,y1-y0,z1-z0
            local forward=vz>=0 and 1 or -1
            local ry=math.atan2(vx,forward*math.sqrt(vy*vy+vz*vz))*180/math.pi
            local rx=math.atan2(-vy*forward,math.abs(vz))*180/math.pi
            local model=part:getScriptPart():getModelById('cable'..i)
            model:getOffset():set(x0,y0,z0);model:getRotate():set(rx,ry,0)
        end
    end
end

require 'VCD/CargoDoors'
require 'VCD/MechanicsLifetime'
require 'VCD/InteractionGate'
require 'VCD/Notice'
require 'VCD/SeatAccess'
require 'VCD/Motion'
require 'VCD/Storage'
require 'VCD/Cargo'
require 'VCD/RampMotion'
require 'VCD/WalkMath'
require 'VCD/OnFoot'
require 'VCD/ExitAction'
require 'VCD/EnterAction'
require 'VCD/Cabin'
require 'VCD/Winch'
require 'VCD/Radial'
require 'VCD/Mechanics'
require 'VCD/Parts'
require 'VCD/DebugMenuCompat'
require 'Vehicles/TimedActions/ISSwitchVehicleSeat'
require 'ISUI/ISPanel'
require 'ISUI/ISCollapsableWindow'
require 'ISUI/ISButton'
require 'TimedActions/ISTimedActionQueue'
VCD = { state='idle', speed=0, message=getText('UI_VCD_001'), elapsed=0 }
local D,M,S,R,W,F,U=VCD,VCDMotion,VCDStorage,VCDRampMotion,VCDWalkMath,VCDOnFoot,VCDWinch
local function single() return not isClient() and not isServer() and getNumActivePlayers()==1 end
local function say(text)
    D.message=text
    print('[VCD] '..text)
    VCDNotice.show(getPlayer(),text)
end
local function alive(v) return v and not v:isRemovedFromWorld() and v:getSquare()~=nil end
function D.canControl(player)
    local v=D.carrier
    if not player or not alive(v) then return false end
    if v:isHotwired() or v:isKeysInIgnition() then return true end
    local keyId=v:getKeyId()
    return keyId>=0 and player:getInventory():haveThisKeyId(keyId)~=nil
end
local function transform(v) return v:getWorldTransform(Transform.new()) end
local function origin(v) return transform(v):getOrigin() end
local function checkpoint()
    if not alive(D.carrier) or not alive(D.car) then return end
    local ok,reason=S.write(D.carrier,D.car,D.state,D.z or M.park,D.groundClearance or 0.6)
    if not ok then error('VCD checkpoint: '..tostring(reason)) end
    D.carrier:getModData().VCDWinch=D.winch and {version=1,targetId=D.car:getSqlId(),z=D.z,minZ=D.winch.minZ,connected=true} or nil
    D.car:setPreviouslyMoved(true)
    D.carrier:setPreviouslyMoved(true)
end
local function migrateCarrier(v,force)
    if not alive(v) or v:getZ()~=0 then return end
    if v:getCurrentAbsoluteSpeedKmHour()>0.8 then return end
    if VCDParts then VCDParts.ensure(v) end
    if v:getModData().VCDDrivingRevision~=1 then
        v:setMaxSpeed(60)
        v:setEngineFeature(v:getEngineQuality(),v:getEngineLoudness(),4450)
        v:getModData().VCDDrivingRevision=1
        v:setPreviouslyMoved(true)
    end
    local before=origin(v):y()
    if not force and v:getModData().VCDPhysicsRevision==4 and before>=0.4 then return end
    v:setInitialMass(1400)
    v:updateTotalMass()
    -- Wake/unset static before teleporting out of the belly-on-ground state.
    v:setPhysicsActive(false,false); v:setPhysicsActive(true,true)
    local t=transform(v)
    local o=t:getOrigin()
    if o:y()<0.4 then
        local forward=v:getForwardVector(Vector3f.new())
        local ax,ay,az=M.euler(math.atan2(forward:x(),forward:z()),0)
        v:setAngles(ax,ay,az)
        t=transform(v); o=t:getOrigin()
        o:set(o:x(),0.8,o:z())
        v:setWorldTransform(t)
    end
    v:getModData().VCDPhysicsRevision=4
    v:setPreviouslyMoved(true)
    print('[VCD] carrier repair: mass='..v:getMass()..' height='..before..' -> '..origin(v):y())
end
local function needsExitPath()
    if D.walk then return true end
    local p=getPlayer()
    return D.state=='locked' and p and ((D.car and p:getVehicle()==D.car) or type(p:getModData().VCDWalk)=='table')
end
local function bedProgress()
    if D.rampVisual and D.rampVisual.vehicle==D.carrier then return D.rampVisual.progress end
    local saved=alive(D.carrier) and D.carrier:getModData().VCDBedProgress
    return type(saved)=='number' and saved==saved and M.clamp(saved,0,1) or 0
end
local function paintRamp()
    local visual=D.rampVisual
    if not visual or not alive(visual.vehicle) then return end
    local part=visual.vehicle:getPartById('VCDRamp')
    if not part then return end
    local pose=R.pose(visual.progress,origin(visual.vehicle):y()+R.deck)
    local bed=part:getScriptPart():getModelById('bed')
    bed:getOffset():set(0,pose.y,pose.z); bed:getRotate():set(pose.angle,0,0)
    part:setModelVisible('open',false); part:setModelVisible('inner',false); part:setModelVisible('outer',false)
    part:setModelVisible('bed',true)
    visual.vehicle:getModData().VCDBedProgress=visual.progress
    U.anchor(visual.vehicle,visual.progress)
end
local function ramp(show,instant)
    if not alive(D.carrier) then return end
    if not show and needsExitPath() then show=true end
    if not D.rampVisual or D.rampVisual.vehicle~=D.carrier then
        D.rampVisual={vehicle=D.carrier,progress=bedProgress(),target=0}
    end
    D.rampVisual.target=show and 1 or 0
    D.carrier:getModData().VCDRampOpen=show
    if instant and D.carrier:getModData().VCDBedProgress==nil then D.rampVisual.progress=D.rampVisual.target end
    if show then
        D.carrier:setPhysicsActive(false,true)
        M.toe=R.point(1,origin(D.carrier):y()+R.deck,R.rear)
    end
    paintRamp()
end
local function rampMoving()
    return D.rampVisual and D.rampVisual.vehicle==D.carrier
        and D.rampVisual.progress~=D.rampVisual.target
end
local function updateRamp()
    if needsExitPath() and D.rampVisual and D.rampVisual.target==0 then ramp(true) end
    if not rampMoving() or not alive(D.carrier) or isGamePaused() or D.walk or not D.canControl(getPlayer()) then return end
    local v=D.rampVisual
    v.progress=R.step(v.progress,v.target,getGameTime():getRealworldSecondsSinceLastUpdate())
    paintRamp()
    if v.progress==0 and v.target==0 and (D.state=='locked' or D.state=='idle') and not D.blockedTarget and not needsExitPath() then
        D.carrier:setPhysicsActive(false,false); D.carrier:setPhysicsActive(true,true)
    end
end
local function localPosition(v,carrier)
    local t=transform(carrier)
    local q=Vector3f.new(v:getX()-carrier:getX(),0,v:getY()-carrier:getY())
    local base=t:getOrigin()
    q:set(q:x()+base:x(),origin(v):y(),q:z()+base:z())
    t:inverse(); t:transform(q)
    return q
end
local function place(car,carrier,z,y,pitch,copyRotation)
    local parent=transform(carrier)
    local point=Vector3f.new(0,y,z)
    parent:transform(point)
    local base=parent:getOrigin()
    local wx,wy=carrier:getX()+point:x()-base:x(),carrier:getY()+point:z()-base:z()
    if not getCell():getGridSquare(math.floor(wx),math.floor(wy),0) then return false end
    local t
    if copyRotation then t=transform(carrier)
    else
        local forward=carrier:getForwardVector(Vector3f.new())
        local ax,ay,az=M.euler(math.atan2(forward:x(),forward:z()),pitch)
        car:setAngles(ax,ay,az)
        t=transform(car)
    end
    t:getOrigin():set(point)
    -- A static Bullet body ignores teleportVehicle. Keep the body dynamic but asleep,
    -- matching the game's own ISVehicleAngles positioning tool.
    car:setPhysicsActive(false,false)
    car:setWorldTransform(t)
    -- Keep logical coordinates in sync until the next native physics readback.
    car:setX(wx); car:setY(wy)
    car:setCurrentSquareFromPosition()
    car:setPreviouslyMoved(true)
    return true
end
local function placeCargo(car,carrier)
    local cy=origin(carrier):y()
    local z,y,pitch=R.cargo(bedProgress(),cy+R.deck,M.park,D.groundClearance or 0.6)
    z,y,pitch=R.support(z,y,pitch,bedProgress(),cy+R.deck,D.cargoProfile and D.cargoProfile.wheels)
    return place(car,carrier,z,y-cy,pitch,false)
end
local function arm()
    local p=getPlayer()
    if not alive(D.carrier) then return end
    local candidate=p:getVehicle()
    if not alive(candidate) or candidate==D.carrier or candidate:getDriver()~=p then return end
    if D.walk or D.winch or D.exitPending or D.enterPending then return end
    if D.state~='idle' then say(getText('UI_VCD_002')); return end
    if D.carrier:getCurrentAbsoluteSpeedKmHour()>0.5 or candidate:getCurrentAbsoluteSpeedKmHour()>15 then return end
    migrateCarrier(D.carrier)
    if D.carrier:getUpVectorDot()<0.98 then say(getText('UI_VCD_003')); return end
    local pos=localPosition(candidate,D.carrier)
    local cf=D.carrier:getForwardVector(Vector3f.new()); local vf=candidate:getForwardVector(Vector3f.new())
    local contact=R.point(1,origin(D.carrier):y()+R.deck,R.rear)
    if math.abs(pos:x())>0.85 or pos:z() < contact-6 or pos:z()>R.pose(1,origin(D.carrier):y()+R.deck).z or cf:dot(vf)<0.85 then
        return
    end
    local profile=VCDCargo.profile(candidate)
    if not profile then
        if D.rejectedCar~=candidate then say(getText('UI_VCD_004')); D.rejectedCar=candidate end
        return
    end
    local ground=origin(candidate):y()
    if candidate~=D.car then
        local rebound=S.bind(D.carrier,D.car,candidate,ground)
        if not rebound then say(getText('UI_VCD_005')); return end
        D.car=candidate; D.departing=nil; D.seatWatch=nil
    end
    D.cargoProfile=profile
    local pathZ=M.clamp(R.pathAtWorldZ(pos:z(),origin(D.carrier):y()+R.deck),M.start,M.park)
    local saved,reason=S.write(D.carrier,D.car,'approach',pathZ,ground)
    if not saved then say(getText('UI_VCD_006')); return end
    D.state='approach'; D.speed=0; D.z=pathZ
    VCDCargo.calibrate(profile,ground)
    D.groundClearance=ground
    D.car:getModData().VCDGround=D.groundClearance
    D.car:getModData().VCDHeld=true
    checkpoint()
    D.carrier:setPhysicsActive(false,true)
    ramp(true)
    say(getText('UI_VCD_007'))
end
local function prepareWinchUnload()
    if D.carrier:getCurrentAbsoluteSpeedKmHour()>.5 or D.carrier:getUpVectorDot()<.98 then say(getText('UI_VCD_008'));return false end
    if rampMoving() or bedProgress()<1 then say(getText('UI_VCD_009'));return false end
    for seat=0,D.car:getScript():getPassengerCount()-1 do
        if D.car:getCharacter(seat) then say(getText('UI_VCD_010'));return false end
    end
    U.anchor(D.carrier,bedProgress())
    if not U.connected(D.carrier,D.car) and not U.attach(D.carrier,D.car,getPlayer()) then
        say(getText('UI_VCD_011'));return false
    end
    local limit=R.rear-((D.cargoProfile and D.cargoProfile.wheelbase) or M.wheelbase)/2-.75
    local saved=D.carrier:getModData().VCDWinchGroundZ
    if type(saved)=='number' and saved<limit and saved>=-12 then limit=saved end
    D.z=M.park;D.speed=0;D.winch={motor=0,minZ=limit};D.car:getModData().VCDHeld=true
    U.paint(D.carrier,D.car,true)
    return true
end
local function toggle()
    if D.walk then say(getText('UI_VCD_012')); return end
    if D.state=='ramp' and D.z>=M.park-0.08 and math.abs(D.speed)<0.05 then
        if D.winch then D.carrier:getModData().VCDWinchGroundZ=D.winch.minZ;U.detach(D.carrier,D.car);U.paint(D.carrier,nil,false);D.winch=nil end
        D.state='locked'; D.speed=0
        migrateCarrier(D.carrier)
        D.carrier:setPhysicsActive(false,true); ramp(true)
        if bedProgress()==0 and not rampMoving() and not needsExitPath() then D.carrier:setPhysicsActive(true,true) end
        checkpoint()
        say(getText('UI_VCD_013'))
    elseif D.state=='locked' then
        if D.carrier:getCurrentAbsoluteSpeedKmHour()>0.5 then say(getText('UI_VCD_014')); return end
        local remote=getPlayer():getVehicle()~=D.car or D.car:getDriver()~=getPlayer()
        if remote and not prepareWinchUnload() then return end
        if D.carrier:getUpVectorDot()<0.98 then say(getText('UI_VCD_015')); return end
        D.carrier:setPhysicsActive(false,true); D.state='ramp'; ramp(true)
        checkpoint()
        say(D.winch and getText('UI_VCD_016') or getText('UI_VCD_017'))
    else say(getText('UI_VCD_018')) end
end
local function toggleRamp()
    if not alive(D.carrier) then say(getText('UI_VCD_019')); return end
    if D.carrier:getCurrentAbsoluteSpeedKmHour()>0.5 then say(getText('UI_VCD_020')); return end
    if rampMoving() then say(getText('UI_VCD_021')); return end
    if D.winch then say(getText('UI_VCD_022')); return end
    local show=not D.rampVisual or D.rampVisual.target==0
    if not show and (needsExitPath() or D.state=='ramp') then
        say(getText('UI_VCD_023')); return
    end
    if not show and D.state=='approach' then
        D.state='idle'; D.speed=0
        if alive(D.car) then D.car:getModData().VCDHeld=nil; D.car:setPhysicsActive(true,true) end
        checkpoint()
    end
    D.carrier:setPhysicsActive(false,true)
    ramp(show)
    say(show and getText('UI_VCD_024') or getText('UI_VCD_025'))
end
local function releaseGroundLoading()
    if D.state~='approach' then
        local front=(D.cargoProfile and D.cargoProfile.wheelbase or M.wheelbase)/2+.35
        for _,wheel in ipairs(D.cargoProfile and D.cargoProfile.wheels or {}) do if wheel.z+wheel.radius>front then front=wheel.z+wheel.radius end end
        if D.state~='ramp' or D.winch or D.z+front>R.rear-.08 then return false end
    end
    D.state='idle';D.speed=0;D.departing=true;D.departingReady=false
    if alive(D.car) then D.car:getModData().VCDHeld=nil;U.release(D.car);D.car:setPhysicsActive(true,true) end
    checkpoint()
    return true
end
local function attachWinch()
    local p=getPlayer()
    if alive(D.car) and not D.car:getDriver() then releaseGroundLoading() end
    if D.state=='locked' and alive(D.carrier) and alive(D.car) and not D.walk then
        if prepareWinchUnload() then checkpoint();say(getText('UI_VCD_026')) end
        return
    end
    if not alive(D.carrier) or D.state~='idle' or D.walk or D.winch then say(getText('UI_VCD_027'));return end
    if rampMoving() or bedProgress()<1 or D.carrier:getCurrentAbsoluteSpeedKmHour()>.5 then say(getText('UI_VCD_028'));return end
    if D.carrier:getTowingPartner() then say(getText('UI_VCD_029'));return end
    local best,distance,profile=nil,1e9,nil
    local it=getCell():getVehicles():iterator()
    while it:hasNext() do
        local v=it:next()
        if alive(v) and v~=D.carrier and not v:getTowingPartner() and not v:getDriver() then
            local pos=localPosition(v,D.carrier)
            local cargo=VCDCargo.profile(v)
            local dot=D.carrier:getForwardVector(Vector3f.new()):dot(v:getForwardVector(Vector3f.new()))
            local occupied=false
            for seat=0,v:getScript():getPassengerCount()-1 do if v:getCharacter(seat) then occupied=true end end
            if cargo and not occupied and math.abs(pos:x())<.9 and pos:z()<R.front-2 and pos:z()>-14 and dot>.9 and v:attachmentExist('trailerfront') then
                local d=pos:x()^2+pos:z()^2
                if d<distance then best,distance,profile=v,d,cargo end
            end
        end
    end
    if not best then say(getText('UI_VCD_030'));return end
    local ground=origin(best):y()
    local ok=S.bind(D.carrier,D.car,best,ground)
    if not ok then say(getText('UI_VCD_031'));return end
    D.car=best;D.cargoProfile=profile;VCDCargo.calibrate(profile,ground);D.groundClearance=ground
    local pos=localPosition(best,D.carrier)
    D.z=M.clamp(R.pathAtWorldZ(pos:z(),origin(D.carrier):y()+R.deck),-12,M.park)
    U.anchor(D.carrier,bedProgress())
    if not U.attach(D.carrier,best,p) then say(getText('UI_VCD_032'));return end
    D.state='ramp';D.speed=0;D.winch={motor=0,minZ=D.z};D.car:getModData().VCDHeld=true
    U.paint(D.carrier,D.car,true);checkpoint()
    say(getText('UI_VCD_033'))
end
local function winchMotor(direction)
    if D.state=='locked' and direction~=0 then say(getText('UI_VCD_034'));return end
    if not D.winch or not U.connected(D.carrier,D.car) then say(getText('UI_VCD_035'));return end
    if D.walk or rampMoving() or bedProgress()<1 or D.carrier:getCurrentAbsoluteSpeedKmHour()>.5 then say(getText('UI_VCD_036'));return end
    D.winch.motor=direction
    say(direction==0 and getText('UI_VCD_037') or (direction>0 and getText('UI_VCD_038') or getText('UI_VCD_039')))
end
local function detachWinch()
    if not D.winch then return end
    if D.state=='locked' then U.detach(D.carrier,D.car);U.paint(D.carrier,nil,false);D.winch=nil;checkpoint();say(getText('UI_VCD_040'));return end
    if D.z>(D.winch.minZ or M.start)+.05 then say(getText('UI_VCD_041'));return end
    U.detach(D.carrier,D.car);U.paint(D.carrier,nil,false);D.winch=nil
    D.state='idle';D.speed=0;D.departing=true;D.departingReady=false;D.car:getModData().VCDHeld=nil;D.car:setPhysicsActive(true,true);checkpoint()
    say(getText('UI_VCD_042'))
end
local function input(name) return isKeyDown(getCore():getKey(name)) end
local function tick()
    if not single() then return end
    if D.state=='idle' then
        if D.rampVisual and D.rampVisual.target==1 and alive(D.carrier) then
            D.carrier:setPhysicsActive(false,true)
            if D.departing then
                if not input('Forward') then D.departingReady=true end
                if D.departingReady and getPlayer() and getPlayer():getVehicle()==D.car and input('Forward') then D.departing=nil end
            end
            if not D.departing or (getPlayer() and getPlayer():getVehicle()~=D.car) then arm() end
        end
        if D.state=='idle' then return end
    end
    if D.state=='waiting' then return end
    if not alive(D.car) or not alive(D.carrier) then
        if alive(D.car) then D.car:setPhysicsActive(false,false) end
        if alive(D.carrier) then D.carrier:setPhysicsActive(false,true) end
        D.state='waiting'; D.speed=0
        say(getText('UI_VCD_043')); return
    end
    local p=getPlayer()
    if D.winch and not U.connected(D.carrier,D.car) then
        U.release(D.car);U.paint(D.carrier,nil,false);D.winch=nil;D.speed=0
        say(getText('UI_VCD_044'))
    end
    if D.state=='approach' and p:getVehicle()~=D.car and not D.winch then releaseGroundLoading();return end
    if D.state=='approach' then
        D.carrier:setPhysicsActive(false,true)
        local pos=localPosition(D.car,D.carrier)
        if math.abs(pos:x())>0.8 then
            releaseGroundLoading(); D.carrier:setPhysicsActive(false,true)
            say(getText('UI_VCD_045')); return
        end
        if pos:z()>=R.point(1,origin(D.carrier):y()+R.deck,R.rear)-3.0 then
            D.state='ramp'; D.z=M.clamp(R.pathAtWorldZ(pos:z(),origin(D.carrier):y()+R.deck),M.start,M.park); D.speed=0
            say(getText('UI_VCD_046'))
        else return end
    end
    if D.state=='locked' then
        if bedProgress()>0 or rampMoving() or needsExitPath() then D.carrier:setPhysicsActive(false,true) end
        if not placeCargo(D.car,D.carrier) then
            D.carrier:setPhysicsActive(false,true)
            if not D.blockedTarget then say(getText('UI_VCD_047')) end
            D.blockedTarget=true
            return
        end
        if D.blockedTarget then
            D.blockedTarget=nil
            if bedProgress()==0 and not rampMoving() and not needsExitPath() then D.carrier:setPhysicsActive(false,false); D.carrier:setPhysicsActive(true,true) end
            say(getText('UI_VCD_048'))
        end
        checkpoint()
        return
    end
    D.carrier:setPhysicsActive(false,true)
    local dt=getGameTime():getRealworldSecondsSinceLastUpdate()
    local drive=p:getVehicle()==D.car and D.car:getDriver()==p
    local blocked=UIManager.isMouseOverInventory() or isGamePaused()
    local rampReady=D.rampVisual and D.rampVisual.progress==1 and D.rampVisual.target==1
    local gas=drive and not blocked and ((input('Forward') and 1 or 0)-(input('Backward') and 1 or 0)) or 0
    if not rampReady then gas=0 end
    if D.winch then
        if not D.canControl(p) or D.walk or isGamePaused() or not rampReady or p:isDead() or (p:getX()-D.carrier:getX())^2+(p:getY()-D.carrier:getY())^2>225 then D.winch.motor=0 end
        D.speed=U.speed*D.winch.motor
        D.z=M.clamp(D.z+D.speed*M.clamp(dt,0,.05),D.winch.minZ or M.start,M.park)
        if D.z==(D.winch.minZ or M.start) or D.z==M.park then D.winch.motor=0;D.speed=0 end
        U.release(D.car)
    else
        D.z,D.speed=M.step(D.z,D.speed,gas,not drive or not rampReady or isKeyDown(Keyboard.KEY_SPACE),dt)
    end
    local carrierY=origin(D.carrier):y()
    local z,y,pitch=R.drive(D.z,carrierY+R.deck,D.groundClearance,(D.cargoProfile and D.cargoProfile.wheelbase) or M.wheelbase)
    z,y,pitch=R.support(z,y,pitch,bedProgress(),carrierY+R.deck,D.cargoProfile and D.cargoProfile.wheels)
    if not place(D.car,D.carrier,z,y-carrierY,pitch,false) then D.speed=0; return end
    if D.winch then U.hold(D.car);U.refresh(D.carrier,D.car,p);U.paint(D.carrier,D.car,true) end
    if not D.winch and D.z<=M.start+0.001 and gas<0 then
        D.car:setPhysicsActive(true,true); D.carrier:setPhysicsActive(true,true)
        D.car:getModData().VCDHeld=nil; D.state='idle'; D.speed=0; D.departing=true;D.departingReady=false
        D.carrier:setPhysicsActive(false,true)
        say(getText('UI_VCD_049'))
    end
    checkpoint()
end
local function guarded(fn)
    local ok,err=pcall(fn)
    if not ok then
        D.state='fault'
        say(getText('UI_VCD_050')..tostring(err))
    end
    return ok
end
-- Boarding support applies only to the active carrier and its bound cargo.
local function accessPoint(v,side)
    local t=transform(v)
    local q=Vector3f.new(side*(v==D.carrier and 2.6 or 2.2),0,v==D.carrier and 2.5 or 0)
    t:transform(q)
    local base=t:getOrigin()
    local x,y=v:getX()+q:x()-base:x(),v:getY()+q:z()-base:z()
    local sq=getCell():getGridSquare(math.floor(x),math.floor(y),0)
    if not sq or not sq:isFree(false) then return nil end
    local vs=getCell():getVehicles():iterator()
    while vs:hasNext() do
        local other=vs:next()
        if other~=D.car and other~=D.carrier then
            local d=(other:getX()-x)^2+(other:getY()-y)^2
            if d<16 then return nil end
        end
    end
    return {x=x,y=y,sq=sq}
end
local function groundAtSeat(v,seat)
    if v==D.carrier then return VCDSeatAccess.ground(v,seat) end
    local outside=v:getPassengerPosition(seat,'outside')
    local x=outside and outside:getOffset():x() or (seat==1 and -1 or 1)
    return accessPoint(v,x<0 and -1 or 1)
end
local function clearBoarding(p)
    ISTimedActionQueue.clear(p)
    for _,key in ipairs({'bEnteringVehicle','bExitingVehicle','EnterAnimationFinished','ExitAnimationFinished'}) do p:clearVariable(key) end
    p:nullifyAiming()
end
local function seatPoint(v,seat)
    local q=v:getPassengerWorldPos(seat or 0,Vector3f.new())
    if not q or q:x()~=q:x() or q:y()~=q:y() or q:z()~=q:z() or q:z()~=0 then return nil end
    if math.abs(q:x()-v:getX())>6 or math.abs(q:y()-v:getY())>6 then return nil end
    local sq=getCell():getGridSquare(math.floor(q:x()),math.floor(q:y()),0)
    if not sq then return nil end
    return {x=q:x(),y=q:y(),sq=sq}
end
local function setPlayerGround(p,point)
    p:setX(point.x); p:setY(point.y); p:setZ(0)
    p:setNextX(point.x); p:setNextY(point.y)
    p:setLastX(point.x); p:setLastY(point.y); p:setLastZ(0)
    p:setCurrent(point.sq)
    p:setLast(point.sq)
end
local function traceSeat(label,v,p)
    local o=origin(v)
    print('[VCD-seat] '..label..' player='..p:getX()..','..p:getY()..','..p:getZ()
        ..' vehicle='..v:getX()..','..v:getY()..','..v:getZ()
        ..' physics='..o:x()..','..o:y()..','..o:z()
        ..' seat='..tostring(v:getSeat(p))..' driver='..tostring(v:getDriver()==p)..' blocked='..tostring(p:isBlockMovement())..' ignore='..tostring(p:getIgnoreMovement())..' active='..tostring(v:isPhysicsActive())..' engine='..tostring(v:isEngineRunning())..' mass='..v:getMass())
end
local function watchSeat()
    local w=D.seatWatch
    if not w or D.exitPending then return end
    local p=getPlayer()
    if not p or p:getVehicle()~=w.vehicle then D.seatWatch=nil; return end
    local point=seatPoint(w.vehicle,w.vehicle:getSeat(p))
    if not point then
        traceSeat('invalid-seat',w.vehicle,p)
        clearBoarding(p)
        if w.vehicle:exit(p) then
            F.reset(p)
            setPlayerGround(p,w.ground)
            triggerEvent('OnExitVehicle',p)
            w.vehicle:setPhysicsActive(false,true)
            D.state='fault'
            say(getText('UI_VCD_051'))
        end
        D.seatWatch=nil
        return
    end
    setPlayerGround(p,point)
    w.frames=w.frames+1
    if w.frames==1 or w.frames==60 or w.frames==180 then traceSeat('frame-'..w.frames,w.vehicle,p) end
end
local function walkWorld(v,x,z)
    local t=transform(v); local q=Vector3f.new(x,0,z); t:transform(q)
    local o=t:getOrigin()
    return v:getX()+q:x()-o:x(),v:getY()+q:z()-o:z()
end
local function walkLocal(p,v)
    local t=transform(v); local o=t:getOrigin()
    local x,y=p:getX(),p:getY()
    local nx,ny=p:getNextX(),p:getNextY()
    if (nx-x)^2+(ny-y)^2<0.25 then x,y=nx,ny end
    local q=Vector3f.new(o:x()+x-v:getX(),o:y(),o:z()+y-v:getY())
    t:inverse(); t:transform(q)
    return q:x(),q:z()
end
local function applyWalk(p,w,initial)
    local longitudinal,height=R.point(bedProgress(),origin(w.vehicle):y()+R.deck,w.z)
    local x,y=walkWorld(w.vehicle,w.x,longitudinal)
    local sq=getCell():getGridSquare(math.floor(x),math.floor(y),0)
    if not sq then return false end
    height=M.clamp(height,0,10)/2.44949
    p:setbClimbing(true); p:setCollidable(false); p:setIgnoreContextKey(true)
    p:setBlockMovement(false); p:setIgnoreMovement(false)
    p:setbFalling(false); p:setFallTime(0); p:setLastFallSpeed(0); p:clearFallDamage()
    p:setX(x); p:setY(y); p:setZ(height); p:setLlz(height); p:setLastZ(height)
    p:setNextX(x); p:setNextY(y)
    p:setCurrent(sq); p:setLast(sq)
    if initial then p:setLastX(x); p:setLastY(y) end
    p:getModData().VCDWalk={version=1,carrierId=w.vehicle:getSqlId(),x=w.x,z=w.z,
        collidable=w.collidable,climbing=w.climbing,ignoreContext=w.ignoreContext,
        blocked=w.blocked,groundX=w.ground.x,groundY=w.ground.y}
    return true
end
local function endWalk(p,ground,fold)
    local w=D.walk
    if not w or w.player~=p then return end
    D.walk=nil; p:getModData().VCDWalk=nil
    p:setbClimbing(w.climbing); p:setCollidable(w.collidable); p:setIgnoreContextKey(w.ignoreContext)
    p:setBlockMovement(w.blocked)
    p:setbFalling(false); p:setFallTime(0); p:setLastFallSpeed(0); p:clearFallDamage()
    if ground then setPlayerGround(p,ground); p:setLlz(0) end
    if p:getVehicle() then p:setCollidable(false); p:setZ(0); p:setLlz(0) end
    -- Ramp operation is explicit; reaching the ground must not end loading.
end
local function beginWalk(p,restored)
    if not alive(D.carrier) or (D.state~='locked' and D.state~='idle') or D.carrier:getUpVectorDot()<0.98 or bedProgress()<1 then return false end
    local ground=accessPoint(D.carrier,1) or accessPoint(D.carrier,-1)
    if not ground then return false end
    F.reset(p)
    local w={player=p,vehicle=D.carrier,x=D.cargoProfile and M.clamp(D.cargoProfile.width/2+.09,.98,1.16) or .98,z=M.park,
        collidable=p:isCollidable(),climbing=p:isClimbing(),ignoreContext=p:isIgnoreContextKey(),blocked=false,ground=ground}
    if restored then
        w.x=restored.x; w.z=restored.z
        w.collidable=restored.collidable; w.climbing=restored.climbing; w.ignoreContext=restored.ignoreContext
        w.blocked=false
    end
    D.walk=w; D.seatWatch=nil
    D.walkWaitSince=nil; p:setBlockMovement(false)
    D.carrier:setPhysicsActive(false,true)
    ramp(true,restored~=nil)
    if not applyWalk(p,w,true) then endWalk(p,ground,false); return false end
    return true
end
function D.emergencyWalkExit()
    local w=D.walk
    if not w then
        local p=getPlayer(); local saved=p and p:getModData().VCDWalk
        if type(saved)=='table' and alive(D.carrier) then
            local ground=accessPoint(D.carrier,1) or accessPoint(D.carrier,-1)
            if not ground then return false end
            p:setbClimbing(saved.climbing==true); p:setCollidable(saved.collidable~=false)
            p:setIgnoreContextKey(saved.ignoreContext==true); p:getModData().VCDWalk=nil
            p:setBlockMovement(false); p:setIgnoreMovement(false); D.walkWaitSince=nil
            setPlayerGround(p,ground); p:setLlz(0)
        end
        return true
    end
    local ground=accessPoint(w.vehicle,1) or accessPoint(w.vehicle,-1)
    if not ground then say(getText('UI_VCD_052')); return false end
    endWalk(w.player,ground,true)
    return true
end
local function updateWalk(p)
    if not single() or p~=getPlayer() then return end
    local saved=p:getModData().VCDWalk
    if not D.walk and type(saved)=='table' and p:getVehicle() then
        p:setbClimbing(saved.climbing==true); p:setIgnoreContextKey(saved.ignoreContext==true)
        p:setCollidable(false); p:setBlockMovement(false); p:getModData().VCDWalk=nil
        return
    end
    if not D.walk and type(saved)=='table' and saved.version==1 and not p:getVehicle() then
        local valid=type(saved.x)=='number' and saved.x==saved.x and math.abs(saved.x)<=1.2
            and type(saved.z)=='number' and saved.z==saved.z and saved.z>=-8.2 and saved.z<=1.4
            and type(saved.collidable)=='boolean' and type(saved.climbing)=='boolean' and type(saved.ignoreContext)=='boolean'
        if not valid then
            p:setbClimbing(false); p:setCollidable(true); p:setIgnoreContextKey(false); p:setBlockMovement(false)
            p:setZ(0); p:getModData().VCDWalk=nil; return
        end
        if alive(D.carrier) and saved.carrierId==D.carrier:getSqlId() and (D.state=='locked' or D.state=='idle') then
            if beginWalk(p,saved) then say(getText('UI_VCD_053')) end
        else
            -- Hold the character until the carrier's save record is loaded.
            D.walkWaitSince=D.walkWaitSince or getTimestampMs()
            p:setbClimbing(true); p:setFallTime(0); p:setLastFallSpeed(0); p:setBlockMovement(true)
            if getTimestampMs()-D.walkWaitSince>10000 then
                p:setbClimbing(saved.climbing); p:setCollidable(saved.collidable); p:setIgnoreContextKey(saved.ignoreContext)
                p:setBlockMovement(false); p:setIgnoreMovement(false); p:setZ(0); p:setLlz(0)
                local sq=getCell():getGridSquare(math.floor(p:getX()),math.floor(p:getY()),0)
                if sq then setPlayerGround(p,{x=p:getX(),y=p:getY(),sq=sq}) end
                p:getModData().VCDWalk=nil; D.walkWaitSince=nil
                say(getText('UI_VCD_054'))
            end
            return
        end
    end
    -- Enter support from the ground at the lowered bed's toe, not only after exiting cargo.
    if not D.walk and not p:getVehicle() and not p:isDead() and p:getZ()==0 and alive(D.carrier)
        and (D.state=='locked' or D.state=='idle') and bedProgress()==1 and not rampMoving() then
        local x,z=walkLocal(p,D.carrier)
        local tail=R.point(1,origin(D.carrier):y()+R.deck,R.rear)
        if math.abs(x)<=1.08 and z>=tail+.015 and z<=tail+.50 then
            local restored={x=x,z=M.clamp(R.unproject(1,origin(D.carrier):y()+R.deck,z),R.rear+.03,R.rear+.65),
                climbing=p:isClimbing(),collidable=p:isCollidable(),ignoreContext=p:isIgnoreContextKey()}
            beginWalk(p,restored)
        end
    end
    local w=D.walk
    if not w or w.player~=p then return end
    if p:getVehicle() then endWalk(p,nil,false); return end
    if p:isDead() then endWalk(p,nil,true); return end
    if not alive(w.vehicle) then
        local sq=getCell():getGridSquare(math.floor(w.ground.x),math.floor(w.ground.y),0)
        if sq then w.ground.sq=sq; endWalk(p,w.ground,false) end
        return
    end
    w.vehicle:setPhysicsActive(false,true)
    if w.vehicle:getUpVectorDot()<0.95 then D.emergencyWalkExit(); return end
    local x,z=walkLocal(p,w.vehicle)
    local motion=p:getDeferredMovement(Vector2.new())
    local dx,dy=motion:getX(),motion:getY()
    if dx==dx and dy==dy and dx*dx+dy*dy>0.00000001 and dx*dx+dy*dy<0.04 and not D.enterPending then
        local longitudinal=R.point(bedProgress(),origin(w.vehicle):y()+R.deck,w.z)
        local wx,wy=walkWorld(w.vehicle,w.x,longitudinal)
        local t=transform(w.vehicle); local o=t:getOrigin()
        local q=Vector3f.new(o:x()+wx+dx-w.vehicle:getX(),o:y(),o:z()+wy+dy-w.vehicle:getY())
        t:inverse(); t:transform(q)
        x,z=q:x(),q:z()
    end
    local open=D.rampVisual and D.rampVisual.progress==1 and D.rampVisual.target==1
    z=R.unproject(bedProgress(),origin(w.vehicle):y()+R.deck,z)
    local nx,nz,ground=W.constrain(x,z,w.x,w.z,D.state=='locked' and M.park or nil,open,R.rear,D.cargoProfile,R.front-.2)
    local oldX,oldZ=w.x,w.z
    w.x,w.z=nx,nz
    if not applyWalk(p,w,false) then w.x,w.z=oldX,oldZ; applyWalk(p,w,false); return end
    if ground then
        local sq=getCell():getGridSquare(math.floor(p:getX()),math.floor(p:getY()),0)
        endWalk(p,{x=p:getX(),y=p:getY(),sq=sq},true)
        say(getText('UI_VCD_055'))
    end
end
local function queueExit(p,v,complete)
    if D.exitPending or D.enterPending then return end
    clearBoarding(p)
    local action
    local needsCarrier=v==D.car and D.state=='locked'
    action=VCDExitAction:new(p,v,
        function()
            if needsCarrier and (not alive(D.carrier) or D.state~='locked' or D.carrier:getUpVectorDot()<0.98) then return false end
            return not alive(D.carrier) or D.carrier:getCurrentAbsoluteSpeedKmHour()<=0.8
        end,
        function() guarded(complete) end,
        function() if D.exitPending==action then D.exitPending=nil end end,
        function() say(getText('UI_VCD_056')) end)
    D.exitPending=action
    local seat=v:getSeat(p)
    if v~=D.carrier then VCDCargoDoors.open(p,v,seat) end
    ISTimedActionQueue.add(action)
    if v~=D.carrier then VCDCargoDoors.close(p,v,seat) end
end
local function access(which,seatHint)
    if D.exitPending or D.enterPending then return end
    local p=getPlayer()
    local current=p:getVehicle()
    if current then
        if current~=D.car and current~=D.carrier then say(getText('UI_VCD_057')); return end
        local wasMoving=current:getCurrentAbsoluteSpeedKmHour()>0.8 or math.abs(D.speed)>0.05
        if current==D.car then releaseGroundLoading() end
        if wasMoving then say(getText('UI_VCD_058')); return end
        if current==D.car and D.state~='idle' and D.state~='locked' then
            if D.state=='ramp' and D.z>=M.park-0.08 then toggle()
            else say(getText('UI_VCD_059')); return end
        end
        if current==D.car and D.state~='idle' and D.state~='locked' then return end
        if alive(D.carrier) and D.carrier:getCurrentAbsoluteSpeedKmHour()>0.8 then say(getText('UI_VCD_060')); return end
        if current==D.car and D.state=='locked' then
            if bedProgress()<1 or rampMoving() then ramp(true); say(getText('UI_VCD_061')); return end
            if D.carrier:getUpVectorDot()<0.98 then say(getText('UI_VCD_062')); return end
            if not accessPoint(D.carrier,1) and not accessPoint(D.carrier,-1) then say(getText('UI_VCD_063')); return end
            queueExit(p,current,function()
                if not current:exit(p) then say(getText('UI_VCD_064')); return end
                if not beginWalk(p) then
                    local safe=accessPoint(D.carrier,1) or accessPoint(D.carrier,-1)
                    if safe then F.reset(p); setPlayerGround(p,safe) end
                    say(getText('UI_VCD_065')); return
                end
                triggerEvent('OnExitVehicle',p); current:updateHasExtendOffsetForExitEnd(p)
                say(getText('UI_VCD_066'))
            end)
            return
        end
        local exitSeat=current:getSeat(p)
        local point=groundAtSeat(current,exitSeat)
        if not point then say(getText('UI_VCD_067')); return end
        queueExit(p,current,function()
            local destination=groundAtSeat(current,exitSeat)
            if not destination then say(getText('UI_VCD_068')); return end
            if not current:exit(p) then say(getText('UI_VCD_069')); return end
            D.seatWatch=nil
            F.reset(p)
            p:setbClimbing(false); p:setCollidable(true); p:setIgnoreContextKey(false)
            p:setLlz(0); p:setbFalling(false); p:setFallTime(0); p:setLastFallSpeed(0)
            setPlayerGround(p,destination)
            D.groundRelease=p
            triggerEvent('OnExitVehicle',p)
            current:updateHasExtendOffsetForExitEnd(p)
            say(getText('UI_VCD_070'))
        end)
        return
    end
    local target=which=='carrier' and D.carrier or D.car
    local seat=(target==D.carrier and seatHint) or 0
    if not alive(target) then say(getText('UI_VCD_071')); return end
    if D.walk and target==D.carrier then say(getText('UI_VCD_072')); return end
    if target==D.carrier and (rampMoving() or bedProgress()>0) then say(getText('UI_VCD_073')); return end
    if target==D.carrier then migrateCarrier(target) end
    if target:getCurrentAbsoluteSpeedKmHour()>0.8 then say(getText('UI_VCD_074')); return end
    if (p:getZ()~=0 and not D.walk) or (p:getX()-target:getX())^2+(p:getY()-target:getY())^2>36 then say(getText('UI_VCD_075')); return end
    if target==D.car and D.state~='idle' and D.state~='locked' then say(getText('UI_VCD_076')); return end
    if target==D.carrier and D.state~='idle' and D.state~='locked' then say(getText('UI_VCD_077')); return end
    if target:isSeatOccupied(seat) or not target:isSeatInstalled(seat) then say(getText('UI_VCD_078')); return end
    clearBoarding(p)
    local ground=groundAtSeat(target,seat)
    if not ground then say(getText('UI_VCD_079')); return end
    local outside=target:getPassengerPosition(seat,'outside')
    if not outside or not seatPoint(target,seat) then say(getText('UI_VCD_080')); return end
    local world=Vector3f.new()
    target:getWorldPos(outside:getOffset(),world)
    local sq=getCell():getGridSquare(math.floor(world:x()),math.floor(world:y()),0)
    if not sq then say(getText('UI_VCD_081')); return end
    local boarding={x=world:x(),y=world:y(),sq=sq}
    local walk=D.walk
    local locked=target==D.car and D.state=='locked'
    local action
    action=VCDEnterAction:new(p,target,
        function()
            return alive(target) and target:isSeatInstalled(seat)
                and (not locked or (alive(D.carrier) and D.state=='locked' and D.carrier:getUpVectorDot()>=0.98))
                and (not alive(D.carrier) or D.carrier:getCurrentAbsoluteSpeedKmHour()<=0.8)
        end,
        function()
            if D.walk then endWalk(p,nil,false) end
            D.seatWatch=nil
            -- Align with the script's outside position before vanilla starts its entry track.
            setPlayerGround(p,boarding)
            traceSeat('before-enter',target,p)
        end,
        function()
            local point=seatPoint(target,seat)
            if not point then return false end
            setPlayerGround(p,point)
            if target==D.carrier or D.state=='idle' then
                target:setPhysicsActive(false,false); target:setPhysicsActive(true,true)
            end
            D.seatWatch={vehicle=target,ground=ground,frames=0}
            traceSeat('after-enter',target,p)
            if seat==0 then say(getText('UI_VCD_082')) else say(getText('UI_VCD_083')) end
            return true
        end,
        function()
            D.seatWatch=nil
            F.reset(p)
            if not (walk and beginWalk(p,walk)) then setPlayerGround(p,ground) end
            say(getText('UI_VCD_084'))
        end,
        function() if D.enterPending==action then D.enterPending=nil end end,seat)
    D.enterPending=action
    if target~=D.carrier then VCDCargoDoors.open(p,target,seat) end
    ISTimedActionQueue.add(action)
    if target~=D.carrier then VCDCargoDoors.close(p,target,seat) end
end
local function cargoAccessActive()
    return alive(D.car) and (D.walk or D.car:getModData().VCDHeld==true or D.state=='approach' or D.state=='ramp' or D.state=='locked')
end
function D.tryUseE(p,hint)
    if not p or not single() or p~=getPlayer() or p:isDead() or isGamePaused()
        or getCore():isDoingTextEntry() or UIManager.isModalVisible() then return false end
    if D.enterPending then
        local now=getTimestampMs()
        if not D.lastUseAt or now-D.lastUseAt>=250 then
            D.lastUseAt=now; ISTimedActionQueue.clear(p)
        end
        return true
    end
    if D.exitPending then return true end
    local current=p:getVehicle()
    if current and current==D.car and D.state=='approach' then releaseGroundLoading() end
    if current and current==D.car and not cargoAccessActive() then return false end
    local target,entrySeat
    if current and (current==D.car or current==D.carrier) then target=current
    elseif current then return false
    else
        local preferred=hint or p:getUseableVehicle()
        if preferred and preferred==D.car and not cargoAccessActive() then return false end
        if not D.walk and preferred and preferred~=D.car and preferred~=D.carrier then return false end
        if not D.walk and preferred==D.carrier and preferred.getUseablePart then
            local part=preferred:getUseablePart(p)
            if part and part:getId()=='EngineDoor' then return false end
        end
        if p:getZ()~=0 and not D.walk then return false end
        local best=1.5*1.5
        for _,which in ipairs({'car','carrier'}) do
            local v=which=='car' and D.car or D.carrier
            if alive(v) and (which~='car' or cargoAccessActive()) and (not D.walk or which=='car') then
                if which=='carrier' then
                    local seat,distance=VCDSeatAccess.nearestSeat(v,p)
                    if seat and distance<best then best=distance;target=v;entrySeat=seat end
                else
                    for _,side in ipairs({-1,1}) do
                        local x,y=walkWorld(v,side*1.05,0)
                        local distance=(p:getX()-x)^2+(p:getY()-y)^2
                        if distance<best then best=distance;target=v;entrySeat=0 end
                    end
                end
            end
        end
    end
    if not target then return D.walk~=nil end
    local now=getTimestampMs()
    if D.lastUseAt and now-D.lastUseAt<250 then return true end
    D.lastUseAt=now
    local seat=entrySeat or 0
    guarded(function() access(target==D.carrier and 'carrier' or 'car',seat) end)
    return true
end
function D.installInteractions()
    VCDInteractionGate.install()
    if D.useHook or not VehicleUtils or not VehicleUtils.OnUseVehicle then return end
    local original=VehicleUtils.OnUseVehicle
    D.useHook=function(p,v)
        if D.tryUseE(p,v) then return end
        return original(p,v)
    end
    Events.OnUseVehicle.Remove(original)
    VehicleUtils.OnUseVehicle=D.useHook
    Events.OnUseVehicle.Add(D.useHook)
    print('[VCD] E interaction bridge ready')
end
Events.OnKeyPressed.Add(function(key)
    local player=getPlayer()
    if D.walk and player and not player:getVehicle() and getCore():isKey('Interact',key) then D.tryUseE(player) end
end)
Events.OnPlayerUpdate.Add(function(p)
    if p~=getPlayer() then return end
    if D.walk and D.walk.player==p and not p:getVehicle() and not p:isDead() then
        -- This event runs before native movement. Do not overwrite the pending step here.
        p:setbClimbing(true); p:setCollidable(false); p:setIgnoreContextKey(true)
        p:setBlockMovement(false); p:setIgnoreMovement(false)
        p:setbFalling(false); p:setFallTime(0); p:setLastFallSpeed(0)
    else guarded(function() updateWalk(p) end) end
end)
local function driverSeat()
    local p=getPlayer()
    if p:getVehicle()==D.carrier then
        if D.carrier:getDriver()==p then say(getText('UI_VCD_085'));return end
        if D.carrier:isSeatOccupied(0) then say(getText('UI_VCD_086'));return end
        clearBoarding(p)
        ISTimedActionQueue.add(ISSwitchVehicleSeat:new(p,0))
        if D.panel then D.panel:setVisible(false) end
    else access('carrier',0) end
end
local function ensureDriveReady()
    local p=getPlayer()
    local ready=alive(D.carrier) and (D.state=='idle' or D.state=='locked') and bedProgress()==0
        and not rampMoving() and not D.winch and not D.walk and p and D.carrier:getDriver()==p
    if not ready then D.driveReady=false;return end
    local dashboard=getPlayerVehicleDashboard and getPlayerVehicleDashboard(p:getPlayerNum())
    if dashboard and dashboard.vehicle~=D.carrier then dashboard:setVehicle(D.carrier) end
    if D.driveReady then return end
    if D.car and U.connected(D.carrier,D.car) then U.detach(D.carrier,D.car) end
    D.carrier:setPhysicsActive(false,false);D.carrier:setPhysicsActive(true,true)
    p:setBlockMovement(false);p:setIgnoreMovement(false)
    if D.panel then D.panel:setVisible(false) end
    D.driveReady=true
    traceSeat('drive-ready',D.carrier,p)
end
local actions={toggle=toggle,ramp=toggleRamp,winchAttach=attachWinch,
    winchIn=function() winchMotor(1) end,winchOut=function() winchMotor(-1) end,winchStop=function() winchMotor(0) end,winchDetach=detachWinch,
    close=function() if D.panel then D.panel:setVisible(false) end end,
    carrier=driverSeat,car=function() access('car') end,
    exit=function() if getPlayer():getVehicle() then access('car') else say(getText('UI_VCD_087')) end end,
    hideDebug=function() getDebugOptions():setBoolean('Animation.Debug',false) end}
local controlledActions={ramp=true,toggle=true,winchAttach=true,winchDetach=true,winchIn=true,winchOut=true,winchStop=true}
function D.command(name)
    if D.exitPending or D.enterPending then return end
    if single() and actions[name] then
        if controlledActions[name] and not D.canControl(getPlayer()) then
            local message=getText('UI_VCD_088')
            say(message)
            return false
        end
        return guarded(actions[name])
    end
end
local scanClock=0
local function scan()
    if not single() or (alive(D.car) and alive(D.carrier) and D.state~='waiting') then return end
    local a,b,selection=S.select(getCell():getVehicles(),D.carrier)
    if selection=='ambiguous' then return end
    if selection=='identity' then
        D.state='fault'; say(getText('UI_VCD_089')); return
    end
    D.carrier,D.car=a,b
    if alive(b) then D.cargoProfile=VCDCargo.profile(b) end
    if alive(a) and not alive(b) then
        local record=S.record(a)
        if not record or record.phase=='idle' then
            migrateCarrier(a);D.state='idle'
            if not D.rampVisual or D.rampVisual.vehicle~=a then ramp(a:getModData().VCDRampOpen==true,true) end
            return
        end
    end
    if not alive(a) or not alive(b) then
        local present=alive(a) and a or (alive(b) and b or nil)
        local record=present and S.record(present)
        if record and record.phase~='idle' then
            if present==a then a:setPhysicsActive(false,true) else b:setPhysicsActive(false,false) end
            if D.state~='waiting' then say(getText('UI_VCD_090')) end
            D.state='waiting'
        end
        return
    end
    if alive(D.car) and alive(D.carrier) then
        migrateCarrier(D.carrier)
        if selection=='paired' or selection=='incomplete' then
            local saved,reason=S.read(a,b)
            if not saved then D.state='fault'; say(getText('UI_VCD_091')); return end
            if saved.phase~='idle' and (a:getX()-b:getX())^2+(a:getY()-b:getY())^2>24*24 then
                D.state='fault'; say(getText('UI_VCD_092')); return
            end
            D.groundClearance=saved.ground; VCDCargo.calibrate(D.cargoProfile,saved.ground); D.z=saved.z; D.speed=0; D.state=saved.phase
            local winchSave=a:getModData().VCDWinch
            if winchSave and winchSave.targetId==b:getSqlId() and (D.state=='ramp' or D.state=='locked') then
                U.hold(a);U.hold(b);U.anchor(a,bedProgress())
                if (U.connected(a,b) and U.refresh(a,b,getPlayer(),true)) or U.attach(a,b,getPlayer()) then D.winch={motor=0,minZ=winchSave.minZ or M.start} end
            end
            if D.state=='locked' then
                if not placeCargo(b,a) then D.state='waiting'; return end
                a:setPhysicsActive(false,false); a:setPhysicsActive(true,true); ramp(a:getModData().VCDRampOpen==true,true)
                say(getText('UI_VCD_093'))
            elseif D.state=='ramp' then
                a:setPhysicsActive(false,true); ramp(true,true)
                local cy=origin(a):y(); local z,y,pitch=R.drive(D.z,cy+R.deck,D.groundClearance,(D.cargoProfile and D.cargoProfile.wheelbase) or M.wheelbase)
                z,y,pitch=R.support(z,y,pitch,bedProgress(),cy+R.deck,D.cargoProfile and D.cargoProfile.wheels)
                if not place(b,a,z,y-cy,pitch,false) then D.state='waiting'; return end
                say(getText('UI_VCD_094'))
            elseif D.state=='approach' then
                a:setPhysicsActive(false,true); ramp(true,true); say(getText('UI_VCD_095'))
            else
                ramp(a:getModData().VCDRampOpen==true,true); say(getText('UI_VCD_096'))
            end
        elseif D.car:getModData().VCDHeld then
            D.groundClearance=D.car:getModData().VCDGround or 0.6
            D.state='fault'
            say(getText('UI_VCD_097'))
        else D.state='idle'; ramp(a:getModData().VCDRampOpen==true,true); say(getText('UI_VCD_098')) end
        local player=getPlayer()
        local occupied=player and player:getVehicle()
        if D.state~='fault' and (occupied==a or occupied==b) and occupied:getDriver()==player then
            local point=seatPoint(occupied)
            local ground=accessPoint(occupied,1) or accessPoint(occupied,-1)
            if point and ground then
                clearBoarding(player); setPlayerGround(player,point)
                D.seatWatch={vehicle=occupied,ground=ground,frames=0}
            end
        end
    end
end
Events.OnTick.Add(function()
    if alive(D.carrier) and not D.winch then U.paint(D.carrier,nil,false) end
    if alive(D.carrier) then guarded(function() VCDCabin.update(D.carrier,getGameTime():getRealworldSecondsSinceLastUpdate()) end) end
    if not D.useHook and single() then D.installInteractions() end
    VCDRadial.install()
    VCDInteractionGate.install()
    VCDMechanicsLifetime.install()
    if VCDDebugMenuCompat then VCDDebugMenuCompat.install() end
    if not guarded(watchSeat) then return end
    local p=getPlayer()
    if D.groundRelease then
        if p==D.groundRelease and not p:getVehicle() and not D.walk then
            p:setBlockMovement(false); p:setIgnoreMovement(false)
            p:setbClimbing(false); p:setCollidable(true); p:setIgnoreContextKey(false)
        end
        D.groundRelease=nil
    end
    if p and not guarded(function() updateWalk(p) end) then return end
    if D.state=='fault' then return end
    if not guarded(updateRamp) then return end
    scanClock=scanClock+1
    D.startFrames=(D.startFrames or 0)+1
    if scanClock>=30 or D.state=='waiting' or D.startFrames<=120 then
        scanClock=0
        if not guarded(scan) or D.state=='fault' then return end
    end
    guarded(tick)
    if D.state~='fault' then guarded(ensureDriveReady) end
end)
function D.showControls(player,vehicle)
    vehicle=vehicle or VCDRadial.nearCarrier(player)
    if not single() or not VCDRadial.isNearby(player,vehicle) then return end
    if vehicle~=D.carrier then
        if D.walk or D.enterPending or D.exitPending or (D.state~='fault' and (D.winch or D.state=='ramp' or D.state=='locked' or rampMoving())) then
            say(getText('UI_VCD_099')); return
        end
        if D.state~='fault' then checkpoint() end
        D.carrier=vehicle;D.car=nil;D.cargoProfile=nil;D.rampVisual=nil
        D.winch=nil;D.state='idle';D.speed=0;D.driveReady=false;D.departing=nil;D.seatWatch=nil;D.blockedTarget=nil
        if not guarded(scan) then return end
    end
    if D.panel then D.panel:setVisible(true);D.panel:bringToTop() end
end
function D.requestCabinEntry(player,vehicle,seat)
    if not single() or player~=getPlayer() or player:getVehicle() then return false end
    if vehicle~=D.carrier then
        D.showControls(player,vehicle)
        if D.panel then D.panel:setVisible(false) end
        if vehicle~=D.carrier then return true end
    end
    guarded(function()access('carrier',seat or 0)end)
    return true
end
local Panel=ISCollapsableWindow:derive('VCDPanel')
function Panel:createChildren()
    self.resizable=false
    ISCollapsableWindow.createChildren(self)
    self:setTitle(getText('UI_VCD_100'))
    self:setInfo(getText('UI_VCD_101'))
    self.moveWithMouse=true
    self.resizable=false
    local top=self:titleBarHeight()+8
    local fontH=getTextManager():getFontHeight(UIFont.Small)
    local buttonH=fontH+12
    local buttonW=self.width-24
    self:setHeight(top+12+7*buttonH+6*8)
    local labels={{'ramp',getText('UI_VCD_102')},{'toggle',getText('UI_VCD_103')},
        {'winchAttach',getText('UI_VCD_104')},{'winchDetach',getText('UI_VCD_105')},
        {'winchIn',getText('UI_VCD_106')},{'winchOut',getText('UI_VCD_107')},
        {'winchStop',getText('UI_VCD_108')}}
    for i,item in ipairs(labels) do
        local command=item[1]
        local row=i-1
        local button=ISButton:new(12,top+row*(buttonH+8),buttonW,buttonH,item[2],self,function() D.command(command) end)
        button:initialise(); self:addChild(button)
    end
end
function Panel:prerender()
    ISCollapsableWindow.prerender(self)
end
Events.OnGameStart.Add(function()
    if not single() then return end
    D.state='idle'; D.car=nil; D.carrier=nil; D.seatWatch=nil; D.blockedTarget=nil; D.startFrames=0; D.rampVisual=nil; D.walk=nil; D.lastUseAt=nil; D.walkWaitSince=nil; D.exitPending=nil; D.enterPending=nil; D.departing=nil; D.winch=nil; D.driveReady=false
    D.installInteractions(); VCDRadial.install()
    local fontH=getTextManager():getFontHeight(UIFont.Small)
    local width=fontH*10
    if width<220 then width=220 end
    if width>getCore():getScreenWidth()-40 then width=getCore():getScreenWidth()-40 end
    local ui=Panel:new(20,60,width,140); ui:initialise(); ui:addToUIManager(); D.panel=ui
    guarded(scan)
    ui:setVisible(false)
end)


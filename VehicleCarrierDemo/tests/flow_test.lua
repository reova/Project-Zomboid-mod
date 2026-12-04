require=function() end
getText=function(k) return k end
local callbacks={}
Events={}
for _,name in ipairs({'OnTick','OnKeyPressed','OnGameStart','OnPlayerUpdate','OnUseVehicle'}) do
    local key=name; Events[key]={Add=function(fn) callbacks[key]=fn end,Remove=function(fn) if callbacks[key]==fn then callbacks[key]=nil end end}
end
ISPanel={derive=function(self,name) local p={}; self.derived=p; return p end}
ISCollapsableWindow=ISPanel
ISCollapsableWindow.createChildren=function(self)self.chromeCreated=true end
local pendingAction,deferExits,deferEntries
ISBaseTimedAction={}
function ISBaseTimedAction:derive(name) local c={Type=name}; c.__index=c; return setmetatable(c,{__index=self}) end
function ISBaseTimedAction:new(character) return setmetatable({character=character},self) end
function ISBaseTimedAction:perform() self.performed=true end
function ISBaseTimedAction:stop() self.stopped=true end
function ISBaseTimedAction:forceComplete() self:perform() end
function ISBaseTimedAction:forceStop() self:stop() end
ISTimedActionQueue={clear=function()
    if pendingAction and not pendingAction.released then pendingAction:stop() end
    pendingAction=nil
end,add=function(a)
    pendingAction=a
    a.action={setBlockMovementEtc=function() end,setOverrideAnimation=function() end,setTime=function(_,n)a.nativeTime=n end,setWaitForFinished=function(_,v)a.waitForFinished=v end,setUseProgressBar=function(_,v)a.progressBar=v end,setCurrentTime=function(_,n)a.progress=n end}
    if not a:isValid() then a:stop(); return end
    a:start()
    local entering=a.Type=='VCDEnterAction'
    if (entering and not deferEntries) or (not entering and not deferExits) then
        if entering then for i=1,90 do if a.released then break end;a:update() end elseif a.Type=='ISSwitchVehicleSeat' then a.character:SetVariable('SwitchSeatAnimationFinished','true');a:update() else a.character:SetVariable('ExitAnimationFinished','true'); a:update() end
    end
end}
local exitEvents,enterEvents=0,0
triggerEvent=function(name) if name=='OnExitVehicle' then exitEvents=exitEvents+1 elseif name=='OnEnterVehicle' then enterEvents=enterEvents+1 end end
Keyboard={KEY_F6=6,KEY_F7=7,KEY_F8=8,KEY_F9=9,KEY_SPACE=32}
UIFont={Small=1}
UIManager={isMouseOverInventory=function() return false end,isModalVisible=function() return false end}
local held={}
function isKeyDown(key) return held[key] or false end
function isGamePaused() return false end
function isClient() return false end
function isServer() return false end
function getNumActivePlayers() return 1 end
function getCore() return {getKey=function(self,k) return k end,isKey=function(self,name,key) return name=='Interact' and key==18 end,isDoingTextEntry=function() return false end} end
local timestamp=1000
function getTimestampMs() return timestamp end
function getGameTime() return {getRealworldSecondsSinceLastUpdate=function() return 1/60 end} end
local function vector(x,y,z)
    local v={a=x or 0,b=y or 0,c=z or 0}
    function v:x() return self.a end; function v:y() return self.b end; function v:z() return self.c end
    function v:set(x,y,z) if type(x)=='table' then self.a,self.b,self.c=x:x(),x:y(),x:z() else self.a,self.b,self.c=x,y,z end return self end
    function v:dot(v) return self.a*v:x()+self.b*v:y()+self.c*v:z() end
    return v
end
Vector3f={new=vector}
Vector2={new=function() return {getX=function(self) return self.x or 0 end,getY=function(self) return self.y or 0 end} end}

Transform={new=function()
    local t={o=vector()}
    function t:getOrigin() return self.o end
    function t:transform(v) v:set(v:x()+self.o:x(),v:y()+self.o:y(),v:z()+self.o:z()) end
    function t:inverse() self.o:set(-self.o:x(),-self.o:y(),-self.o:z()) end
    return t
end}
local player={variables={}}
function player:getX() return self.x or 0 end
function player:getY() return self.y or 0 end
function player:getZ() return self.z or 0 end
player.md={}; player.collidable=true; player.climbing=false; player.ignoreContext=false
function player:getModData() return self.md end
function player:isDead() return false end
function player:isBlockMovement() return self.blocked==true end
function player:setBlockMovement(b) self.blocked=b end
function player:getUseableVehicle() return self.useable end
function player:isCollidable() return self.collidable end; function player:setCollidable(b) self.collidable=b end
function player:isClimbing() return self.climbing end; function player:setbClimbing(b) self.climbing=b end
function player:isIgnoreContextKey() return self.ignoreContext end; function player:setIgnoreContextKey(b) self.ignoreContext=b end
function player:setLlz() end; function player:setbFalling() end; function player:setFallTime() end
function player:setLastFallSpeed() end; function player:clearFallDamage() end
function player:setX(x) self.x=x end
function player:setY(y) self.y=y end
function player:getNextX() return self.intentX or self.x or 0 end
function player:getNextY() return self.intentY or self.y or 0 end
function player:setNextX(x) self.nextX=x; self.intentX=nil end
function player:setNextY(y) self.nextY=y; self.intentY=nil end
function player:getIgnoreMovement() return self.ignoreMovement==true end
function player:setIgnoreMovement(b) self.ignoreMovement=b end
function player:checkActionGroup() self.group=self.car and 'player-vehicle' or 'player' end
function player:setDefaultState() self.pose='idle'; self.actionState='idle' end
function player:spinToZeroAllAnimNodes() self.oldAnimCleared=true end
function player:getActionContext() return {
    getGroup=function() return {getInitialState=function() return 'idle' end} end,
    setCurrentState=function(self,s) player.actionState=s end,
} end
function player:getAdvancedAnimator() return {
    OnAnimDataChanged=function() player.animSet=player.car and 'player-vehicle' or 'player' end,
    setState=function(self,s) player.pose=s end,
} end
function player:setZ(z) self.z=z end
function player:setLastX() end; function player:setLastY() end; function player:setLastZ() end
function player:setCurrent(sq) self.current=sq end; function player:setLast(sq) self.last=sq end
function player:clearVariable(k) self.variables[k]=nil end
function player:ClearVariable(k) self:clearVariable(k) end
function player:SetVariable(k,v) self.variables[k]=v end
function player:GetVariable(k) return self.variables[k] end
function player:triggerMusicIntensityEvent() end
function player:nullifyAiming() end
function player:getPlayerNum() return 0 end
function player:getPrimaryHandItem() return nil end
function player:getSecondaryHandItem() return nil end
function player:DistToSquared(x,y) return (self:getX()-x)^2+(self:getY()-y)^2 end
function getPlayerContextMenu() return nil end
function player:getDeferredMovement(v) v.x=self.rawX or 0; v.y=self.rawY or 0; return v end
function player:getInventory() return {haveThisKeyId=function(_,id) return player.noKey~=true and id==123 and true or nil end} end
function player:Say()error('operation hint invoked audible speech')end
function player:addLineChatElement(text)self.overhead=text;self.overheadCount=(self.overheadCount or 0)+1 end
function player:getVehicle() return self.car end
function getPlayer() return player end
local square={isFree=function() return true end}
local function vehicle(x,y,h)
    local v={x=x,y=y,h=h,md={},anchors={},active=true,part={visibleModels={},setModelVisible=function(self,n,b) self.visibleModels[n]=b end}}
    local models={}
    function v.part:getScriptPart() return {getModelById=function(self,id)
        if not models[id] then
            local r,o=vector(),vector()
            models[id]={getRotate=function() return r end,getOffset=function() return o end}
        end
        return models[id]
    end} end
    function v.part:getInventoryItem() return true end
    function v.part:getDoor() return nil end
    function v.part:getWindow() return nil end
    function v:getScript()
        return {getExtents=function() return vector(self.testWidth or 1.64,1.5,self.testLength or 3.5) end,
            getWheelCount=function() return 4 end,getPassengerCount=function() return 2 end,
            getAttachmentById=function(script,id)
                if not self.anchors[id] then self.anchors[id]=vector() end
                return {getOffset=function() return self.anchors[id] end}
            end,
            getWheel=function(s,i) return {getOffset=function() return vector(0,0,(i<2 and 1 or -1)*(self.testWheelbase or 2.35)/2) end} end}
    end
    function v:getX() return self.x end; function v:getY() return self.y end
    function v:getZ() return 0 end
    function v:getSqlId() return self.sqlId end
    function v:setPreviouslyMoved(b) self.previouslyMoved=b end
    function v:setCurrentSquareFromPosition() self.squareUpdates=(self.squareUpdates or 0)+1 end
    function v:isPhysicsActive() return self.active end
    function v:isHotwired() return self.hotwired==true end
    function v:isKeysInIgnition() return self.ignition==true end
    function v:getKeyId() return self.keyId or 123 end
    function v:setMaxSpeed(n)self.maxSpeed=n end
    function v:setBrakingForce(n)self.brakingForce=n end
    function v:getEngineQuality()return 73 end
    function v:getEngineLoudness()return 110 end
    function v:setEngineFeature(q,l,p)self.engineQuality=q;self.enginePower=p end
    function v:isEngineRunning() return false end
    function v:setInitialMass(m) self.mass=m end
    function v:updateTotalMass() end
    function v:getMass() return self.mass or 1660 end
    function v:getPassengerWorldPos(seat,q) return q:set(self.x+.6,self.y+2.5,self.badSeat and -1 or 0) end
    function v:setX(x) self.x=x end; function v:setY(y) self.y=y end
    function v:getSquare() return square end
    function v:isRemovedFromWorld() return false end
    function v:getWorldTransform(t) t.o:set(self.x,self.h,self.y); return t end
    function v:setWorldTransform(t) self.x,self.h,self.y=t.o:x(),t.o:y(),t.o:z() end
    function v:setAngles() end
    function v:setPhysicsActive(b) self.active=b end
    function v:getForwardVector(v) return v:set(0,0,1) end
    function v:getPartById() return self.part end
    function v:getModData() return self.md end
    function v:getTowingPartner() return self.towing or self.towedBy end
    function v:getVehicleTowing() return self.towing end
    function v:getVehicleTowedBy() return self.towedBy end
    function v:getTowAttachmentSelf() return self.anchor end
    function v:attachmentExist() return true end
    function v:getTowingLocalPos(id,out) return out:set(self.anchors[id] or vector()) end
    function v:getTowedByLocalPos(id,out) return out:set(0,0,(self.testLength or 3.5)/2) end
    function v:addPointConstraint(p,b,a1,b1) self.towing=b;b.towedBy=self;self.anchor=a1;self.attachCalls=(self.attachCalls or 0)+1 end
    function v:breakConstraint()
        if self.towing then self.towing.towedBy=nil;self.towing=nil end
        if self.towedBy then self.towedBy.towing=nil;self.towedBy=nil end
    end
    function v:getDriver() if player.car==self and (player.seat or 0)==0 then return player end end
    function v:getUpVectorDot() return 1 end
    function v:getCurrentAbsoluteSpeedKmHour() return self.speed or 0 end
    function v:enter(seat,p) p.car=self; p.seat=seat; p.collidable=false; p.pose='driving'; p.ignoreMovement=true; return true end
    function v:exit(p) p.car=nil; p.seat=nil; p.collidable=true; return true end
    function v:isSeatOccupied() return self.occupied or false end
    function v:isSeatInstalled() return true end
    function v:setCharacterPosition() end; function v:transmitCharacterPosition() end
    function v:getCharacter() if player.car==self then return player end end
    function v:getPassengerPosition(seat) return {getOffset=function() return vector((seat==1 and -1 or 1)*((self.cabinDoors or (VCD and self==VCD.carrier)) and 1.8 or 1),0,(self.cabinDoors or (VCD and self==VCD.carrier)) and 3.05 or 0) end} end
    function v:isExitBlocked(seat)return self.blockedSeats and self.blockedSeats[seat]==true or false end
    function v:getWorldPos(offset,out) return out:set(self.x+offset:x(),self.y+offset:z(),0) end
    function v:getSeat(p) return p and p.car==self and (p.seat or 0) or 0 end
    function v:switchSeat(p,seat) p.seat=seat end
    function v:playSwitchSeatAnim() end
    function v:onHornStop() end
    function v:getSwitchSeatSound() return nil end
    function v:playPassengerSound() end
    function v:playPassengerAnim(seat,anim) self.lastPassengerAnim=anim end
    function v:updateHasExtendOffsetForExitEnd() end
    return v
end
local car=vehicle(0,-11,.6)
local carrier=vehicle(0,0,.7)
car.sqlId=2; carrier.sqlId=1
local entries={car,carrier}
local vehicles={iterator=function()
    local i=0
    return {hasNext=function() return i<#entries end,next=function() i=i+1; return entries[i] end}
end}
function getCell() return {setDrag=function() end,getGridSquare=function() return square end,getVehicles=function() return vehicles end} end
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/Motion.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/Storage.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/Cargo.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/RampMotion.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/WalkMath.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/OnFoot.lua')
dofile('E:/Steam/steamapps/common/ProjectZomboid/media/lua/client/Vehicles/TimedActions/ISExitVehicle.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Cabin.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Winch.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Radial.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/ExitAction.lua')
dofile('E:/Steam/steamapps/common/ProjectZomboid/media/lua/client/Vehicles/TimedActions/ISEnterVehicle.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/CargoDoors.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/EnterAction.lua')
sendSwitchSeat=function()end
getPlayerData=function()return nil end
dofile('E:/Steam/steamapps/common/ProjectZomboid/media/lua/client/Vehicles/TimedActions/ISSwitchVehicleSeat.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/SeatAccess.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Notice.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/InteractionGate.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/MechanicsLifetime.lua')
dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Demo.lua')
VCD.car,VCD.carrier=car,carrier
player.car=car
local count=0
local function check(b,m) count=count+1; assert(b,m) end
-- Test-only scene arrangement. No creation/reset utility is shipped in the mod.
local function resetFixture()
    if VCD.exitPending or VCD.enterPending then ISTimedActionQueue.clear(player) end
    if VCD.walk then VCD.emergencyWalkExit() end
    if VCD.winch then VCDWinch.detach(VCD.carrier,VCD.car) end
    local a,b=VCD.carrier,VCD.car
    VCD.state='idle';VCD.speed=0;VCD.winch=nil;VCD.departing=nil;VCD.seatWatch=nil;VCD.blockedTarget=nil
    VCD.exitPending=nil;VCD.enterPending=nil
    if a then
        a.speed=0;a.h=.8;a.active=true;a.md.VCDPhysicsRevision=4
        a.md.VCDBedProgress=0;a.md.VCDRampOpen=false;a.md.VCDLink=nil;a.md.VCDWinch=nil
        VCD.rampVisual={vehicle=a,progress=0,target=0}
    end
    if a and b then
        b.x=a.x;b.y=a.y-10;b.h=VCD.groundClearance or .6;b.active=true;b.md.VCDLink=nil;b.md.VCDHeld=nil
        VCDStorage.write(a,b,'idle',VCDMotion.park,b.h)
    end
end
local function key(k) if k==9 then resetFixture() else VCD.command(({[7]='ramp',[8]='toggle'})[k]) end end
local function ticks(n) for i=1,n do callbacks.OnTick() end end
-- Misaligned approach is rejected without freezing either vehicle.
car.x=2; key(7); ticks(365); check(VCD.state=='idle' and car.active and not carrier.active,'open ramp waits for aligned car')
car.x=0; ticks(1); check((VCD.state=='approach' or VCD.state=='ramp') and not carrier.active,'aligned car automatically arms')
check(car.md.VCDHeld==true,'recovery marker')
car.y=-9.2; held.Forward=true; ticks(60)
check(VCD.state=='ramp' and VCD.z>VCDMotion.start,'open ramp automatically captures car')
ticks(365)
check(VCD.state=='ramp' and car.h>.6,'continuous uphill')
held.Forward=false; held[32]=true; ticks(1)
local stopped=VCD.z; ticks(120)
check(VCD.z==stopped and VCD.speed==0,'hold slope')
held[32]=false; held.Forward=true; ticks(1000); held.Forward=false
check(VCD.z==VCDMotion.park and VCD.state=='ramp','park')
key(8)
check(VCD.state=='locked' and not carrier.active and VCD.rampVisual.target==1,'fixed cargo keeps exit ramp open for its driver')
ticks(365)
check(VCD.rampVisual.progress==1 and not carrier.active,'ramp remains deployed while driver stays in loaded car')
VCD.command('exit'); VCD.emergencyWalkExit(); VCD.command('ramp')
ticks(365); check(VCD.state=='locked' and carrier.active,'lock')
check(VCD.rampVisual.progress==0 and not carrier.part.visibleModels.open,'ramp retracted')
player.car=carrier; carrier.x=25; carrier.y=25; ticks(1)
check(math.abs(car.x-25)<.001 and math.abs(car.y-(25+VCDMotion.park))<.001,'cargo follows')
check(VCD.car==car and car.md.VCDHeld,'original object retained')
carrier.speed=10; key(8); check(VCD.state=='locked','moving unlock rejected')
carrier.speed=0; key(8); check(VCD.state=='locked','wrong driver rejected')
player.car=car; key(8); check(VCD.state=='ramp' and not carrier.active,'unlock')
held.Backward=true
for i=1,1500 do ticks(1); if VCD.state=='idle' then break end end
held.Backward=false
check(VCD.rampVisual.target==1 and VCD.rampVisual.progress==1,'unload leaves loading mode ready')
VCD.command('ramp'); ticks(365)
check(VCD.rampVisual.progress==0,'retraction continues after state becomes idle')
check(carrier.part:getScriptPart():getModelById('bed'):getRotate():x()==0,'flatbed level when stowed')
check(carrier.part:getScriptPart():getModelById('bed'):getOffset():z()==VCDRampMotion.front,'flatbed returned to front stops')
check(VCD.state=='idle' and car.active and carrier.active,'unloaded normal physics')
check(car.md.VCDHeld==nil,'marker cleared')
check(math.abs(car.h-.6)<.001,'ground height restored')
-- Start a separate boarding scene using ordinary pre-existing vehicle fixtures.
player.car=nil;player.x=0;player.y=0
local newCarrier,newCargo=vehicle(5,0,.6),vehicle(5,-11,.6)
newCarrier.sqlId=11;newCargo.sqlId=12;newCarrier.md.VCDRole='carrier';entries={newCarrier,newCargo}
VCDStorage.write(newCarrier,newCargo,'idle',VCDMotion.park,.6)
VCD.car=nil;VCD.carrier=nil;VCD.state='idle';VCD.rampVisual=nil;ticks(120)
check(VCD.carrier==newCarrier and VCD.car==newCargo,'loads transport using saved identity')
check(VCD.recover==nil,'removed reset API absent')
local before=#entries;VCD.command('spawn');VCD.command('recover')
check(#entries==before and VCD.carrier==newCarrier,'removed commands cannot create or move vehicles')
player.x=5; player.y=0
VCD.command('carrier')
check(player.car==VCD.carrier,'board carrier driver seat')
VCD.carrier.speed=8; VCD.command('exit')
check(player.car==VCD.carrier,'cannot disembark moving carrier')
VCD.carrier.speed=0; VCD.command('exit')
check(player.car==nil and player.z==0,'disembark on ground')
check(math.abs(player.x-6.8)<.001 and math.abs(player.y-3.05)<.001,'exit beside cab')
player.x=5; player.y=-11
VCD.command('car'); check(player.car==VCD.car,'board cargo car')
VCD.state='ramp'; VCD.z=-6
VCD.command('exit'); check(player.car==VCD.car,'reject exit midway up ramp')
VCD.z=VCDMotion.park; VCD.speed=0
VCD.command('exit'); check(player.car==VCD.car and VCD.state=='locked','secure cargo before lowering full bed')
ticks(365); VCD.command('exit'); check(player.car==nil and VCD.state=='locked','wait for lowered bed before exiting')
ticks(1)
VCD.command('car'); check(player.car==VCD.car,'return to loaded car')
local safeCell=getCell
getCell=function() return {setDrag=function() end,getGridSquare=function() return {isFree=function() return false end} end} end
VCD.command('exit'); check(player.car==VCD.car,'blocked ground does not eject player')
getCell=safeCell
VCD.command('exit'); VCD.emergencyWalkExit(); VCD.command('ramp'); ticks(365); player.x=100; player.y=100
VCD.command('carrier'); check(player.car==nil,'reject distant boarding')
player.x=VCD.carrier.x; player.y=VCD.carrier.y
VCD.carrier.active=false
VCD.command('carrier')
check(player.current==square and player.last==square,'boarding synchronizes scene squares')
check(VCD.carrier.active,'boarding releases carrier freeze')
check(player.x==VCD.carrier.x+.6 and player.y==VCD.carrier.y+2.5,'boarding camera target coordinates')
VCD.carrier.badSeat=true; ticks(1)
check(player.car==nil and VCD.state=='fault','invalid floor exits before blackscreen persists')
check(player.current==square and player.z==0,'invalid seat restores ground square')
VCD.carrier.badSeat=false; key(9)
local migrated=VCD.carrier
migrated.md.VCDPhysicsRevision=nil; migrated.h=-.075; migrated.mass=3860
VCD.car=nil; VCD.carrier=nil; ticks(120)
check(VCD.carrier==migrated and migrated.mass==1400,'migrate existing carrier initial mass')
check(migrated.h==.8 and migrated.md.VCDPhysicsRevision==4,'lift old sunken carrier before resuming physics')
migrated.mass=1450; VCD.car=nil; VCD.carrier=nil; ticks(120)
check(migrated.mass==1450,'migration only once')
local proto=ISPanel.derived
getTextManager=function() return {getFontHeight=function() return 48 end,MeasureStringX=function(self,font,s) return #s*24 end} end
ISButton={new=function(self,x,y,w,h,label,target,fn) return {x=x,y=y,width=w,height=h,initialise=function() end} end}
local panel={width=1900,children={}}
function panel:setHeight(h) self.height=h end
function panel:titleBarHeight()return 28 end
function panel:setTitle(s)self.title=s end
function panel:setInfo(s)self.help=s end
function panel:addChild(c) self.children[#self.children+1]=c end
proto.createChildren(panel)
check(#panel.children==7,'panel contains flatbed and remote winch controls')
check(panel.moveWithMouse==true,'native panel drag enabled')
check(panel.children[1].y==36 and panel.chromeCreated and panel.help,'buttons start below native title/close/help/collapse chrome')
ISPanel.prerender=function()end
panel.drawText=function()error('button-only panel rendered text')end
proto.prerender(panel)
check(panel.children[1].height>=48,'button accommodates large font')
check(panel.children[5].y>=panel.children[1].y+panel.children[1].height+8,'button rows do not overlap')
check(panel.height>=panel.children[7].y+panel.children[7].height,'panel contains last row')
player.car=VCD.carrier;player.seat=1;VCD.seatWatch=nil
local outsidePosition=VCD.carrier.getPassengerPosition
VCD.carrier.getPassengerPosition=function(self,seat,id)
 if id=='outside' then return {getOffset=function()return vector(seat==1 and -1.8 or 1.8,0,3.05)end}end
 return outsidePosition(self,seat,id)
end
VCD.command('exit')
check(player.car==nil and player.x<VCD.carrier.x,'passenger leaves on passenger-side ground')
VCD.carrier.getPassengerPosition=outsidePosition
-- Persisted transport resumes with new runtime objects, including partial chunk loads.
local function copy(t)
    if type(t)~='table' then return t end
    local out={}; for k,v in pairs(t) do out[k]=copy(v) end; return out
end
local function reload(v)
    local n=vehicle(v.x,v.y,v.h); n.sqlId=v.sqlId; n.md=copy(v.md); return n
end
player.car=VCD.car; VCD.z=VCDMotion.park; VCD.state='ramp'; VCD.speed=0; VCD.groundClearance=.14
VCD.car.md.untouchedCargo={name='test-inventory',condition=77}
key(8); ticks(1)
local oldCarrier,oldCar=VCD.carrier,VCD.car
check(oldCar.md.VCDLink.phase=='locked','lock checkpoint written')
local newCarrier,newCar=reload(oldCarrier),reload(oldCar)
entries={newCarrier,newCar}; player.car=nil
VCD.car=nil; VCD.carrier=nil; VCD.state='idle'; VCD.seatWatch=nil
ticks(30)
check(VCD.state=='locked' and VCD.car==newCar,'reload restores locked original identity')
check(newCar.md.untouchedCargo.condition==77,'unrelated saved cargo data preserved')
check(newCar.previouslyMoved and newCar.squareUpdates>0,'transport marks persistence and current square')
local partialCarrier,partialCar=reload(newCarrier),reload(newCar)
entries={partialCarrier}; VCD.car=nil; VCD.carrier=nil; VCD.state='idle'
ticks(30)
check(VCD.state=='waiting' and not partialCarrier.active,'partial load holds carrier')
check(partialCarrier.md.VCDLink.phase=='locked','partial load does not clear saved state')
entries={partialCarrier,partialCar}; ticks(1)
check(VCD.state=='locked' and VCD.car==partialCar,'late partner resumes without respawn')
local readyCell=getCell; local originalX=partialCar.x
partialCarrier.x=partialCarrier.x+5
getCell=function() return {setDrag=function() end,getGridSquare=function() return nil end,getVehicles=function() return vehicles end} end
ticks(1)
check(partialCar.x==originalX and not partialCarrier.active,'unloaded destination stops carrier before moving cargo')
check(partialCar.md.VCDLink.phase=='locked','unloaded destination retains lock')
getCell=readyCell; ticks(1)
check(partialCar.x==partialCarrier.x and not partialCarrier.active,'destination ready resumes bed motion but does not drive with extended bed')
VCD.rampVisual.target=0; partialCarrier.md.VCDRampOpen=false; ticks(365)
check(partialCarrier.active,'transport enabled after bed stows')
partialCarrier.md.VCDBedProgress=1
VCDStorage.write(partialCarrier,partialCar,'ramp',-5.5,.14)
local rampCarrier,rampCar=reload(partialCarrier),reload(partialCar)
entries={rampCar,rampCarrier}; VCD.car=nil; VCD.carrier=nil; VCD.state='idle'
ticks(30)
check(VCD.state=='ramp' and VCD.z==-5.5 and VCD.speed==0,'reload mid-ramp is paused at saved offset')
check(VCD.rampVisual.progress==1,'saved mid-ramp restores deployed panels immediately')
check(not rampCarrier.active and rampCar.md.VCDHeld,'ramp load retains supporting carrier')
rampCar.md.VCDLink.generation=rampCar.md.VCDLink.generation+1
VCD.car=nil; VCD.carrier=nil; VCD.state='idle'; ticks(30)
check(VCD.state=='fault','inconsistent save checkpoints rejected')
check(rampCar.md.untouchedCargo.condition==77,'inconsistent save leaves car data intact')
resetFixture()
rampCarrier.h=-.075;VCD.car=nil;VCD.carrier=nil;VCD.state='idle';ticks(30)
check(rampCarrier.h==.8,'reload detects sunken already-migrated carrier')
ticks(365)
player.car=VCD.car; VCD.car.x=VCD.carrier.x; VCD.car.y=VCD.carrier.y-13; VCD.car.h=.14
key(7); ticks(365)
check(VCD.state=='approach' and VCD.rampVisual.progress==1,'second deployment works')
VCD.car.x=VCD.carrier.x+2; ticks(1)
check(VCD.state=='idle' and VCD.rampVisual.target==1,'misaligned car returns to loading standby')
VCD.command('ramp')
ticks(365)
check(VCD.rampVisual.progress==0,'abort retraction completes in idle')
VCD.rampVisual.progress=.5; VCD.rampVisual.target=1; VCD.state='fault'; ticks(5)
check(VCD.rampVisual.progress==.5,'fault stops animation rather than repeating failed work')
key(9); ticks(365)
player.car=nil; player.collidable=true; player.climbing=false; player.ignoreContext=false; player.z=0
local vanillaUses=0
VehicleUtils={OnUseVehicle=function() vanillaUses=vanillaUses+1 end}
VCD.installInteractions()
local function pressE(hint)
    timestamp=timestamp+300
    local target=hint or player.car or player.useable
    if target then callbacks.OnUseVehicle(player,target) end
    callbacks.OnKeyPressed(18)
end
player.x=VCD.car.x+1.05; player.y=VCD.car.y; player.useable=VCD.car
local beforeNative=vanillaUses
pressE()
check(vanillaUses==beforeNative+1 and not VCD.enterPending,'unloaded cargo E entry delegates to vanilla animations')
player.car=VCD.car
pressE(VCD.car)
check(vanillaUses==beforeNative+2 and not VCD.exitPending,'unloaded cargo E exit delegates to vanilla animations')
player.car=nil
callbacks.OnKeyPressed(18)
check(not VCD.enterPending,'unloaded cargo keyboard release does not capture entry')
player.x=VCD.carrier.x+1.65; player.y=VCD.carrier.y+2.5; player.useable=VCD.carrier
pressE(VCD.carrier); check(player.car==VCD.carrier,'E enters carrier cabin')
pressE(); check(player.car==nil,'E exits carrier cabin')
check(player.group=='player' and not player.ignoreMovement and player.nextX==player.x and player.nextY==player.y,'carrier exit resets stance and pending position')
local other=vehicle(100,100,.6); player.useable=other
pressE(other); check(vanillaUses==beforeNative+3,'other vehicle uses original handler')
player.useable=VCD.carrier
local normalCore=getCore
getCore=function() return {isKey=function() return true end,isDoingTextEntry=function() return true end} end
pressE(); check(player.car==nil,'typing E does not enter a vehicle')
getCore=normalCore

VCD.state='locked'; VCD.z=VCDMotion.park; VCD.groundClearance=.14; VCD.speed=0
VCDStorage.write(VCD.carrier,VCD.car,'locked',VCD.z,.14)
player.car=VCD.car; player.collidable=false; player.z=0; VCD.seatWatch=nil
ticks(365)
pressE()
check(player.car==nil and VCD.walk~=nil,'E exits loaded car onto deck')
check(player.group=='player' and not player.ignoreMovement and player.nextX==player.x and player.nextY==player.y,'deck exit clears sitting state and stale seat position')
check(player.z>0 and player.z<1,'deck feet elevated within ground floor')
check(player.climbing and not player.collidable and player.ignoreContext,'platform flags active')
check(player.md.VCDWalk~=nil and not VCD.carrier.active,'walk checkpoint and carrier hold')
callbacks.OnUseVehicle(player,VCD.car)
check(VCD.walk~=nil,'same E does not immediately reboard loaded car')
local stepStartY=player.y
player.intentY=player.y-.08
callbacks.OnPlayerUpdate(player)
check(player.y==stepStartY and player.intentY==stepStartY-.08,'pre-movement support does not overwrite pending input')
ticks(1)
check(math.abs(player.y-(stepStartY-.08))<.00001 and player.nextY==player.y,'platform walk consumes pending native movement')
local backwardStart=VCD.walk.z
player.rawY=-.035; ticks(10); player.rawY=0
check(VCD.walk.z<backwardStart-.3,'walk consumes raw backward animation movement even when native positions stay blocked')
local forwardStart=VCD.walk.z
player.rawY=.035; ticks(10); player.rawY=0
check(VCD.walk.z>forwardStart+.3,'raw forward and backward walking are symmetric')
local cx,cy=VCD.carrier.x,VCD.carrier.y
player.x=cx+5; ticks(1)
check(player.x<=cx+1.18,'rails constrain lateral movement')
player.x=cx; ticks(1)
check(math.abs(player.x-(cx+.98))<.00001,'loaded car blocks walking through body')
for i=1,10 do player.y=player.y-.06; ticks(1) end
check(VCD.walk and player.y>=cy+VCDRampMotion.point(1,VCD.carrier.h+VCDRampMotion.deck,VCDRampMotion.rear),'walk stays on lowered rigid deck')
ticks(365)
player.x=cx+.72
local previousHeight=player.z
for i=1,120 do
    if not VCD.walk then break end
    player.y=player.y-.04; ticks(1)
    check(player.z<=previousHeight+.00001,'walking descends continuously')
    previousHeight=player.z
end
check(VCD.walk==nil and player.z==0,'walk reaches ground')
check(player.collidable and not player.climbing and not player.ignoreContext,'ground restores original character flags')
check(player.md.VCDWalk==nil and VCD.state=='locked','leaving deck preserves loaded car')
check(VCD.rampVisual.target==1,'pedestrian departure preserves open ramp')
VCD.command('ramp'); ticks(365); check(VCD.rampVisual.progress==0 and VCD.carrier.active,'manual close ends pedestrian loading access')
player.x=VCD.car.x+1.05; player.y=VCD.car.y; player.useable=VCD.car
pressE(); ticks(365); pressE()
check(VCD.walk~=nil,'repeated E exit returns to deck')
pressE()
check(player.car==VCD.car and VCD.walk==nil,'E boards loaded car from deck')
ticks(365)
check(VCD.rampVisual.progress==1 and not VCD.carrier.active,'reboarding keeps pedestrian exit path open')
check(not player.climbing and not player.collidable and player.md.VCDWalk==nil,'boarding cleans walking flags')
pressE()
local walkSave=copy(player.md.VCDWalk)
VCD.walk=nil; player.md.VCDWalk=walkSave
callbacks.OnPlayerUpdate(player)
check(VCD.walk and VCD.rampVisual.progress==1,'saved walking position restores with deployed ramp')
key(9)
check(player.z==0 and VCD.walk==nil and player.collidable and not player.climbing,'recovery cleans walker before moving vehicles')
check(VCD.state=='idle' and player.md.VCDWalk==nil,'recovery clears walking checkpoint')
local installedHook=VehicleUtils.OnUseVehicle
VCD.installInteractions(); check(VehicleUtils.OnUseVehicle==installedHook,'interaction hook installed only once')
player.x=100; player.y=100; player.useable=nil
check(not VCD.tryUseE(player),'E elsewhere is not consumed')
player.md.VCDWalk=copy(walkSave); VCD.walk=nil
local availableCarrier=VCD.carrier; VCD.carrier=nil
callbacks.OnPlayerUpdate(player)
check(player.blocked and player.climbing,'pending walker waits without falling')
timestamp=timestamp+10001; callbacks.OnPlayerUpdate(player)
check(not player.blocked and not player.climbing and player.collidable and player.md.VCDWalk==nil and player.z==0,'missing carrier timeout restores ordinary walking')
VCD.carrier=availableCarrier
-- Do not leave the seat until the actual vanilla animation-completion event arrives.
ticks(365)
deferExits=true; player.car=VCD.car; player.z=0; VCD.seatWatch=nil
local px,py=player.x,player.y
local beforeExitEvents=exitEvents
VCD.command('exit')
local exitAction=pendingAction
check(VCD.exitPending==exitAction and player.car==VCD.car,'exit is queued while still seated')
check(player.variables.bExitingVehicle=='true','vanilla exit-animation state started')
exitAction:update()
check(player.car==VCD.car and player.x==px and player.y==py,'no outside sitting-frame teleport before completion')
check(VCD.car.lastPassengerAnim=='exit','vanilla exit animation updated')
VCD.command('exit'); check(pendingAction==exitAction,'repeated exit does not enqueue duplicate')
player:SetVariable('ExitAnimationFinished','true'); exitAction:update()
check(player.car==nil and exitAction.performed and not VCD.exitPending,'completion event performs final placement')
check(exitEvents==beforeExitEvents+1,'one exit event emitted')
exitAction:perform(); check(exitEvents==beforeExitEvents+1,'completed action is idempotent')
player.car=VCD.car; VCD.command('exit'); local cancelAction=pendingAction
ISTimedActionQueue.clear(player)
check(player.car==VCD.car and cancelAction.stopped and not VCD.exitPending,'cancellation retains seat and releases controls')
VCD.command('exit'); local timeoutAction=pendingAction; timeoutAction.elapsed=11; timeoutAction:update()
check(player.car==VCD.car and timeoutAction.stopped and not VCD.exitPending,'missing animation event cancels without teleport')
VCD.command('exit'); local movingAction=pendingAction; VCD.car.speed=5; movingAction:update(); VCD.car.speed=0
check(player.car==VCD.car and movingAction.stopped and not VCD.exitPending,'vehicle movement cancels exit safely')
VCD.state='locked'; VCD.z=VCDMotion.park; VCD.groundClearance=.14
VCDStorage.write(VCD.carrier,VCD.car,'locked',VCD.z,.14); ticks(365)
VCD.command('exit'); local deckAction=pendingAction
check(not VCD.walk and player.car==VCD.car,'deck exit also waits for animation')
player:SetVariable('ExitAnimationFinished','true'); deckAction:update()
check(VCD.walk and player.car==nil and player.z>0,'animation completion places walker on deck')
check(VCD.rampVisual.target==1,'exit keeps ramp open for pedestrian')
VCD.emergencyWalkExit(); deferExits=false
local cancelledBeforeStart=0
local neverStarted=VCDExitAction:new(player,VCD.car,function() return true end,
    function() error('cancelled action must not perform') end,
    function() cancelledBeforeStart=cancelledBeforeStart+1 end,function() end)
neverStarted:forceCancel()
check(neverStarted.released and cancelledBeforeStart==1,'queued cancellation releases pending flag before animation starts')
neverStarted:forceCancel(); neverStarted:perform()
check(cancelledBeforeStart==1,'queued cancellation is idempotent')
-- Outside entry is cancellable and does not reserve the seat before the bar completes.
deferEntries=true
player.x=VCD.car.x+1; player.y=VCD.car.y
local beforeEnter=enterEvents
local entryX,entryY=player.x,player.y
VCD.command('car'); local entry=pendingAction
check(VCD.enterPending==entry and not player.car,'entry stays outside without reserving seat')
check(not player.variables.bEnteringVehicle and not VCD.seatWatch,'no driving state during outside progress')
entry:update()
check(VCD.car.lastPassengerAnim=='openDoor' and enterEvents==beforeEnter,'outside door track before boarding')
check(player.x==entryX and player.y==entryY,'outside progress does not teleport character')
VCD.command('car'); check(pendingAction==entry,'repeated panel entry does not duplicate action')
for i=1,90 do if entry.released then break end;entry:update()end
check(entry.performed and not VCD.enterPending and VCD.seatWatch and player.car==VCD.car,'bar completion boards seat')
check(enterEvents==beforeEnter+1 and VCD.car.lastPassengerAnim=='idle','completion emits one entry event')
entry:perform(); check(enterEvents==beforeEnter+1,'entry completion is idempotent')
VCD.command('exit'); check(VCD.walk~=nil,'native exit still returns to deck')
local walkX,walkZ=VCD.walk.x,VCD.walk.z
VCD.command('car'); local cancelEntry=pendingAction
check(VCD.walk and player.z>0 and not player.car,'deck progress retains walking support')
held.Forward=true; cancelEntry:update(); held.Forward=false
check(cancelEntry.stopped and not VCD.enterPending and not player.car,'movement cancels outside entry')
check(VCD.walk and VCD.walk.x==walkX and VCD.walk.z==walkZ and player.z>0,'cancelled entry keeps walkway')
VCD.command('car'); local eEntry=pendingAction
pressE()
check(eEntry.stopped and not VCD.enterPending and VCD.walk,'E cancels entry on walkway')
VCD.command('car'); local stolenEntry=pendingAction; VCD.car.occupied=true; stolenEntry:perform(); VCD.car.occupied=false
check(stolenEntry.stopped and not player.car and VCD.walk,'seat stolen during progress rejects completion')
VCD.emergencyWalkExit(); VCD.command('ramp'); ticks(365)
player.x=VCD.carrier.x+1; player.y=VCD.carrier.y
VCD.command('carrier'); local cabEntry=pendingAction
check(VCD.enterPending==cabEntry and not player.car,'carrier also keeps character outside')
VCD.carrier.speed=5; cabEntry:update(); VCD.carrier.speed=0
check(cabEntry.stopped and not player.car and player.z==0 and player.collidable,'moving carrier cancels without teleport')
local preCancelled=0
local queued=VCDEnterAction:new(player,VCD.car,function() return true end,
    function() error('must not start') end,function() error('must not complete') end,
    function() error('must not move before start') end,function() preCancelled=preCancelled+1 end)
queued:forceCancel(); queued:forceCancel(); queued:perform()
check(preCancelled==1 and queued.released,'entry cancellation before start is idempotent')
-- Locked cargo does not prevent independent ramp operation.
check(VCD.state=='locked' and VCD.rampVisual.target==0,'locked cargo with folded ramp fixture')
VCD.command('ramp'); check(VCD.rampVisual.target==1 and VCD.state=='locked','open ramp without unlocking cargo')
ticks(365); check(VCD.rampVisual.progress==1,'manual ramp fully deploys')
VCD.command('ramp'); ticks(365)
check(VCD.rampVisual.progress==0 and VCD.state=='locked' and VCD.carrier.active,'manual fold keeps lock and enables driving')
VCD.carrier.speed=5; VCD.command('ramp'); VCD.carrier.speed=0
check(VCD.rampVisual.target==0,'ramp rejects moving carrier')
deferEntries=false; VCD.command('carrier'); VCD.command('exit')
player.blocked=true; player.ignoreMovement=true; player.climbing=true; player.ignoreContext=true
ticks(1)
check(not player.blocked and not player.ignoreMovement and not player.climbing and not player.ignoreContext and player.collidable,'post-exit release clears movement locks')
check(not VCD.seatWatch and not player.car,'ground walking no longer follows cabin position')
local gx,gy=player.x,player.y; player.x=gx+.3; player.y=gy+.2; ticks(2)
check(player.x==gx+.3 and player.y==gy+.2,'walking away from cabin is not snapped back')
-- Whole-bed motion carries the fixed car and resumes without an endpoint snap after reload.
VCD.command('ramp'); ticks(160)
check(VCD.rampVisual.progress>0 and VCD.rampVisual.progress<1,'full bed has intermediate slide/tilt state')
local savedProgress=VCD.rampVisual.progress
local savedCarY=VCD.car.y
local restoredTruck,restoredCar=reload(VCD.carrier),reload(VCD.car)
entries={restoredTruck,restoredCar}; VCD.car=nil; VCD.carrier=nil; VCD.state='idle'; VCD.startFrames=0
-- First scan resumes the serialized progress; next tick may advance one frame.
ticks(1)
check(math.abs(VCD.rampVisual.progress-savedProgress)<.01,'reload resumes intermediate hydraulic position')
check(math.abs(VCD.car.y-savedCarY)<.03,'reload retains rigid cargo pose')
ticks(365)
VCD.command('ramp')
for i=1,121 do
    ticks(3)
    local progress=VCD.rampVisual.progress
    local zz,yy=VCDRampMotion.cargo(progress,VCD.carrier.h+VCDRampMotion.deck,VCDMotion.park,VCD.groundClearance)
    check(math.abs(VCD.car.y-VCD.carrier.y-zz)<.00001,'retracting bed carries fixed car longitudinally')
    check(math.abs(VCD.car.h-yy)<.00001,'retracting bed carries fixed car vertically')
    local pose=VCDRampMotion.pose(progress,VCD.carrier.h+VCDRampMotion.deck)
    local bed=VCD.carrier.part:getScriptPart():getModelById('bed')
    check(math.abs(bed:getRotate():x()-pose.angle)<.00001,'rendered full bed matches cargo tilt')
end
check(VCD.rampVisual.progress==0 and VCD.carrier.active and VCD.state=='locked','complete rollback enables loaded transport')
-- Missed entry interval: a car already near the lowered tail is still captured.
player.car=nil; resetFixture(); ticks(365)
VCD.command('ramp'); ticks(365)
local tail=VCDRampMotion.point(1,VCD.carrier.h+VCDRampMotion.deck,VCDRampMotion.rear)
VCD.car.x=VCD.carrier.x+.65; VCD.car.y=VCD.carrier.y+tail-.8; VCD.car.speed=8
player.car=VCD.car; ticks(1)
check(VCD.state=='ramp','captures car after old narrow entry interval at moderate speed')
check(VCD.car.md.VCDHeld and not VCD.car.active,'capture disables ground physics before assisted slope movement')
VCD.car.speed=0; held.Forward=true; ticks(120); held.Forward=false
check(VCD.car.h>VCD.groundClearance,'captured car rises onto actual bed contact')
-- Bind a non-demo car, with different physical dimensions, only when the bed is empty.
player.car=nil; resetFixture(); ticks(365); VCD.command('ramp'); ticks(365)
local originalCar=VCD.car
local newTail=VCDRampMotion.point(1,VCD.carrier.h+VCDRampMotion.deck,VCDRampMotion.rear)
local otherCar=vehicle(VCD.carrier.x+.1,VCD.carrier.y+newTail-.9,.42)
otherCar.sqlId=9001; otherCar.testWidth=1.95; otherCar.testLength=4.7; otherCar.testWheelbase=2.85
otherCar.md.userInventory={kept=42}; entries[#entries+1]=otherCar; player.car=otherCar
ticks(1)
check(VCD.car==otherCar and VCD.state=='ramp','other vehicle automatically becomes cargo')
check(originalCar.md.VCDRole==nil and originalCar.md.VCDLink==nil,'idle former cargo is released cleanly')
check(otherCar.md.userInventory.kept==42 and VCDStorage.matches(VCD.carrier,otherCar),'new cargo identity saves without touching inventory')
check(VCD.cargoProfile.wheelbase==2.85,'actual wheelbase used for non-demo vehicle')
held.Forward=true; ticks(900); held.Forward=false; VCD.command('toggle')
check(VCD.state=='locked','non-demo vehicle reaches platform and secures')
VCD.command('exit'); VCD.emergencyWalkExit()
player.x=VCD.carrier.x+1.05; player.y=VCD.carrier.y+newTail+.06; player.z=0; player.car=nil
ticks(1)
check(VCD.walk and player.z>0,'ground pedestrian enters loaded bed at toe')
local fromGround=VCD.walk.z
for i=1,15 do player.intentY=player.y+.06; ticks(1) end
check(VCD.walk and VCD.walk.z>fromGround+.5,'pedestrian walks uphill beside loaded vehicle')
for i=1,30 do if not VCD.walk then break end; player.intentY=player.y-.08; ticks(1) end
check(not VCD.walk and player.z==0 and player.collidable,'pedestrian walks back down to ground')
ticks(3); check(not VCD.walk,'no repeated capture after walking off toe')
originalCar.x=originalCar.x+20 -- clear the recovery area in this fixture
resetFixture(); ticks(365); VCD.command('ramp'); ticks(365)
player.x=VCD.carrier.x;player.y=VCD.carrier.y+newTail+.06;player.z=0
ticks(1);check(VCD.walk and VCD.state=='idle','pedestrian can also enter empty flatbed')
VCD.emergencyWalkExit()
local oversized=vehicle(VCD.carrier.x,VCD.carrier.y+newTail-.9,.4);oversized.sqlId=9002;oversized.testWidth=2.8
player.car=oversized;ticks(1)
check(VCD.car==otherCar and not oversized.md.VCDLink,'oversized vehicle rejected without overwriting cargo binding')
-- Remote winch loads a car with no driver and no running engine.
player.car=nil;resetFixture();otherCar.x=otherCar.x+20;ticks(365);VCD.command('ramp');ticks(365)
local broken=vehicle(VCD.carrier.x,VCD.carrier.y-11,.14);broken.sqlId=9301;entries[#entries+1]=broken
VCD.command('winchAttach')
check(VCD.winch and VCD.car==broken and VCD.carrier:getVehicleTowing()==broken,'winch uses native towing relationship')
check(not broken:getDriver() and not broken:isEngineRunning(),'winch does not require a driver or engine')
local initialZ=VCD.z
local initialAngle=VCD.carrier.md.VCDWinchAnimation.angle
local initialLength=VCD.carrier.md.VCDWinchAnimation.length
check(not VCD.carrier.part.visibleModels.stowed and VCD.carrier.part.visibleModels.hook,'original parked hook replaced by deployed original hook')
VCD.command('winchIn');ticks(180)
check(VCD.z>initialZ+.8,'remote reels disabled car toward bed')
for segment=1,96 do
 if VCD.carrier.part.visibleModels['cable'..segment] then
  local model=VCD.carrier.part:getScriptPart():getModelById('cable'..segment)
  local pos=model:getOffset();local floor=VCDRampMotion.cableFloor(1,VCD.carrier.h+VCDRampMotion.deck,pos:z())
  if floor then check(pos:y()+VCD.carrier.h>=floor-.00001,'rendered winch segment starts above deck') end
  local rotation=model:getRotate();local rx,ry=rotation:x()*math.pi/180,rotation:y()*math.pi/180
  local tipY=pos:y()-.22*math.sin(rx)*math.cos(ry)
  local tipZ=pos:z()+.22*math.cos(rx)*math.cos(ry)
  local tipFloor=VCDRampMotion.cableFloor(1,VCD.carrier.h+VCDRampMotion.deck,tipZ)
  if tipFloor then check(tipY+VCD.carrier.h>=tipFloor-.04,'rendered cable segment tip remains above plate') end
 end
end

local wound=VCD.carrier.md.VCDWinchAnimation
check(wound.length<initialLength and wound.angle~=initialAngle,'actual cable shortening turns original spool')
local expected=(initialAngle+(initialLength-wound.length)/VCDWinch.radius*180/math.pi)%360
check(math.abs(wound.angle-expected)<.00001,'spool angular travel matches measured cable travel')
VCD.command('winchStop');local paused=VCD.z;local pausedAngle=wound.angle;ticks(60)
check(wound.angle==pausedAngle,'spool has no idle motor rotation')
check(VCD.z==paused and VCD.winch.motor==0,'remote stop holds winch pose')
check(VCD.carrier.md.VCDWinch.targetId==broken.sqlId,'winch session is serialized with target identity')
local savedMotorZ=VCD.z
local resumedTruck,resumedCar=reload(VCD.carrier),reload(VCD.car)
entries={resumedTruck,resumedCar};VCD.car=nil;VCD.carrier=nil;VCD.winch=nil;VCD.state='idle';VCD.startFrames=0
broken=resumedCar;ticks(1)
check(VCD.winch and VCD.winch.motor==0 and VCD.z==savedMotorZ,'saved winch resumes paused at the same position')
check(VCD.carrier:getVehicleTowing()==broken,'saved winch recreates native towing link')
check(math.abs(VCD.carrier.md.VCDWinchAnimation.angle-pausedAngle)<.00001,'save/load preserves original spool orientation')
local outStartAngle=VCD.carrier.md.VCDWinchAnimation.angle
local outStartLength=VCD.carrier.md.VCDWinchAnimation.length
VCD.command('winchOut');ticks(60)
check(VCD.z<paused,'remote payout reverses controlled motion')
local outAnim=VCD.carrier.md.VCDWinchAnimation
check(outAnim.length>outStartLength,'payout increases visible original cable length')
check(math.abs(outAnim.angle-(outStartAngle+(outStartLength-outAnim.length)/VCDWinch.radius*180/math.pi)%360)<.00001,'payout reverses spool by actual travelled distance')
VCD.command('winchStop');VCD.command('winchDetach')
check(VCD.winch~=nil,'cannot unhook unsupported car halfway up path')
VCD.command('ramp');check(VCD.rampVisual.target==1,'cannot retract bed with winch connected')
VCD.command('winchIn');ticks(2200)
check(VCD.z==VCDMotion.park and VCD.winch.motor==0,'winch stops automatically at loading limit')
check(VCD.carrier.attachCalls>1,'native hook refreshed before fixed rope length can pull against motion')
VCD.command('toggle')
check(VCD.state=='locked' and not VCD.winch and not VCD.carrier:getTowingPartner(),'locking cargo releases native winch connection')
check(not VCD.carrier.part.visibleModels.cable1,'cable hides after locking')
check(VCD.carrier.part.visibleModels.stowed and not VCD.carrier.part.visibleModels.hook,'donor hook returns to fairlead after disconnect')
local disconnectAngle=VCD.carrier.md.VCDWinchAnimation.angle;ticks(30)
check(disconnectAngle==VCD.carrier.md.VCDWinchAnimation.angle,'disconnected spool remains stopped')
-- Full disabled-car round trip: secure, stow, deploy, reconnect while locked,
-- release the lock outside the car, then controlled payout down to the ground.
VCD.command('ramp');ticks(365)
check(VCD.state=='locked' and VCD.rampVisual.progress==0,'winched cargo stows for transport')
VCD.command('toggle');check(VCD.state=='locked' and not VCD.winch,'remote unlock rejected while bed stowed')
VCD.command('ramp');ticks(365)
VCD.command('winchAttach')
check(VCD.state=='locked' and VCD.winch and VCD.carrier:getVehicleTowing()==VCD.car,'connect winch to already loaded locked car')
VCD.command('winchOut');ticks(30)
check(VCD.winch.motor==0 and VCD.state=='locked','fixed cargo cannot slide before unlocking')
VCD.command('toggle')
check(VCD.state=='ramp' and VCD.winch and not VCD.car:getDriver(),'outside unlock keeps native winch link for disabled cargo')
local unloadedFromY=VCD.car.h
VCD.command('winchOut');ticks(120)
check(VCD.car.h<unloadedFromY and VCD.z<VCDMotion.park,'payout slides unoccupied car downhill')
VCD.command('winchStop');local stoppedUnload=VCD.z;ticks(30)
check(VCD.z==stoppedUnload,'unloading can stop midway')
VCD.command('winchOut');ticks(2500)
check(VCD.winch.motor==0 and math.abs(VCD.car.h-VCD.groundClearance)<.0001,'payout stops with both axles on ground')
VCD.command('winchDetach')
check(VCD.state=='idle' and not VCD.winch and not VCD.carrier:getTowingPartner() and not VCD.car.md.VCDHeld,'ground cargo disconnects without a driver and clears held flag')
VCD.command('ramp');ticks(365)
check(VCD.rampVisual.progress==0,'empty bed stows after winch unloading')
-- Passenger entry must not be advertised as driving; native seat switching restores controls.
resetFixture();ticks(365)
player.car=VCD.carrier;player.seat=1;player.blocked=true;player.ignoreMovement=true;VCD.driveReady=false
check(VCD.carrier:getDriver()~=player,'passenger is not a driver')
VCD.command('carrier');ticks(1)
check(VCD.carrier:getDriver()==player and player.seat==0,'panel switches passenger to driver using vanilla action')
check(not player.blocked and not player.ignoreMovement and VCD.carrier.active,'driver ready releases movement locks and carrier physics')
-- E follows the nearest door; driver access remains on the driver side.
player.car=nil;player.x=VCD.carrier.x+1.65;player.y=VCD.carrier.y+2.5;player.z=0
VCD.lastUseAt=nil;VCD.enterPending=nil;VCD.exitPending=nil;VCD.walk=nil
local dash={};function dash:setVehicle(v)self.vehicle=v;self.assigned=true end
getPlayerVehicleDashboard=function()return dash end
VCD.tryUseE(player,VCD.carrier);ticks(2)
check(player.car==VCD.carrier and VCD.carrier:getDriver()==player,'E from passenger side boards available driver seat')
check(dash.vehicle==VCD.carrier and dash.assigned,'driver readiness restores native driving dashboard')
-- No generated pair or tagged test car is needed to operate a real carrier.
local standalone=vehicle(50,50,.7);standalone.sqlId=9500
function standalone:getScriptName()return 'Base.VCD_Carrier'end
local roadCar=vehicle(50,39,.4);roadCar.sqlId=9501
local unrelated=vehicle(70,70,.4);unrelated.sqlId=9502;unrelated.md.VCDRole='car'
entries={standalone,roadCar,unrelated};player.car=nil;player.x=52;player.y=50;player.z=0
VCD.car=nil;VCD.carrier=nil;VCD.state='idle';VCD.rampVisual=nil;VCD.startFrames=0;VCD.walk=nil;VCD.winch=nil;VCD.seatWatch=nil
ticks(2)
check(VCD.carrier==standalone and VCD.car==nil,'standalone truck discovered by script without test cargo')
VCD.command('ramp');ticks(365)
check(VCD.rampVisual.progress==1,'empty standalone truck can deploy its bed')
player.car=roadCar;player.seat=0;ticks(1)
check(VCD.car==roadCar and VCDStorage.matches(standalone,roadCar),'ordinary existing car binds on approach, unrelated old tag ignored')
VCD.command('exit')
check(player.car==nil and VCD.state=='idle' and roadCar.active,'ground loading capture does not prevent exiting or freeze the car')
ticks(60)
check(VCD.state=='idle' and not roadCar.md.VCDHeld,'ground car is not immediately recaptured after exit')
VCD.command('winchAttach')
check(VCD.winch and VCD.car==roadCar,'ground car can attach winch after cancelling driving approach')
-- Controls use the carrier key, never the cargo key or an unrelated key.
player.noKey=true
check(not VCD.canControl(player),'no key denies controls')
for _,name in ipairs({'ramp','toggle','winchAttach','winchDetach','winchIn','winchOut','winchStop'}) do check(VCD.command(name)==false,'no-key command rejected: '..name) end
local savedMotor=VCD.winch.motor
VCD.command('winchIn')
check(VCD.winch.motor==savedMotor and player.overhead,'denied command has no effect and explains why')
VCD.carrier.hotwired=true
check(VCD.canControl(player),'hotwired truck permits controls')
VCD.command('winchIn');check(VCD.winch.motor==1,'hotwire can start winch')
VCD.carrier.hotwired=false;ticks(1)
check(VCD.winch.motor==0,'losing authorization stops running winch')
VCD.carrier.ignition=true
check(VCD.canControl(player),'key left in ignition follows vanilla permission')
VCD.carrier.ignition=false;player.noKey=false
VCD.carrier.keyId=456
check(not VCD.canControl(player),'wrong vehicle key rejected')
VCD.carrier.keyId=123
check(VCD.canControl(player),'matching inventory key accepted')
player.noKey=true;VCD.carrier.hotwired=false
local oldProgress=VCD.rampVisual.progress
VCD.command('ramp')
check(VCD.rampVisual.progress==oldProgress,'no-key bed command leaves bed unchanged')
player.noKey=false
player.car=nil;player.x=52;player.y=50;player.z=0;VCD.enterPending=nil;VCD.exitPending=nil;VCD.walk=nil
local generated=vehicle(53,50,.7);generated.sqlId=9700
function generated:getScriptName()return 'Base.VCD_Carrier'end
entries[#entries+1]=generated
VCD.showControls(player,generated)
check(VCD.carrier==standalone,'active winch cannot switch trucks mid-operation')
local oldLink=standalone.md.VCDLink
VCD.state='fault'
VCD.showControls(player,generated)
check(VCD.carrier==generated and VCD.car==nil and VCD.state=='idle','fresh generated truck can be selected independently of faulty old pair')
check(standalone.md.VCDLink==oldLink,'switching away from fault does not rewrite old pairing')
VCD.command('ramp');ticks(365)
check(VCD.rampVisual.vehicle==generated and VCD.rampVisual.progress==1,'selected new truck deploys bed with another truck nearby')
check(generated.maxSpeed==60 and generated.enginePower==4450 and generated.engineQuality==73,'existing truck receives heavy driving settings without repairing engine quality')
VCD.command('ramp');ticks(365)
player.car=generated;player.seat=0;generated.blockedSeats={[0]=true}
VCD.command('exit')
check(player.car==generated and not VCD.exitPending,'blocked driver door leaves player seated without a pending action')
ISTimedActionQueue.add(ISSwitchVehicleSeat:new(player,1))
check(player.seat==1,'vanilla seat switch reaches passenger seat')
VCD.command('exit')
check(not player.car and math.abs(player.x-(generated.x-1.8))<.001,'passenger exit lands at the actual door')
check(not VCD.enterPending and not VCD.exitPending and not player.ignoreMovement and not player.blocked,'passenger exit clears boarding state')
player.useable=generated;pressE()
check(player.car==generated and player.seat==1,'E re-enters through passenger door while driver door remains blocked')
VCD.command('exit');pressE()
check(player.car==generated and player.seat==1,'repeated passenger exit and re-entry works without repositioning')
generated.blockedSeats=nil
VCD.command('exit');player.x=generated.x+1.8;player.y=generated.y+3.05
pressE();check(player.car==generated and player.seat==0,'driver-side E still boards the driver seat')
-- Nearby vehicle centers and distant occupied squares no longer reject a clear door.
local neighboring=vehicle(generated.x+3.2,generated.y+3.05,.6);neighboring.sqlId=9800
entries[#entries+1]=neighboring
local savedCell=getCell
getCell=function()return {setDrag=function()end,getVehicles=function()return vehicles end,
 getGridSquare=function(_,x,y,z)
  return {isFree=function()return math.abs(x-(generated.x+2.6))>.6 end}
 end}end
VCD.command('exit')
check(not player.car and math.abs(player.x-(generated.x+1.8))<.001,'clear door permits exit with nearby vehicle and blocked old far landing point')
getCell=savedCell
check(player.overhead==VCD.message and player.overheadCount>0,'all operation hints reach silent overhead text')
-- At the hood E is a mechanics request, never a nearby-seat shortcut.
player.car=nil;player.useable=generated;player.x=generated.x+1.8;player.y=generated.y+3.05
function generated:getUseablePart()return {getId=function()return 'EngineDoor'end}end
check(not VCD.tryUseE(player,generated) and not VCD.enterPending,'hood part takes priority over nearby cab entry')
generated.getUseablePart=nil
-- Real-time outside progress remains cancellable even when native time is forced short.
deferEntries=true
D=VCD
D.requestCabinEntry(player,generated,0)
local timed=pendingAction
check(not player.car and timed.waitForFinished and timed.progressBar,'native driver entry starts visible outside progress')
timed.nativeTime=1;timed:update()
check(not player.car and timed.elapsed<timed.duration,'instant-action setting does not board on first update')
held.Forward=true;timed:update();held.Forward=false
check(not player.car and not VCD.enterPending,'walking cancels outside entry cleanly')
D.requestCabinEntry(player,generated,1);timed=pendingAction
for i=1,90 do if timed.released then break end;timed:update()end
check(player.car==generated and player.seat==1 and timed.elapsed>=timed.duration,'passenger entry boards only after progress completes')
deferEntries=false
-- Idle pairing survives saving, but must no longer intercept its cargo's doors.
player.car=nil
local releasedCargo=vehicle(generated.x,generated.y-8,.6);releasedCargo.sqlId=9900
function releasedCargo:getScriptName()return 'Base.92fordCV'end
check(VCDStorage.write(generated,releasedCargo,'idle',VCDMotion.park,.6),'save released KI5 cargo pairing')
local restoredTruck,restoredCargo=reload(generated),reload(releasedCargo)
entries={restoredTruck,restoredCargo};VCD.car=nil;VCD.carrier=nil;VCD.state='idle';VCD.rampVisual=nil
player.useable=restoredCargo;ticks(30)
check(VCD.car==restoredCargo and VCD.state=='idle','idle cargo pairing reloads')
check(not VCD.tryUseE(player,restoredCargo) and not VCD.enterPending,'reload does not recapture unloaded cargo entry')
player.car=restoredCargo
check(not VCD.tryUseE(player,restoredCargo) and not VCD.exitPending,'reload does not recapture unloaded cargo exit')
player.car=nil
print('PASS flow assertions',count)



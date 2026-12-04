require 'VCD/CargoDoors'
require 'Vehicles/TimedActions/ISEnterVehicle'
require 'VCD/Cabin'

-- Stay outside for the cancellable door action. Reserve the seat only on completion.
VCDEnterAction=ISBaseTimedAction:derive('VCDEnterAction')
function VCDEnterAction:isValid()
    return not self.released and not self.character:isDead()
        and self.character:getVehicle()==nil and not self.vehicle:isSeatOccupied(self.seat)
        and self.vehicle:getCurrentAbsoluteSpeedKmHour()<=0.8 and self.allowed()
end
function VCDEnterAction:release()
    if self.released then return end
    self.released=true; self.finished()
end
function VCDEnterAction:forceCancel() self:release() end
function VCDEnterAction:start()
    if not self:isValid() then self:forceStop(); return end
    self.startX=self.character:getX(); self.startY=self.character:getY()
    self.elapsed=0
    self.action:setTime(35)
    self.action:setWaitForFinished(true)
    self.action:setUseProgressBar(true)
    self.character:nullifyAiming()
    VCDCargoDoors.beginEntry(self)
    -- Same outside passenger track used by ISOpenVehicleDoor, without vehicle:enter.
    self.action:setOverrideAnimation(true)
    self.vehicle:playPassengerAnim(self.seat,'openDoor',self.character)
    VCDCabin.setDoor(self.vehicle,self.seat,true)
end
function VCDEnterAction:stop()
    if self.released then return end
    if self.boarded and self.character:getVehicle()==self.vehicle then self.vehicle:exit(self.character) end
    if self.prepared then self.rollback() end
    VCDCargoDoors.cancelEntry(self)
    self:release()
    ISBaseTimedAction.stop(self)
    if not self.character:getVehicle() then
        self.character:setBlockMovement(false); self.character:setIgnoreMovement(false)
    end
end
function VCDEnterAction:update()
    if not self:isValid() then self:forceStop(); return end
    local p=self.character
    local moving=(p:getX()-self.startX)^2+(p:getY()-self.startY)^2>0.01
    for _,key in ipairs({'Forward','Backward','Left','Right'}) do
        moving=moving or isKeyDown(getCore():getKey(key))
    end
    if moving then self:forceStop();return end
    if isGamePaused() then return end
    local dt=getGameTime():getRealworldSecondsSinceLastUpdate()
    if dt<0 then dt=0 elseif dt>.1 then dt=.1 end
    self.elapsed=self.elapsed+dt
    local progress=self.elapsed/self.duration
    if progress>1 then progress=1 end
    self.action:setCurrentTime(progress*35)
    if self.elapsed>=self.duration then self:forceComplete() end
end
function VCDEnterAction:perform()
    if self.released then return end
    if not self:isValid() or self.elapsed<self.duration then self:stop(); return end
    self.prepared=true; self.prepare()
    self.boarded=self.vehicle:enter(self.seat,self.character)
    if not self.boarded or not self.completeEnter() then self:stop(); return end
    self.character:clearVariable('bEnteringVehicle')
    self.character:clearVariable('EnterAnimationFinished')
    self:release()
    self.character:setBlockMovement(false);self.character:setIgnoreMovement(false)
    ISEnterVehicle.perform(self)
    VCDCabin.setDoor(self.vehicle,self.seat,false)
end
function VCDEnterAction:new(character,vehicle,allowed,prepare,completeEnter,rollback,finished,seat)
    local o=ISBaseTimedAction.new(self,character)
    o.vehicle=vehicle; o.seat=seat or 0
    o.allowed=allowed; o.prepare=prepare; o.completeEnter=completeEnter
    o.rollback=rollback; o.finished=finished
    o.stopOnWalk=true; o.stopOnRun=true; o.maxTime=35; o.ignoreHandsWounds=true
    o.elapsed=0;o.duration=1.2;o.forceProgressBar=true
    return o
end

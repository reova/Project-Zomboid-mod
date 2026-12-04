require 'Vehicles/TimedActions/ISExitVehicle'
require 'VCD/Cabin'

VCDExitAction=ISExitVehicle:derive('VCDExitAction')
function VCDExitAction:start()
    self.exitSeat=self.expectedVehicle:getSeat(self.character)
    VCDCabin.setDoor(self.expectedVehicle,self.exitSeat,true)
    ISExitVehicle.start(self)
end
function VCDExitAction:isValid()
    return self.character:getVehicle()==self.expectedVehicle and not self.character:isDead()
        and self.expectedVehicle:getCurrentAbsoluteSpeedKmHour()<=0.8 and self.allowed()
end
function VCDExitAction:release()
    if self.released then return end
    self.released=true
    self.finished()
end
function VCDExitAction:forceCancel()
    -- Vanilla calls this for queued actions removed before start().
    self:release()
end
function VCDExitAction:stop()
    self.character:clearVariable('bExitingVehicle')
    self.character:clearVariable('ExitAnimationFinished')
    if self.character:getVehicle()==self.expectedVehicle then
        self.expectedVehicle:playPassengerAnim(self.expectedVehicle:getSeat(self.character),'idle')
    end
    self:release()
    ISBaseTimedAction.stop(self)
end
function VCDExitAction:update()
    if not self:isValid() then self:forceStop(); return end
    self.elapsed=self.elapsed+getGameTime():getRealworldSecondsSinceLastUpdate()
    if self.elapsed>10 then
        self.timedOut()
        self:forceStop()
        return
    end
    -- Vanilla waits for ExitAnimationFinished; do not teleport out of the sitting pose.
    ISExitVehicle.update(self)
end
function VCDExitAction:perform()
    if self.released then return end
    if not self:isValid() then self:stop(); return end
    self.completeExit()
    VCDCabin.setDoor(self.expectedVehicle,self.exitSeat,false)
    self.character:clearVariable('bExitingVehicle')
    self.character:clearVariable('ExitAnimationFinished')
    self:release()
    ISBaseTimedAction.perform(self)
end
function VCDExitAction:new(character,vehicle,allowed,completeExit,finished,timedOut)
    local o=ISExitVehicle.new(self,character)
    o.expectedVehicle=vehicle
    o.vehicle=vehicle
    o.allowed=allowed
    o.completeExit=completeExit
    o.finished=finished
    o.timedOut=timedOut
    o.elapsed=0
    return o
end

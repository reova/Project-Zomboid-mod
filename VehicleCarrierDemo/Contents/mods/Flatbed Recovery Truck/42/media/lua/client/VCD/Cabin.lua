-- Visible cabin parts follow native door/window state, including V-menu actions.
VCDCabin={states=setmetatable({},{__mode='k'})}
local C=VCDCabin
local function step(value,target,dt)
    local amount=dt/0.45
    if value<target then if value+amount>target then return target else return value+amount end end
    if value-amount<target then return target else return value-amount end
end
function C.setDoor(v,seat,open)
    if not v or not v.getScriptName or v:getScriptName()~='Base.VCD_Carrier' then return end
    local part=v:getPartById(seat==1 and 'DoorFrontRight' or 'DoorFrontLeft')
    if not part or not part:getDoor() then return end
    local door=part:getDoor()
    if door:isOpen()==open then return end
    door:setOpen(open); v:transmitPartDoor(part)
    v:playPartSound(part,getPlayer(),open and 'Open' or 'Close')
end
function C.update(v,dt)
    if not v or not v.getScriptName or v:getScriptName()~='Base.VCD_Carrier' or v:isRemovedFromWorld() then return end
    local state=C.states[v]
    if not state then state={}; C.states[v]=state end
    local shade=v:getPartById('VCDCabinShade')
    if shade then shade:setModelVisible('shade',true) end
    for _,side in ipairs({{suffix='Left',sign=1},{suffix='Right',sign=-1}}) do
        local doorPart=v:getPartById('DoorFront'..side.suffix)
        local glassPart=v:getPartById('WindowFront'..side.suffix)
        if doorPart and not doorPart:getInventoryItem() then
            doorPart:setModelVisible('vcdDoor',false)
            if glassPart then glassPart:setModelVisible('vcdWindow',false) end
        end
        if glassPart and not glassPart:getInventoryItem() then glassPart:setModelVisible('vcdWindow',false) end
        local door=doorPart and doorPart:getDoor()
        if door then
            local key=side.suffix
            local target=door:isOpen() and 1 or 0
            local value=state[key]
            if value==nil then value=target end
            value=step(value,target,dt); state[key]=value
            local doorModel=doorPart:getScriptPart():getModelById('vcdDoor')
            local base=doorModel and doorModel:getOffset()
            local sign=base and base:x()<0 and -1 or 1
            local angle=-sign*70*value
            local model=doorPart:getScriptPart():getModelById('vcdDoor')
            if model then model:getRotate():set(0,angle,0); doorPart:setModelVisible('vcdDoor',doorPart:getInventoryItem()~=nil) end
            local window=glassPart and glassPart:getWindow()
            if window then
                local wkey=key..'Window'
                local targetWindow=window:isOpen() and 1 or 0
                local w=state[wkey]
                if w==nil then w=targetWindow end
                w=step(w,targetWindow,dt); state[wkey]=w
                local glass=glassPart:getScriptPart():getModelById('vcdWindow')
                if glass then
                    glass:getRotate():set(0,angle,0)
                    glass:getOffset():set(base and base:x() or side.sign*1.04,-0.85*w,base and base:z() or 3.6)
                    glassPart:setModelVisible('vcdWindow',glassPart:getInventoryItem()~=nil and not window:isDestroyed() and w<0.999 and doorPart:getInventoryItem()~=nil)
                end
            end
        end
    end
    local front=v:getPartById('Windshield')
    if front then front:setModelVisible('vcdGlass',front:getInventoryItem()~=nil and front:getWindow()~=nil and not front:getWindow():isDestroyed()) end
end

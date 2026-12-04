require 'VCD/WheelRadii'
VCDCargo={}
local C=VCDCargo
local radiusCache=setmetatable({},{__mode='k'})
function C.radii(script)
    if radiusCache[script] then return radiusCache[script] end
    local result={}
    local visited={}
    local function collect(object,depth)
        if not object or visited[object] or depth>12 then return end
        visited[object]=true
        local bodies=object:getLoadedScriptBodies()
        local text=''
        if bodies then for i=0,bodies:size()-1 do text=text..'\n'..tostring(bodies:get(i)) end end
        if text=='' and object.getScriptLines then
            local lines=object:getScriptLines()
            if lines then for i=0,lines:size()-1 do text=text..'\n'..tostring(lines:get(i)) end end
        end
        for name in text:gmatch('template!?%s*=%s*([%w_%.]+)') do
            local known=VCDWheelTemplateRadii and VCDWheelTemplateRadii[name]
            if known then for id,radius in pairs(known)do result[id]=radius*script:getModelScale() end end
            local template=getScriptManager():getVehicleTemplate(name)
            if template then collect(template,depth+1);collect(template:getScript(),depth+1) end
        end
        for name,block in text:gmatch('wheel%s+([%w_]+)%s*(%b{})') do
            local radius=tonumber(block:match('radius%s*=%s*([%d%.]+)'))
            if radius then result[name]=radius*script:getModelScale() end
        end
    end
    if script.getLoadedScriptBodies then collect(script,0) end
    radiusCache[script]=result
    return result
end
function C.profile(vehicle)
    local script=vehicle:getScript()
    if not script then return nil,'script' end
    -- VehicleScript.Loaded() already scales extents and wheel offsets to metres.
    local e=script:getExtents()
    local width,length=e:x(),e:z()
    if width~=width or length~=length or width<=0 or length<=0 or width>2.15 or length>5.4 then return nil,'size' end
    if script:getWheelCount()<4 then return nil,'wheels' end
    local front,rear=-100,100
    local wheels={}
    local model=script.getModel and script:getModel()
    local offset=model and model:getOffset()
    local modelY=offset and offset:y() or 0
    local modelZ=offset and offset:z() or 0
    local radii=C.radii(script)
    for i=0,script:getWheelCount()-1 do
        local wheel=script:getWheel(i)
        local z=wheel:getOffset():z()
        local radius=wheel.getId and radii[wheel:getId()]
        if radius then wheels[#wheels+1]={y=wheel:getOffset():y()+modelY,z=z+modelZ,radius=radius,nominalY=wheel:getOffset():y()+modelY} end
        if z>front then front=z end
        if z<rear then rear=z end
    end
    local wheelbase=front-rear
    if wheelbase<1 or wheelbase>4.3 then return nil,'wheelbase' end
    return {width=width,length=length,wheelbase=wheelbase,wheels=wheels}
end

-- The sampled ground ride height includes the current suspension compression.
-- Reuse that measured contact baseline when freezing a car on the loading bed.
function C.calibrate(profile,ground)
    if not profile then return end
    for _,wheel in ipairs(profile.wheels or {})do wheel.y=wheel.radius-ground end
    profile.contactGround=ground
end

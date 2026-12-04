-- Only plain values go in vehicle modData; never store runtime vehicle references.
VCDStorage = {}
local S=VCDStorage
local phases={idle=true,approach=true,ramp=true,locked=true}
local function finite(n) return type(n)=='number' and n==n and n>-1e300 and n<1e300 end
local function id(v) return v and v:getSqlId() end
function S.valid(r)
    return type(r)=='table' and r.version==1 and type(r.pair)=='string'
        and finite(r.selfId) and r.selfId>0 and r.selfId==math.floor(r.selfId)
        and finite(r.partnerId) and r.partnerId>0 and r.partnerId==math.floor(r.partnerId)
        and r.selfId~=r.partnerId and (r.role=='carrier' or r.role=='car')
        and phases[r.phase]==true and finite(r.generation) and r.generation>=1
        and finite(r.ground) and r.ground>=0 and r.ground<=1.5
        and finite(r.z) and r.z>=-12 and r.z<=-1.2
end
function S.record(v)
    local r=v:getModData().VCDLink
    if not S.valid(r) or r.selfId~=id(v) then return nil end
    return r
end
function S.matches(a,b)
    local x,y=S.record(a),S.record(b)
    return x and y and x.role=='carrier' and y.role=='car'
        and x.pair==y.pair and x.partnerId==id(b) and y.partnerId==id(a)
end
function S.read(a,b)
    if not S.matches(a,b) then return nil,'identity' end
    local x,y=S.record(a),S.record(b)
    if x.generation~=y.generation or x.phase~=y.phase or x.ground~=y.ground then return nil,'incomplete' end
    -- The engine saves vehicles independently. Allow a small one-frame ramp offset;
    -- the cargo's own checkpoint is authoritative for its saved position.
    if math.abs(x.z-y.z)>0.15 then return nil,'incomplete' end
    return {phase=y.phase,z=y.z,ground=y.ground,generation=y.generation}
end
function S.write(a,b,phase,z,ground)
    local aid,bid=id(a),id(b)
    if not finite(aid) or not finite(bid) or aid<=0 or bid<=0 or aid==bid then return false,'pending-id' end
    local ar,br=a:getModData().VCDLink,b:getModData().VCDLink
    if ar and (not S.valid(ar) or ar.selfId~=aid or ar.partnerId~=bid or ar.role~='carrier') then return false,'identity' end
    if br and (not S.valid(br) or br.selfId~=bid or br.partnerId~=aid or br.role~='car') then return false,'identity' end
    if ar and br and ar.pair~=br.pair then return false,'identity' end
    local pair=tostring(aid)..':'..tostring(bid)
    if ar then pair=ar.pair elseif br then pair=br.pair end
    local gen=1
    if ar and ar.generation>=gen then gen=ar.generation+1 end
    if br and br.generation>=gen then gen=br.generation+1 end
    if ar and br and ar.generation==br.generation and ar.phase==phase and br.phase==phase
        and ar.ground==ground and br.ground==ground then gen=ar.generation end
    local function make(selfId,partnerId,role)
        return {version=1,pair=pair,selfId=selfId,partnerId=partnerId,role=role,
            phase=phase,z=z,ground=ground,generation=gen}
    end
    local x,y=make(aid,bid,'carrier'),make(bid,aid,'car')
    if not S.valid(x) or not S.valid(y) then return false,'invalid-state' end
    a:getModData().VCDLink=x; b:getModData().VCDLink=y
    b:getModData().VCDHeld=phase~='idle' and true or nil
    b:getModData().VCDGround=ground
    return true
end
-- Rebind only an idle carrier. Do not steal a vehicle held by another carrier.
function S.bind(a,old,b,ground)
    if not a or not b or a==b or not finite(id(b)) or id(b)<=0 then return false,'identity' end
    local ar=S.record(a)
    if a:getModData().VCDLink and not ar then return false,'identity' end
    if ar and (ar.phase~='idle' or (old and ar.partnerId~=id(old))) then return false,'busy' end
    if b~=old and (b:getModData().VCDLink or b:getModData().VCDHeld ) then return false,'busy' end
    if b==old then return true end
    local oldRecord=old and S.record(old)
    if old and old:getModData().VCDLink and (not oldRecord or oldRecord.phase~='idle' or oldRecord.partnerId~=id(a)) then return false,'busy' end
    local previous=a:getModData().VCDLink
    a:getModData().VCDLink=nil
    local ok,reason=S.write(a,b,'idle',-1.2,ground)
    if not ok then a:getModData().VCDLink=previous; return false,reason end
    if old then
        old:getModData().VCDLink=nil; old:getModData().VCDHeld=nil
        old:getModData().VCDRole=nil; old:getModData().VCDGround=nil
    end
    a:setPreviouslyMoved(true); b:setPreviouslyMoved(true)
    if old then old:setPreviouslyMoved(true) end
    return true
end
function S.select(vehicles,preferred)
    local carriers,all={},{}
    local it=vehicles:iterator()
    while it:hasNext() do
        local v=it:next();local vid=id(v);if finite(vid) and vid>0 then all[vid]=v end
        local record=S.record(v)
        if (v.getScriptName and v:getScriptName()=='Base.VCD_Carrier')
            or (record and record.role=='carrier') or v:getModData().VCDRole=='carrier' then
            carriers[#carriers+1]=v
        end
    end
    local a
    for _,candidate in ipairs(carriers) do if candidate==preferred then a=candidate;break end end
    if not a and #carriers>1 then return nil,nil,'ambiguous' end
    a=a or carriers[1]
    if not a then
        local pending
        for _,v in pairs(all) do
            local saved=S.record(v)
            if saved and saved.role=='car' and saved.phase~='idle' then
                if pending then return nil,nil,'ambiguous' end
                pending=v
            end
        end
        return nil,pending,'partial'
    end
    local ar=S.record(a)
    if a:getModData().VCDLink and not ar then return a,nil,'identity' end
    if not ar then return a,nil,'empty' end
    local b=all[ar.partnerId]
    if not b then return a,nil,'partial' end
    if S.matches(a,b) then return a,b,'paired' end
    if not b:getModData().VCDLink then return a,b,'incomplete' end
    return a,b,'identity'
end

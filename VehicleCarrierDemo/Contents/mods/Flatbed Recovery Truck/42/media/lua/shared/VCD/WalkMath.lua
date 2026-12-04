VCDWalkMath = {}
local W=VCDWalkMath
local function clamp(x,a,b) if x<a then return a elseif x>b then return b else return x end end
function W.constrain(x,z,lastX,lastZ,cargoZ,rampOpen,toe,profile,front)
    if x~=x or z~=z then return lastX,lastZ,false end
    x=clamp(x,-1.18,1.18); z=clamp(z,toe-0.10,front or 1.35)
    -- A full-width rollback deck has no gap between two rear rails.
    if not rampOpen and z<toe+0.15 then z=toe+0.15 end
    local halfWidth=profile and profile.width/2+.04 or .92
    local halfLength=profile and profile.length/2+.08 or 1.75
    local lane=clamp(halfWidth+.06,.98,1.16)
    if cargoZ and math.abs(x)<halfWidth and z>cargoZ-halfLength and z<cargoZ+halfLength then
        if math.abs(lastX)>=halfWidth then x=lastX<0 and -lane or lane
        elseif lastZ<=cargoZ-halfLength then z=cargoZ-halfLength
        elseif lastZ>=cargoZ+halfLength then z=cargoZ+halfLength
        else x=lastX<0 and -lane or lane end
    end
    return x,z,rampOpen and z<=toe-0.08
end
function W.height(z,deckHeight,toe)
    if z>=-4 then return deckHeight end
    return deckHeight*clamp((z-toe)/(-4-toe),0,1)
end

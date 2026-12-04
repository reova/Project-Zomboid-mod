from pathlib import Path
import json
r=Path('VehicleCarrierDemo');m=r/'Contents/mods/Flatbed Recovery Truck/42/media';cfg=json.loads((r/'source-assets/supplied-flatbed/game-export/config.json').read_text())['winch']
p=m/'scripts/VCD_Carrier.txt';t=p.read_text();defs=''
for name in ['Drum','Stowed','Hook']:
 defs+=f'    model VCD_Winch{name} {{ mesh = VCD_Winch{name}, texture = Vehicles/VCD_SourceAtlas, shader = basicEffect, static = true, }}\n'
t=t.replace('    vehicle VCD_Carrier',defs+'    vehicle VCD_Carrier')
x,y,z=cfg['center'];t=t.replace('        part VCDWinchCable {',f'''        part VCDWinchRig {{ category = nodisplay,
            model drum {{ file = VCD_WinchDrum, offset = {-x:.9f} {y:.9f} {z:.9f}, rotate = 0 0 0, }}
            model stowed {{ file = VCD_WinchStowed, offset = 0 .483501046 .798459159, rotate = 0 0 0, }}
            model hook {{ file = VCD_WinchHook, offset = 0 0 0, rotate = 0 0 0, }}
        }}
        part VCDWinchCable {{''');p.write_text(t)
p=m/'lua/client/VCD/Winch.lua';t=p.read_text();t=t.replace('VCDWinch={speed=.32,maxCable=18}', 'VCDWinch={speed=.32,maxCable=18,radius='+str(cfg['radius'])+',\n    center={'+','.join(map(str,cfg['center']))+'},\n    fairlead={'+','.join(map(str,cfg['fairlead']))+'}}')
a=t.index('function U.anchor(');b=t.index('function U.paint(',a)
t=t[:a]+'''-- Coordinates measured from the supplied model. Drum angle survives save/reload.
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
''' + t[b:]
t=t.replace("    if not visible or not b then", """    local rig=a:getPartById('VCDWinchRig')
    local animation=U.animation(a)
    U.anchor(a,a:getModData().VCDBedProgress or 0)
    if rig then rig:setModelVisible('stowed',not visible or not b);rig:setModelVisible('hook',visible and b~=nil) end
    if not visible or not b then
        animation.length=nil;animation.targetId=nil""")
t=t.replace("    local count=math.ceil(length/.20)", """    local id=b:getSqlId()
    if animation.length and animation.targetId==id then
        local delta=animation.length-length
        -- Discontinuous recovery/teleport is not cable travel.
        if math.abs(delta)<1 and math.abs(delta)>.000001 then
            animation.angle=(animation.angle+delta/U.radius*180/math.pi)%360
        end
    end
    animation.length=length;animation.targetId=id
    U.anchor(a,a:getModData().VCDBedProgress or 0)
    local count=math.ceil(length/.20)""")
t=t.replace("    for i=1,96 do\n        local show", """    if rig then
        local hook=rig:getScriptPart():getModelById('hook')
        hook:getOffset():set(finish:x(),finish:y(),finish:z())
        hook:getRotate():set(pitch,yaw,0)
    end
    for i=1,96 do
        local show""")
t=t.replace('local t=(i-1)/count',"local t=0\n            if count>1 then t=(i-1)/(count-1)*(length-.22)/length end")
p.write_text(t)
p=r/'src/Demo.source.lua';t=p.read_text(encoding='utf-8');t=t.replace('    visual.vehicle:getModData().VCDBedProgress=visual.progress','    visual.vehicle:getModData().VCDBedProgress=visual.progress\n    U.anchor(visual.vehicle,visual.progress)');p.write_text(t,encoding='utf-8')
# All animated donor parts must pass the actual game import and winding checks.
for filename in ['AssetProbe.java','MaterialProbe.java']:
 p=r/'tests'/filename;t=p.read_text();t=t.replace('new String[]{"VCD_Carrier",','new String[]{"VCD_WinchDrum","VCD_WinchStowed","VCD_WinchHook","VCD_Carrier",');p.write_text(t)

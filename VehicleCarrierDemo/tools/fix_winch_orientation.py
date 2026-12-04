from pathlib import Path
p=Path('VehicleCarrierDemo/Contents/mods/Flatbed Recovery Truck/42/media/lua/client/VCD/Winch.lua');t=p.read_text();t=t.replace('    local yaw=-math.atan2(dx,dz)*180/math.pi\n    local pitch=math.atan2(-dy,math.sqrt(dx*dx+dz*dz))*180/math.pi', '''    -- PZ uses rotateXYZ and negates the script Y angle. Solve that order,
    -- rather than yaw/pitch for a different matrix convention.
    local forward=dz>=0 and 1 or -1
    local yaw=math.atan2(dx,forward*math.sqrt(dy*dy+dz*dz))*180/math.pi
    local pitch=math.atan2(-dy*forward,math.abs(dz))*180/math.pi''');p.write_text(t)
p=Path('VehicleCarrierDemo/tests/WinchRenderProbe.java');t=p.read_text();t=t.replace('float yaw=(float)-Math.toDegrees(Math.atan2(delta.x,delta.z)),pitch=(float)Math.toDegrees(Math.atan2(-delta.y,Math.hypot(delta.x,delta.z)));','float forward=delta.z>=0?1:-1;float yaw=(float)Math.toDegrees(Math.atan2(delta.x,forward*Math.hypot(delta.y,delta.z))),pitch=(float)Math.toDegrees(Math.atan2(-delta.y*forward,Math.abs(delta.z)));');p.write_text(t)

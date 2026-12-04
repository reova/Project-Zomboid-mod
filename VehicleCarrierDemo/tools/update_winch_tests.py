from pathlib import Path
p=Path('VehicleCarrierDemo/tools/build_supplied_assets.py');t=p.read_text();i=t.index('# Thin steel cable segments');t=t[:i]+'''# Flexible paid-out continuation of the original wound steel cable. The drum and
# hook retain donor topology/UV; the extending section uses a matching 3-strand lay.
verts=[];normals=[];faces=[]
for strand in range(3):
 for step in range(8):
  for side in range(4):
   base=len(verts)
   for k,j in [(step,side),(step,side+1),(step+1,side+1),(step+1,side)]:
    spin=k*math.pi/4+strand*2*math.pi/3;angle=j*math.pi/2+spin
    verts.append([.003*math.cos(spin)+.0018*math.cos(angle),.003*math.sin(spin)+.0018*math.sin(angle),k*.22/8])
    normals.append([math.cos(angle),math.sin(angle),0])
   faces.extend([[base,base+1,base+2],[base,base+2,base+3]])
# Flat normals guarantee consistent lighting on the tiny helical facets.
for face in faces:
 a,b,c=[verts[i] for i in face];u=[b[k]-a[k] for k in range(3)];v=[c[k]-a[k] for k in range(3)]
 # Shared quad corner normals remain outward even under the twist.
write_x('VCD_Cable',{'vertices':verts,'normals':normals,'faces':faces,'uv':[[.5,.5]]*len(verts)})
print('Built supplied truck, original animated winch/hook and paid-out steel cable')
''';t=t.replace("# Flat normals guarantee consistent lighting on the tiny helical facets.\nfor face in faces:\n a,b,c=[verts[i] for i in face];u=[b[k]-a[k] for k in range(3)];v=[c[k]-a[k] for k in range(3)]\n # Shared quad corner normals remain outward even under the twist.\n",'');p.write_text(t)
p=Path('VehicleCarrierDemo/tests/flow_test.lua');t=p.read_text();t=t.replace("local initialZ=VCD.z", """local initialZ=VCD.z
local initialAngle=VCD.carrier.md.VCDWinchAnimation.angle
local initialLength=VCD.carrier.md.VCDWinchAnimation.length
check(not VCD.carrier.part.visibleModels.stowed and VCD.carrier.part.visibleModels.hook,'original parked hook replaced by deployed original hook')""")
t=t.replace("VCD.command('winchStop');local paused=VCD.z;ticks(60)","""local wound=VCD.carrier.md.VCDWinchAnimation
check(wound.length<initialLength and wound.angle~=initialAngle,'actual cable shortening turns original spool')
local expected=(initialAngle+(initialLength-wound.length)/VCDWinch.radius*180/math.pi)%360
check(math.abs(wound.angle-expected)<.00001,'spool angular travel matches measured cable travel')
VCD.command('winchStop');local paused=VCD.z;local pausedAngle=wound.angle;ticks(60)
check(wound.angle==pausedAngle,'spool has no idle motor rotation')""")
t=t.replace("check(VCD.carrier:getVehicleTowing()==broken,'saved winch recreates native towing link')", """check(VCD.carrier:getVehicleTowing()==broken,'saved winch recreates native towing link')
check(math.abs(VCD.carrier.md.VCDWinchAnimation.angle-pausedAngle)<.00001,'save/load preserves original spool orientation')
local outStartAngle=VCD.carrier.md.VCDWinchAnimation.angle
local outStartLength=VCD.carrier.md.VCDWinchAnimation.length""")
t=t.replace("check(VCD.z<paused,'remote payout reverses controlled motion')", """check(VCD.z<paused,'remote payout reverses controlled motion')
local outAnim=VCD.carrier.md.VCDWinchAnimation
check(outAnim.length>outStartLength,'payout increases visible original cable length')
check(math.abs(outAnim.angle-(outStartAngle+(outStartLength-outAnim.length)/VCDWinch.radius*180/math.pi)%360)<.00001,'payout reverses spool by actual travelled distance')""")
t=t.replace("check(not VCD.carrier.part.visibleModels.cable1,'cable hides after locking')", """check(not VCD.carrier.part.visibleModels.cable1,'cable hides after locking')
check(VCD.carrier.part.visibleModels.stowed and not VCD.carrier.part.visibleModels.hook,'donor hook returns to fairlead after disconnect')
local disconnectAngle=VCD.carrier.md.VCDWinchAnimation.angle;ticks(30)
check(disconnectAngle==VCD.carrier.md.VCDWinchAnimation.angle,'disconnected spool remains stopped')""")
p.write_text(t)

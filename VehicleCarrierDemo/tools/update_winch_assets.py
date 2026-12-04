from pathlib import Path
p=Path('VehicleCarrierDemo/tools/export_supplied_model.py');t=p.read_text()
t=t.replace("groups={}\n", """groups={}
# Original MAN loading winch: transverse X spindle, not the folded crane hoist.
winch_center=(.5,-25.33,14.73)
config['winch']={'sourceCenter':winch_center,'center':[winch_center[0]*s,(winch_center[2]+groundShift)*s,-winch_center[1]*s],
 'fairlead':[-3.35*s,(12.65+groundShift)*s,19.4*s],'radius':2.7*s}
""")
t=t.replace(" data=groups.setdefault(group,", " base_group=group\n data=groups.setdefault(group,")
t=t.replace("  mat=o.data.materials", """  group=base_group
  if name=='TC0029':
   pts=[world[v] for v in tri_vertices]
   # Wound original cable and drum core rotate inside the stationary end housings.
   if all(-4.21<p.x<4.95 and -28.3<p.y<-22.40 and 11.7<p.z<17.7 for p in pts):group='VCD_WinchDrum'
   # Original end hook and thimble beyond the fairlead; retain it when parked.
   elif all(.17<p.x<4.18 and -19.94<p.y<-14.2 and 10.8<p.z<13.30 for p in pts):group='VCD_WinchStowed'
  data=groups.setdefault(group,{'vertices':[],'normals':[],'uv':[],'faces':[],'materials':[]})
  mat=o.data.materials""")
t=t.replace("if group=='VCD_Flatbed':", "if group in ('VCD_Flatbed','VCD_WinchStowed'):")
t=t.replace("   elif name in wheel_names", "   elif group=='VCD_WinchDrum':x-=winch_center[0]*s;y-=(winch_center[2]+groundShift)*s;z+=winch_center[1]*s\n   elif name in wheel_names")
t=t.replace("for name,data in groups.items():", """# Same supplied hook, centred on its cable eye for the deployed endpoint.
import copy
hook=copy.deepcopy(groups['VCD_WinchStowed'])
hook_center=(3.35*s,(12.65+groundShift)*s,19.4*s)
hook['vertices']=[[-(p[0]-hook_center[0]),p[1]+deckLevel-hook_center[1],-(p[2]+deckFront-hook_center[2])] for p in hook['vertices']]
hook['normals']=[[-n[0],n[1],-n[2]] for n in hook['normals']]
groups['VCD_WinchHook']=hook
assert len(groups['VCD_WinchDrum']['faces'])>500 and len(hook['faces'])>15
for name,data in groups.items():""")
p.write_text(t)

"""Convert user-supplied MAX scene to normalized PZ meshes with its own material atlas."""
from pathlib import Path
import bpy,bmesh,mathutils,json,math,sys
r=Path(__file__).resolve().parents[1];src=r/'source-assets/supplied-flatbed';out=src/'game-export';out.mkdir(exist_ok=True)
baked='--baked' in sys.argv
bpy.ops.wm.open_mainfile(filepath=str(src/('converted-baked.blend' if baked else 'converted-original.blend')))
# Preserve supplied appearance; remove irrelevant scene objects only in the conversion copy.
# Remove the detailed dashboard and steering assembly; keep exterior shell/glass.
for name in ('TC0030','TC0033'):
 obj=bpy.data.objects.get(name)
 if obj:bpy.data.objects.remove(obj,do_unlink=True)
meshes=[o for o in bpy.data.objects if o.type=='MESH']
materials=[]
for o in meshes:
 for m in o.data.materials:
  if m and m.name not in materials:materials.append(m.name)
material_data=[]
for name in materials:
 m=bpy.data.materials[name];nodes=m.node_tree.nodes if m.use_nodes else []
 material_data.append({'name':name,'color':list(m.diffuse_color),'images':[n.image.filepath for n in nodes if n.type=='TEX_IMAGE' and n.image]})
s=6/(218.299999-(-33.51));deckFront=33.51*s;deckRear=-218.299999*s;groundShift=13.4;deckLevel=(6.891733+groundShift)*s
config={'baked':baked,'scale':s,'deck':deckLevel,'front':deckFront,'rear':deckRear,'park':deckFront-2.9,'length':6,'doorBases':{},'wheels':{}}
groups={}
# Original MAN loading winch: transverse X spindle, not the folded crane hoist.
winch_center=(.5,-25.33,14.73)
config['winch']={'sourceCenter':winch_center,'center':[-winch_center[0]*s,(winch_center[2]+groundShift)*s,-winch_center[1]*s],
 'fairlead':[3.35*s,(12.65+groundShift)*s,19.4*s],'radius':2.7*s}
wheel_names={'TC0039':'VCD_Wheel','TC0044':'VCD_WheelR','TC0040':'VCD_RearWheel','TC0045':'VCD_RearWheelR'}
for o in meshes:
 name=o.name
 if name=='TC0029':group='VCD_Flatbed'
 elif name=='TC0007':group='VCD_DoorL'
 elif name=='TC0008':group='VCD_DoorR'
 elif name=='TC0041':group='VCD_WindowL'
 elif name=='TC0042':group='VCD_WindowR'
 elif name=='TC0043':group='VCD_Windshield'
 elif name in wheel_names:group=wheel_names[name]
 else:group='VCD_Carrier'
 # Join coincident geometric vertices BEFORE decimation. Imported material/UV
 # seams had split nearly every surface; decimating those loose faces tore the shell.
 if not baked:
  bm=bmesh.new();bm.from_mesh(o.data)
  if name in ('TC0002','TC0006','TC0027'):
   interior=[]
   for face in bm.faces:
    points=[o.matrix_world@v.co for v in face.verts]
    if all(abs(p.x)<35 and -143<p.y<-64 and 4<p.z<68 for p in points):interior.append(face)
   bmesh.ops.delete(bm,geom=interior,context='FACES')
  bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.0001)
  bmesh.ops.dissolve_degenerate(bm,edges=list(bm.edges),dist=.000001)
  bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
  bm.to_mesh(o.data);bm.free();o.data.update()
 targets={'TC0002':24000,'TC0006':15000,'TC0028':8000,'TC0027':11000,'TC0038':3000,'TC0005':4000,'TC0029':6500,'TC0007':7000,'TC0008':7000,'TC0039':3500,'TC0044':3500,'TC0040':3000,'TC0045':3000}
 o.data.calc_loop_triangles();triangles=len(o.data.loop_triangles)
 target=targets.get(name,1000)
 if not baked and triangles>target:
  bpy.context.view_layer.objects.active=o;o.select_set(True)
  mod=o.modifiers.new('PZ_game_LOD','DECIMATE');mod.ratio=target/triangles;mod.use_collapse_triangulate=True
  bpy.ops.object.modifier_apply(modifier=mod.name);o.select_set(False)
 if not baked:
  bpy.context.view_layer.objects.active=o
  if o.data.has_custom_normals:bpy.ops.mesh.customdata_custom_splitnormals_clear()
  for face in o.data.polygons:face.use_smooth=True
  o.data.set_sharp_from_angle(angle=math.radians(45))
 o.data.calc_loop_triangles()
 world=[o.matrix_world@v.co for v in o.data.vertices]
 # Use original component bounds for axle centers, not decimation-dependent bounds.
 original=json.loads((src/'scene-inspect.json').read_text());bounds=next(x for x in original if x['name']==name)
 center=[(bounds['min'][i]+bounds['max'][i])/2 for i in range(3)]
 if name in wheel_names:
  config['wheels'][group]={'offset':[center[0]*s,(center[2]+groundShift)*s,-center[1]*s],'radius':(bounds['max'][2]-bounds['min'][2])*s/2,'width':(bounds['max'][0]-bounds['min'][0])*s}
 if group in ('VCD_DoorL','VCD_DoorR','VCD_WindowL','VCD_WindowR'):
  side=1 if group.endswith('L') else -1;hinge=(-side*40.9*s,0,150.1*s)
  config['doorBases'][group]=[-hinge[0],0,hinge[2]]
 else:hinge=(0,0,0)
 base_group=group
 data=groups.setdefault(group,{'vertices':[],'normals':[],'uv':[],'faces':[],'materials':[]})
 uv=o.data.uv_layers.active.data if o.data.uv_layers.active else None
 triangles=[(tuple(t.vertices),tuple(t.loops),t.material_index) for t in o.data.loop_triangles]
 for tri_vertices,tri_loops,tri_material in triangles:
  group=base_group
  if name=='TC0029':
   pts=[world[v] for v in tri_vertices]
   # Wound original cable and drum core rotate inside the stationary end housings.
   if all(-4.21<p.x<4.95 and -28.3<p.y<-22.40 and 11.7<p.z<17.7 for p in pts):group='VCD_WinchDrum'
   # Original end hook and thimble beyond the fairlead; retain it when parked.
   elif all(.17<p.x<4.18 and -19.94<p.y<-14.2 and 10.8<p.z<13.30 for p in pts):group='VCD_WinchStowed'
  data=groups.setdefault(group,{'vertices':[],'normals':[],'uv':[],'faces':[],'materials':[]})
  mat=o.data.materials[min(tri_material,len(o.data.materials)-1)] if o.data.materials else None
  material=materials.index(mat.name) if mat else 0
  row,col=divmod(material,8)
  start=len(data['vertices'])
  points=[]
  for vid,li in zip(tri_vertices,tri_loops):
   p=world[vid];x,y,z=-p.x*s,(p.z+groundShift)*s,-p.y*s
   if group in ('VCD_Flatbed','VCD_WinchStowed'):y-=deckLevel;z-=deckFront
   elif group=='VCD_WinchDrum':x+=winch_center[0]*s;y-=(winch_center[2]+groundShift)*s;z+=winch_center[1]*s
   elif name in wheel_names:x+=center[0]*s;y-=(center[2]+groundShift)*s;z+=center[1]*s
   else:x-=hinge[0];y-=hinge[1];z-=hinge[2]
   points.append((x,y,z))
   u,v=uv[li].uv if uv else (.5,.5)
   u=u%1 if u<0 or u>1 else u;v=v%1 if v<0 or v>1 else v
   data['uv'].append((u,1-v) if baked else ((col*256+4+u*248)/2048,(row*256+4+(1-v)*248)/2048))
  a,b,c=[mathutils.Vector(p) for p in points];n=(b-a).cross(c-a)
  if n.length<1e-12:
   del data['uv'][-3:];continue
  n.normalize();data['vertices']+=points
  nm=o.matrix_world.to_3x3().inverted().transposed()
  for li in tri_loops:
   nn=nm@o.data.corner_normals[li].vector;nn.normalize();data['normals'].append([-nn.x,nn.z,-nn.y])
  face=[start,start+2,start+1]
  outward=-n
  if o.matrix_world.to_3x3().determinant()<0:face=[start,start+1,start+2];outward=n
  average=mathutils.Vector([sum(v[k] for v in data['normals'][-3:]) for k in range(3)])
  if outward.dot(average)<0:data['normals'][-3:]=[list(outward)]*3
  data['faces'].append(face);data['materials'].append(material)
# Same supplied hook, centred on its cable eye for the deployed endpoint.
import copy
hook=copy.deepcopy(groups['VCD_WinchStowed'])
hook_center=(-3.35*s,(12.65+groundShift)*s,19.4*s)
hook['vertices']=[[-(p[0]-hook_center[0]),p[1]+deckLevel-hook_center[1],-(p[2]+deckFront-hook_center[2])] for p in hook['vertices']]
hook['normals']=[[-n[0],n[1],-n[2]] for n in hook['normals']]
groups['VCD_WinchHook']=hook
assert len(groups['VCD_WinchDrum']['faces'])>500 and len(hook['faces'])>15
for name,data in groups.items():
 (out/(name+'.json')).write_text(json.dumps(data))
(out/'config.json').write_text(json.dumps(config,indent=2));(out/'materials.json').write_text(json.dumps(material_data,indent=2))
if not baked:bpy.ops.wm.save_as_mainfile(filepath=str(src/'converted-game-lod.blend'))
print('GAME_EXPORT',[(k,len(v['faces'])) for k,v in groups.items()],flush=True)

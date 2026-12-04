from pathlib import Path
import bpy,json,math,mathutils
r=Path(__file__).resolve().parents[1];src=r/'source-assets/supplied-flatbed/game-export';cfg=json.loads((src/'config.json').read_text());out=r/'previews';out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True);scene=bpy.context.scene
atlas=bpy.data.images.load(str(r/'Contents/mods/Flatbed Recovery Truck/42/media/textures/Vehicles/VCD_SourceAtlasHD.png'))
mat=bpy.data.materials.new('Supplied materials');mat.use_nodes=True
node=mat.node_tree.nodes.new('ShaderNodeTexImage');node.image=atlas;mat.node_tree.nodes.active=node
mat.node_tree.links.new(node.outputs['Color'],mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
objects={}
for file in src.glob('VCD_*.json'):
 data=json.loads(file.read_text());name=file.stem
 verts=[(p[0],-p[2],p[1]) for p in data['vertices']]
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],data['faces']);mesh.update()
 uv=mesh.uv_layers.new()
 for face in mesh.polygons:
  face.use_smooth=True
  for li in face.loop_indices:
   idx=mesh.loops[li].vertex_index;u,v=data['uv'][idx];uv.data[li].uv=(u,1-v)
 try:mesh.normals_split_custom_set_from_vertices([(n[0],-n[2],n[1]) for n in data['normals']])
 except Exception:pass
 obj=bpy.data.objects.new(name,mesh);scene.collection.objects.link(obj);mesh.materials.append(mat);objects[name]=obj
 if name in cfg['wheels']:
  x,y,z=cfg['wheels'][name]['offset'];obj.location=(-x,-z,y)
 elif name in cfg['doorBases']:
  x,y,z=cfg['doorBases'][name];obj.location=(-x,-z,y)
 elif name=='VCD_WinchDrum':
  x,y,z=cfg['winch']['center'];obj.location=(x,-z,y)
 elif name=='VCD_WinchHook':obj.hide_render=True
 elif name in ('VCD_Flatbed','VCD_WinchStowed'):obj.location=(0,-cfg['front'],cfg['deck'])
 if 'Window' in name or 'Windshield' in name:
  glass=bpy.data.materials.get('Preview glass') or bpy.data.materials.new('Preview glass');glass.diffuse_color=(.18,.35,.4,.28);obj.data.materials.clear();obj.data.materials.append(glass)
cam=bpy.data.cameras.new('Camera');co=bpy.data.objects.new('Camera',cam);scene.collection.objects.link(co);co.location=(11,-13,8)
co.rotation_euler=(mathutils.Vector((0,0,1))-co.location).to_track_quat('-Z','Y').to_euler();cam.type='ORTHO';cam.ortho_scale=12.5;scene.camera=co
scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=1400;scene.render.resolution_y=900;scene.render.resolution_percentage=100
scene.display.shading.light='STUDIO';scene.display.shading.color_type='TEXTURE';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True
scene.world=bpy.data.worlds.new('World');scene.world.color=(.30,.32,.34);scene.display.shading.background_type='WORLD'
scene.render.image_settings.file_format='PNG';scene.render.filepath=str(out/'supplied-truck-transport.png');bpy.ops.render.render(write_still=True)
bed=objects['VCD_Flatbed'];pitch=math.asin((.67+cfg['deck']+.85)/6);bed.location=(0,-(cfg['front']-3.8),cfg['deck']+.85);bed.rotation_euler[0]=-pitch
drum=objects['VCD_WinchDrum'];drum.parent=bed;drum.location=(cfg['winch']['center'][0],-(cfg['winch']['center'][2]-cfg['front']),cfg['winch']['center'][1]-cfg['deck'])
stowed=objects['VCD_WinchStowed'];stowed.parent=bed;stowed.location=(0,0,0)
cam.ortho_scale=15;co.rotation_euler=(mathutils.Vector((0,1.5,1))-co.location).to_track_quat('-Z','Y').to_euler()
scene.render.filepath=str(out/'supplied-truck-loading.png');bpy.ops.render.render(write_still=True)

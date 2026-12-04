from pathlib import Path
import bpy,math
r=Path(__file__).resolve().parents[1];src=r/'source-assets/supplied-flatbed';bpy.ops.wm.open_mainfile(filepath=str(src/'converted-game-lod.blend'))
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=4
atlas=bpy.data.images.new('VCD_BakedAlbedo',width=8192,height=8192,alpha=False)
atlas.colorspace_settings.name='sRGB'
objects=[];bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.data.objects:
 if obj.type!='MESH' or obj.name in {'TC0041','TC0042','TC0043'}:continue
 objects.append(obj);obj.select_set(True)
 original=obj.data.uv_layers.active.name
 for idx,source in enumerate(list(obj.data.materials)):
  if not source:continue
  material=source.copy();obj.data.materials[idx]=material;material.use_nodes=True;nodes=material.node_tree.nodes;links=material.node_tree.links
  bsdf=nodes.get('Principled BSDF');surface=nodes.get('Material Output')
  uvnode=nodes.new('ShaderNodeUVMap');uvnode.uv_map=original
  for node in list(nodes):
   if node.type=='TEX_IMAGE' and not node.inputs['Vector'].is_linked:links.new(uvnode.outputs['UV'],node.inputs['Vector'])
  emit=nodes.new('ShaderNodeEmission')
  if bsdf.inputs['Base Color'].is_linked:
   color=bsdf.inputs['Base Color'].links[0].from_socket
   links.new(color,emit.inputs[0])
  else:emit.inputs[0].default_value=bsdf.inputs['Base Color'].default_value
  links.new(emit.outputs[0],surface.inputs['Surface'])
  target=nodes.new('ShaderNodeTexImage');target.image=atlas
  nodes.active=target
 obj.data.uv_layers.new(name='VCD_Baked')
 obj.data.uv_layers.active=obj.data.uv_layers['VCD_Baked'];obj.data.uv_layers['VCD_Baked'].active_render=True
bpy.context.view_layer.objects.active=objects[0]
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.0015,area_weight=1.0,scale_to_bounds=True)
bpy.ops.object.mode_set(mode='OBJECT')
# Bake one joined temporary copy. Original objects retain their UV layers and
# identities for export; this avoids rebuilding the entire 8K scene per object.
bpy.ops.object.duplicate(linked=False)
copies=list(bpy.context.selected_objects)
bpy.context.view_layer.objects.active=copies[0]
bpy.ops.object.join()
bake_object=bpy.context.object
bake_object.name='VCD_TEMP_BAKE'
for obj in objects:obj.hide_render=True
scene.render.bake.margin=16;scene.render.bake.use_clear=True
bpy.ops.object.bake(type='EMIT',use_clear=True,margin=16)
# Use the uncompressed TGA writer, then encode PNG with the external validator.
# Streamed PNG writes were truncated here; the builder validates an in-memory PNG before one write.
scene.render.image_settings.file_format='TARGA'
scene.render.image_settings.color_mode='RGB'
scene.view_settings.view_transform='Standard'
scene.view_settings.look='None'
scene.view_settings.exposure=0
scene.view_settings.gamma=1
atlas.save_render(str(src/'game-export/VCD_BakedAlbedo.tga'),scene=scene)
atlas.filepath_raw=str(src/'game-export/VCD_BakedAlbedo.png')
bpy.data.objects.remove(bake_object,do_unlink=True)
for obj in objects:obj.hide_render=False
bpy.ops.wm.save_as_mainfile(filepath=str(src/'converted-baked.blend'))
print('BAKE_COMPLETE',len(objects),flush=True)

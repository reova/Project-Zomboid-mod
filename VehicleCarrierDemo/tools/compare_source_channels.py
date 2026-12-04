from pathlib import Path
import bpy,mathutils
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(root/'source-assets/supplied-flatbed/converted-original.blend'))
scene=bpy.context.scene
camera=bpy.data.cameras.new('InspectionCamera');obj=bpy.data.objects.new('InspectionCamera',camera);scene.collection.objects.link(obj)
obj.location=(340,-490,290);direction=mathutils.Vector((0,25,20))-obj.location;obj.rotation_euler=direction.to_track_quat('-Z','Y').to_euler();camera.type='ORTHO';camera.ortho_scale=530;scene.camera=obj
scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=1200;scene.render.resolution_y=850;scene.render.resolution_percentage=100
scene.display.shading.light='STUDIO';scene.display.shading.color_type='MATERIAL';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True
scene.display.shading.background_type='WORLD';scene.world=bpy.data.worlds.new('PreviewWorld');scene.world.color=(.28,.30,.32)
scene.display.shading.color_type='TEXTURE'
for m in bpy.data.materials:
 if m.use_nodes:
  nodes=[n for n in m.node_tree.nodes if n.type=='TEX_IMAGE']
  if nodes:m.node_tree.nodes.active=nodes[0]
scene.render.image_settings.file_format='PNG'
for name in ['UVMap','UVMap_1','UVMap_2','UVMap_3','UVMap_4']:
 for o in bpy.data.objects:
  if o.type=='MESH' and name in o.data.uv_layers:
   o.data.uv_layers.active=o.data.uv_layers[name];o.data.uv_layers[name].active_render=True
 scene.render.filepath=str(root/'source-assets/supplied-flatbed'/('uv-test-'+name+'.png'));bpy.ops.render.render(write_still=True)

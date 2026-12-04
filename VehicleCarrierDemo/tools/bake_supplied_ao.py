from pathlib import Path
import bpy
r=Path(__file__).resolve().parents[1];src=r/'source-assets/supplied-flatbed'
bpy.ops.wm.open_mainfile(filepath=str(src/'converted-baked.blend'))
bpy.ops.object.select_all(action='DESELECT')
objects=[o for o in bpy.data.objects if o.type=='MESH' and o.name not in {'TC0041','TC0042','TC0043'}]
for o in objects:o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();o=bpy.context.object
atlas=bpy.data.images.new('VCD_AO',width=2048,height=2048,alpha=False);atlas.colorspace_settings.name='Non-Color'
mat=bpy.data.materials.new('VCD_CavityBake');mat.use_nodes=True;n=mat.node_tree.nodes;l=mat.node_tree.links
n.clear();out=n.new('ShaderNodeOutputMaterial');emit=n.new('ShaderNodeEmission');ao=n.new('ShaderNodeAmbientOcclusion');ao.inputs['Distance'].default_value=8;ao.samples=16
l.new(ao.outputs['AO'],emit.inputs['Color']);l.new(emit.outputs[0],out.inputs['Surface']);target=n.new('ShaderNodeTexImage');target.image=atlas;n.active=target
for slot in o.material_slots:slot.material=mat
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=1
bpy.ops.object.bake(type='EMIT',use_clear=True,margin=4)
sc.render.image_settings.file_format='TARGA';sc.render.image_settings.color_mode='RGB';sc.view_settings.view_transform='Standard';sc.view_settings.look='None';sc.view_settings.exposure=0;sc.view_settings.gamma=1
atlas.save_render(str(src/'game-export/VCD_AO.tga'),scene=sc)
print('AO_BAKE_COMPLETE',flush=True)

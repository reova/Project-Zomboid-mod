import bpy,mathutils
from pathlib import Path
r=Path(__file__).resolve().parents[1];s=r/'source-assets/supplied-flatbed'
bpy.ops.wm.open_mainfile(filepath=str(s/'converted-baked.blend'))
for o in list(bpy.data.objects):
 if o.type=='MESH' and o.name!='TC0029':o.hide_render=True
sc=bpy.context.scene
cam=bpy.data.cameras.new('Inspect');ob=bpy.data.objects.new('Inspect',cam);sc.collection.objects.link(ob);ob.location=(35,12,40);target=mathutils.Vector((0,-24,15));ob.rotation_euler=(target-ob.location).to_track_quat('-Z','Y').to_euler();cam.type='ORTHO';cam.ortho_scale=38;sc.camera=ob
sc.render.engine='BLENDER_WORKBENCH';sc.render.resolution_x=1100;sc.render.resolution_y=800;sc.render.resolution_percentage=100;sc.display.shading.light='STUDIO';sc.display.shading.color_type='TEXTURE';sc.display.shading.show_cavity=True;sc.render.filepath=str(r/'previews/winch-source-closeup.png');bpy.ops.render.render(write_still=True)


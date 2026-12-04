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
scene.render.image_settings.file_format='PNG';scene.render.filepath=str(root/'source-assets/supplied-flatbed/source-model.png');bpy.ops.render.render(write_still=True)

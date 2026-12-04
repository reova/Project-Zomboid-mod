from pathlib import Path
import bpy,mathutils,math
exec((Path(__file__).parent/'render_supplied_game.py').read_text().split("cam=bpy.data.cameras.new")[0])
cam=bpy.data.cameras.new('WinchCamera');co=bpy.data.objects.new('WinchCamera',cam);scene.collection.objects.link(co)
x,y,z=cfg['winch']['center'];target=mathutils.Vector((x,-z,y));co.location=target+mathutils.Vector((.7,1.0,.65));co.rotation_euler=(target-co.location).to_track_quat('-Z','Y').to_euler();cam.type='ORTHO';cam.ortho_scale=1.05;scene.camera=co
scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=1000;scene.render.resolution_y=720;scene.render.resolution_percentage=100;scene.display.shading.light='STUDIO';scene.display.shading.color_type='TEXTURE';scene.display.shading.show_cavity=True
scene.world=bpy.data.worlds.new('World');scene.world.color=(.3,.32,.34);scene.display.shading.background_type='WORLD'
scene.render.filepath=str(out/'winch-rig-stowed.png');bpy.ops.render.render(write_still=True)
objects['VCD_WinchDrum'].rotation_euler.x=math.radians(-80)
scene.render.filepath=str(out/'winch-rig-rotated.png');bpy.ops.render.render(write_still=True)

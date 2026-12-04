from pathlib import Path
import bpy
r=Path(__file__).resolve().parents[1];path=r/'source-assets/supplied-flatbed/converted-original.blend';bpy.ops.wm.open_mainfile(filepath=str(path))
for o in bpy.data.objects:
 if o.type=='MESH' and o.data.uv_layers:
  best=max(o.data.uv_layers,key=lambda layer:len({(round(d.uv.x,7),round(d.uv.y,7)) for d in layer.data}))
  best.name='VCD_SourceUV';o.data.uv_layers.active=best;best.active_render=True
bpy.ops.wm.save_as_mainfile(filepath=str(path))

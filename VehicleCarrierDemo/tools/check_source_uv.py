from pathlib import Path
import bpy
r=Path(__file__).resolve().parents[1];bpy.ops.wm.open_mainfile(filepath=str(r/'source-assets/supplied-flatbed/converted-game-lod.blend'))
for o in bpy.data.objects:
 if o.type=='MESH' and o.name in ['TC0002','TC0007','TC0029','TC0039']:print(o.name,[(u.name,u.active_render) for u in o.data.uv_layers], 'active',o.data.uv_layers.active_index)

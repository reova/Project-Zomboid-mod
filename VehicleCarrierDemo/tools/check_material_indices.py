from pathlib import Path
import bpy,collections
r=Path(__file__).resolve().parents[1];bpy.ops.wm.open_mainfile(filepath=str(r/'source-assets/supplied-flatbed/converted-original.blend'))
for o in bpy.data.objects:
 if o.type=='MESH' and o.name in ['TC0002','TC0003','TC0007','TC0029','TC0039']:print(o.name,len(o.data.materials),collections.Counter(p.material_index for p in o.data.polygons))

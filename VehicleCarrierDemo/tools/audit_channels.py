from pathlib import Path
import bpy,collections,hashlib
r=Path(__file__).resolve().parents[1];bpy.ops.wm.open_mainfile(filepath=str(r/'source-assets/supplied-flatbed/converted-original.blend'))
for name in ['TC0002','TC0007','TC0028','TC0029']:
 o=bpy.data.objects[name];print(name,[(i,m.name) for i,m in enumerate(o.data.materials)])
 for uv in o.data.uv_layers:
  coords=[tuple(d.uv) for d in uv.data];print(uv.name, len(set(coords)),coords[:3],hashlib.md5(str(coords).encode()).hexdigest())
 print(collections.Counter(p.material_index for p in o.data.polygons))

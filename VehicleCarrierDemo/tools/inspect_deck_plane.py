from pathlib import Path
import bpy,json,mathutils
r=Path(__file__).resolve().parents[1];bpy.ops.wm.open_mainfile(filepath=str(r/'source-assets/supplied-flatbed/converted-original.blend'))
o=bpy.data.objects['TC0029'];o.data.calc_loop_triangles();arr=[]
for t in o.data.loop_triangles:
 p=[o.matrix_world@o.data.vertices[i].co for i in t.vertices];n=(p[1]-p[0]).cross(p[2]-p[0]);area=n.length*.5
 if area>100:arr.append((area,list(sum(p,mathutils.Vector())/3),list(n.normalized())))
print(sorted(arr,reverse=True)[:12])

import bpy,bmesh,json
from pathlib import Path
r=Path(__file__).resolve().parents[1];s=r/'source-assets/supplied-flatbed'
bpy.ops.wm.open_mainfile(filepath=str(s/'converted-baked.blend'));o=bpy.data.objects['TC0029'];bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.002);bm.verts.ensure_lookup_table();unseen=set(bm.verts);out=[]
while unseen:
 todo=[unseen.pop()];part=set(todo)
 while todo:
  v=todo.pop();n={e.other_vert(v) for e in v.link_edges}&unseen;unseen.difference_update(n);part.update(n);todo.extend(n)
 pts=[o.matrix_world@v.co for v in part];lo=[min(p[k] for p in pts) for k in range(3)];hi=[max(p[k] for p in pts) for k in range(3)]
 if lo[1]>-32 and hi[1]<-13 and lo[0]>-15 and hi[0]<15:out.append((len(part),[round(v,3) for v in lo],[round(v,3) for v in hi]))
print(sorted(out,reverse=True)[:45])

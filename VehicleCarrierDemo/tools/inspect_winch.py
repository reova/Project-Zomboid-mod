import bpy,json
from pathlib import Path
r=Path(__file__).resolve().parents[1];s=r/'source-assets/supplied-flatbed'
bpy.ops.wm.open_mainfile(filepath=str(s/'converted-baked.blend'))
results={}
for name in ['TC0029','TC0028']:
 o=bpy.data.objects[name];mesh=o.data;adj={v.index:set() for v in mesh.vertices}
 for e in mesh.edges:
  a,b=e.vertices;adj[a].add(b);adj[b].add(a)
 unseen=set(adj);parts=[]
 while unseen:
  todo=[min(unseen)];ids=set(todo);unseen.difference_update(ids)
  while todo:
   i=todo.pop();new=adj[i]&unseen;unseen.difference_update(new);ids.update(new);todo.extend(new)
  pts=[o.matrix_world@mesh.vertices[i].co for i in ids]
  parts.append({'id':min(ids),'count':len(ids),'min':[min(p[k] for p in pts) for k in range(3)],'max':[max(p[k] for p in pts) for k in range(3)],'verts':sorted(ids)})
 results[name]=parts
(s/'winch-components.json').write_text(json.dumps(results))
print([(n,[(p['id'],p['count'],[round(v,2) for v in p['min']],[round(v,2) for v in p['max']]) for p in ps if p['count']>30]) for n,ps in results.items()])

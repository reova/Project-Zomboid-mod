from pathlib import Path
import bpy,json,collections
r=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(r/'source-assets/supplied-flatbed/converted-original.blend'))
info={}
for name in ['TC0029','TC0006','TC0028']:
 o=bpy.data.objects[name];bins=collections.Counter(round((o.matrix_world@v.co).z,1) for v in o.data.vertices)
 info[name]=bins.most_common(14)
materials=[]
for m in bpy.data.materials:
 nodes=m.node_tree.nodes if m.use_nodes else []
 materials.append({'name':m.name,'diffuse':list(m.diffuse_color),'textures':[{'path':n.image.filepath,'size':list(n.image.size)} for n in nodes if n.type=='TEX_IMAGE' and n.image]})
(r/'source-assets/supplied-flatbed/material-inspect.json').write_text(json.dumps({'z_bins':info,'materials':materials},indent=2))
print(json.dumps(info))

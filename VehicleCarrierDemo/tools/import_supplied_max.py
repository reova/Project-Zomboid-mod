from pathlib import Path
import bpy,importlib.util,json,mathutils
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
spec=importlib.util.spec_from_file_location('max_reader',root/'tools/vendor/io_scene_max/source/import_max.py')
module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
class Reporter:
 def report(self,levels,message):print(levels,message,flush=True)
module.load(Reporter(),bpy.context,filepath=str(root/'source-assets/supplied-flatbed/2022.max'),object_filter={'MATERIAL','UV','PRIMITIVE','EMPTY'},use_image_search=True)
# MAX includes auxiliary/color channels. Select the actual varying texture coordinates.
for obj in bpy.data.objects:
 if obj.type=='MESH' and obj.data.uv_layers:
  best=max(obj.data.uv_layers,key=lambda layer:len({(round(d.uv.x,7),round(d.uv.y,7)) for d in layer.data}))
  best.name='VCD_SourceUV';obj.data.uv_layers.active=best;best.active_render=True
result=[]
for obj in bpy.data.objects:
 if obj.type!='MESH':continue
 pts=[obj.matrix_world@mathutils.Vector(p) for p in obj.bound_box]
 result.append({'name':obj.name,'vertices':len(obj.data.vertices),'polygons':len(obj.data.polygons),'min':[min(p[i] for p in pts) for i in range(3)],'max':[max(p[i] for p in pts) for i in range(3)],'materials':[m.name if m else '' for m in obj.data.materials]})
(root/'source-assets/supplied-flatbed/scene-inspect.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'source-assets/supplied-flatbed/converted-original.blend'))
print('IMPORTED',len(result),'meshes',sum(r['vertices'] for r in result),'vertices',flush=True)

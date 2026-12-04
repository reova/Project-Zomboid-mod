from pathlib import Path
import bpy
r=Path(__file__).resolve().parents[1];bpy.ops.wm.open_mainfile(filepath=str(r/'source-assets/supplied-flatbed/converted-original.blend'))
for m in list(bpy.data.materials)[:12]:
 n=m.node_tree.nodes.get('Principled BSDF') if m.use_nodes else None
 if not n:continue
 print(m.name, 'base',list(n.inputs['Base Color'].default_value),'links',[(l.from_node.name,l.from_socket.name,getattr(getattr(l.from_node,'image',None),'filepath','')) for l in n.inputs['Base Color'].links])

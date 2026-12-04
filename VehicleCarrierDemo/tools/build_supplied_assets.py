from pathlib import Path
import json,math,shutil,io
from PIL import Image,ImageChops
r=Path(__file__).resolve().parents[1];src=r/'source-assets/supplied-flatbed';exports=src/'game-export';media=r/'Contents/mods/Flatbed Recovery Truck/42/media'
config=json.loads((exports/'config.json').read_text())
if not config.get('baked'):raise RuntimeError('Re-export the properly baked source model before building')
textures=media/'textures/Vehicles';textures.mkdir(exist_ok=True,parents=True)
tga=exports/'VCD_BakedAlbedo.tga'
png=exports/'VCD_BakedAlbedo.png'
if tga.exists() and (not png.exists() or tga.stat().st_mtime>png.stat().st_mtime):
 with Image.open(tga) as source:
  source.load()
  buffer=io.BytesIO();source.convert('RGB').save(buffer,format='PNG')
  png.write_bytes(buffer.getvalue())
with Image.open(exports/'VCD_BakedAlbedo.png') as atlas:
 atlas.load()
 if atlas.size!=(8192,8192):raise RuntimeError('Expected complete 8192px HD atlas')
# Cavity shading from the donor geometry, separate from unmodified source colour.
with Image.open(exports/'VCD_AO.tga') as ao:
 ao.load();cavity=ao.convert('L').resize((8192,8192),Image.Resampling.BILINEAR)
 cavity=cavity.point(lambda v:round(220+35*v/255))
with Image.open(png) as colour:
 shaded=ImageChops.multiply(colour.convert('RGB'),Image.merge('RGB',(cavity,cavity,cavity)))
 buf=io.BytesIO();shaded.save(buf,format='PNG')
 (textures/'VCD_SourceAtlasHD.png').write_bytes(buf.getvalue())
with Image.open(textures/'VCD_SourceAtlasHD.png') as copied:copied.load()
# Unclassified opaque mask: black is the native roof mask, not a neutral value.
Image.new('RGBA',(16,16),(17,37,59,255)).save(textures/'VCD_NeutralMask.png')
glass=Image.new('RGBA',(16,16),(76,114,130,255));glass.save(textures/'VCD_SourceGlass.png')
Image.new('RGBA',(16,16),(45,48,50,255)).save(textures/'VCD_Cable.png')
def write_x(name,data):
 def arr(items):return ',\n'.join(';'.join(f'{v:.7f}' for v in row)+';' for row in items)+';\n'
 vertices=data['vertices'];faces=data['faces'];normals=data['normals'];uv=data['uv']
 face_text=',\n'.join('3;'+','.join(map(str,f))+';' for f in faces)+';\n'
 text=f'xof 0303txt 0032\nFrame Root {{\nMesh {name} {{\n{len(vertices)};\n'+arr(vertices)+f'{len(faces)};\n'+face_text
 text+=f'MeshNormals {{\n{len(normals)};\n'+arr(normals)+f'{len(faces)};\n'+face_text+'}\n'
 text+=f'MeshTextureCoords {{\n{len(uv)};\n'+arr(uv)+'}\n}\n}\n'
 (media/'models_X'/f'{name}.x').write_text(text)
from refine_geometry import flatbed_details,body_hardware
for f in exports.glob('VCD_*.json'):
 data=json.loads(f.read_text())
 if f.stem=='VCD_Flatbed':data=flatbed_details(data,exports,r/'build/model-details.json')
 if f.stem=='VCD_Carrier':data=body_hardware(data,exports)
 write_x(f.stem,data)
# Flexible paid-out continuation of the original wound steel cable. The drum and
# hook retain donor topology/UV; the extending section uses a matching 3-strand lay.
verts=[];normals=[];faces=[]
for strand in range(3):
 for step in range(8):
  for side in range(4):
   base=len(verts)
   for k,j in [(step,side),(step,side+1),(step+1,side+1),(step+1,side)]:
    spin=k*math.pi/4+strand*2*math.pi/3;angle=j*math.pi/2+spin
    verts.append([.003*math.cos(spin)+.0018*math.cos(angle),.003*math.sin(spin)+.0018*math.sin(angle),k*.22/8])
    normals.append([math.cos(angle),math.sin(angle),0])
   faces.extend([[base,base+1,base+2],[base,base+2,base+3]])
write_x('VCD_Cable',{'vertices':verts,'normals':normals,'faces':faces,'uv':[[.5,.5]]*len(verts)})
print('Built supplied truck, original animated winch/hook and paid-out steel cable')

# Low-cost dark dashboard silhouette: avoids seeing bright hidden shell surfaces
# through the windscreen after removal of the donor's high-poly interior.
Image.new('RGBA',(16,16),(26,30,33,255)).save(textures/'VCD_CabinShade.png')
box={'vertices':[],'normals':[],'uv':[],'faces':[]}
lo=[-.79,.90,3.30];hi=[.79,1.09,3.66]
for axis in range(3):
 for side in (0,1):
  other=[k for k in range(3) if k!=axis];base=len(box['vertices']);normal=[0,0,0];normal[axis]=1 if side else -1
  pts=[]
  for a,b in [(0,0),(1,0),(1,1),(0,1)]:
   point=[0,0,0];point[axis]=(hi if side else lo)[axis];point[other[0]]=(hi if a else lo)[other[0]];point[other[1]]=(hi if b else lo)[other[1]];pts.append(point)
  u=[pts[1][k]-pts[0][k] for k in range(3)];v=[pts[2][k]-pts[0][k] for k in range(3)];cross=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
  if sum(cross[k]*normal[k] for k in range(3))<0:pts.reverse()
  box['vertices']+=pts;box['normals']+=[normal]*4;box['uv']+=[[.5,.5]]*4;box['faces']+=[[base,base+1,base+2],[base,base+2,base+3]]
write_x('VCD_CabinShade',box)

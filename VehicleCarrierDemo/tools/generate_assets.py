"""Original low-poly rollback truck assets; no third-party model data."""
from pathlib import Path
import math,json,struct,zlib
from generate_atlas import make_atlas
ROOT=Path(__file__).resolve().parents[1]
MEDIA=ROOT/'Contents/mods/Flatbed Recovery Truck/42/media'
COLORS=[(235,239,236,255),(235,164,30,255),(31,38,44,255),(104,117,126,255),(43,77,94,255),(241,244,220,255),(193,42,34,255),(22,24,28,255),(48,86,111,255),(177,190,196,255),(63,68,71,255),(245,105,22,255),(224,226,224,255),(24,38,51,255),(69,118,138,255),(134,55,33,255)]
def png(path,colors):
 w,h=len(colors),8
 raw=b''.join(b'\0'+b''.join(bytes(c) for c in colors) for _ in range(h))
 def chunk(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
 path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))
class Mesh:
 def __init__(self):self.polys=[]
 def face(self,points,c):self.polys.append((points,c))
 def box(self,x,y,z,sx,sy,sz,c,rx=0):
  points=[]
  for a,b,d in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]:
   b*=sy/2;d*=sz/2;points.append((x+a*sx/2,y+b*math.cos(rx)-d*math.sin(rx),z+b*math.sin(rx)+d*math.cos(rx)))
  for f in [(0,3,2,1),(4,5,6,7),(0,4,7,3),(1,2,6,5),(0,1,5,4),(3,7,6,2)]:self.face([points[i] for i in f],c)
 def prism(self,width,outline,c):
  # Profile ordered in y/z; extruded across the truck.
  for side in [-1,1]:self.face([(side*width/2,y,z) for y,z in (outline[::-1] if side>0 else outline)],c)
  for i,(y,z) in enumerate(outline):
   yy,zz=outline[(i+1)%len(outline)];self.face([(-width/2,yy,zz),(width/2,yy,zz),(width/2,y,z),(-width/2,y,z)],c)
 def cyl(self,x,y,z,r,length,c,n=16):
  rings=[[(x+s*length/2,y+r*math.cos(i*2*math.pi/n),z+r*math.sin(i*2*math.pi/n)) for i in range(n)] for s in [-1,1]]
  self.face(rings[0][::-1],c);self.face(rings[1],c)
  for i in range(n):self.face([rings[0][i],rings[1][i],rings[1][(i+1)%n],rings[0][(i+1)%n]],c)
 def outward(self,points,c,center=(0,0,0)):
  a,b,d=points[:3];u=[b[i]-a[i] for i in range(3)];v=[d[i]-a[i] for i in range(3)]
  n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
  mid=[sum(q[i] for q in points)/len(points)-center[i] for i in range(3)]
  self.face(points if sum(n[i]*mid[i] for i in range(3))>=0 else points[::-1],c)
 def bevel(self,x,y,z,sx,sy,sz,c,r=.035):
  e=[sx/2,sy/2,sz/2];r=min(r,min(e)*.8);center=(x,y,z)
  def emit(points):self.outward([tuple(center[i]+v[i] for i in range(3)) for v in points],c,center)
  for axis in range(3):
   j,k=[i for i in range(3) if i!=axis]
   for sign in [-1,1]:
    pts=[]
    for sj,sk in [(-1,-1),(-1,1),(1,1),(1,-1)]:
     v=[0,0,0];v[axis]=sign*e[axis];v[j]=sj*(e[j]-r);v[k]=sk*(e[k]-r);pts.append(v)
    emit(pts)
   for sj in [-1,1]:
    for sk in [-1,1]:
     pts=[]
     for sa,swap in [(-1,False),(1,False),(1,True),(-1,True)]:
      v=[0,0,0];v[axis]=sa*(e[axis]-r);v[j]=sj*(e[j]-(r if swap else 0));v[k]=sk*(e[k]-(0 if swap else r));pts.append(v)
     emit(pts)
  for ax in [-1,1]:
   for ay in [-1,1]:
    for az in [-1,1]:
     signs=[ax,ay,az];emit([[signs[i]*(e[i]-(0 if i==axis else r)) for i in range(3)] for axis in range(3)])
 def rounded(self,x,y,z,sx,sy,sz,c,r=.08):
  e=[sx/2,sy/2,sz/2];r=min(r,min(e)*.9);core=[q-r for q in e]
  def grid(k):return [-e[k],-e[k]+r*.5,-core[k],core[k],e[k]-r*.5,e[k]]
  def point(p):
   closest=[max(-core[k],min(core[k],p[k])) for k in range(3)]
   d=[p[k]-closest[k] for k in range(3)];length=math.sqrt(sum(v*v for v in d))
   return tuple([x,y,z][k]+closest[k]+r*d[k]/length for k in range(3))
  for axis in range(3):
   a,b=[k for k in range(3) if k!=axis];ga,gb=grid(a),grid(b)
   for side in [-1,1]:
    for i in range(len(ga)-1):
     for j in range(len(gb)-1):
      points=[]
      for aa,bb in [(ga[i],gb[j]),(ga[i+1],gb[j]),(ga[i+1],gb[j+1]),(ga[i],gb[j+1])]:
       p=[0,0,0];p[axis]=side*e[axis];p[a]=aa;p[b]=bb;points.append(point(p))
      self.outward(points,c,(x,y,z))
 def cab(self,c):
  rings=[]
  for y,w,back,front,r in [(.22,1.02,1.8,3.80,.10),(.64,1.065,1.8,4.02,.12),(1.12,1.065,1.8,3.93,.12),(2.02,.995,1.84,3.57,.11),(2.16,.94,1.91,3.39,.10)]:
   ring=[]
   for cx,cz,start in [(w-r,front-r,0),(-w+r,front-r,90),(-w+r,back+r,180),(w-r,back+r,270)]:
    for k in range(9):
     a=math.radians(start+90*k/8);ring.append((cx+r*math.cos(a),y,cz+r*math.sin(a)))
   # The four quarter arcs above must start at front/right, then front/left.
   rings.append(ring)
  for a,b in zip(rings,rings[1:]):
   for i in range(len(a)):self.outward([a[i],a[(i+1)%len(a)],b[(i+1)%len(a)],b[i]],c,(0,1.1,2.8))
  self.face(rings[-1][::-1],c);self.face(rings[0],c)
 def lathe(self,profile,c,n=48):
  rings=[[(x,r*math.cos(i*2*math.pi/n),r*math.sin(i*2*math.pi/n)) for i in range(n)] for x,r in profile]
  for a,b in zip(rings,rings[1:]):
   for i in range(n):self.outward([a[i],b[i],b[(i+1)%n],a[(i+1)%n]],c)
 def arch(self,x,y,z,r,width,c):
  for i in range(32):
   a=i*math.pi/32;b=(i+1)*math.pi/32
   for side in [-1,1]:
    self.face([(x+side*.045,y+rr*math.sin(aa),z+rr*math.cos(aa)) for rr,aa in [(r,a),(r+width,a),(r+width,b),(r,b)]],c)
   self.face([(x+xx,y+(r+width)*math.sin(aa),z+(r+width)*math.cos(aa)) for xx,aa in [(-.045,a),(.045,a),(.045,b),(-.045,b)]],c)
 def uv(self,poly,c):
  # Face-planar unwrap into material tiles, with padding against bilinear bleeding.
  a,b,d=poly[:3];u=[b[i]-a[i] for i in range(3)];v=[d[i]-a[i] for i in range(3)]
  n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
  axes=[i for i in range(3) if i!=max(range(3),key=lambda i:abs(n[i]))]
  lo=[min(p[i] for p in poly) for i in axes];hi=[max(p[i] for p in poly) for i in axes]
  return [((c%4*256+8+240*(p[axes[0]]-lo[0])/max(hi[0]-lo[0],1e-9))/1024,
           (c//4*256+8+240*(1-(p[axes[1]]-lo[1])/max(hi[1]-lo[1],1e-9)))/1024) for p in poly]
 def save(self,name):
  vertices=[];normals=[];uv=[];faces=[];face_normals=[];adj={}
  for poly,c in self.polys:
   a,b,d=poly[:3];u=[b[i]-a[i] for i in range(3)];v=[d[i]-a[i] for i in range(3)]
   n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]);ln=math.sqrt(sum(q*q for q in n));n=tuple(q/ln for q in n)
   for vertex in poly:adj.setdefault((tuple(round(t,6) for t in vertex),c),[]).append(n)
  for poly,c in self.polys:
   a,b,d=poly[:3];u=[b[i]-a[i] for i in range(3)];v=[d[i]-a[i] for i in range(3)]
   n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]);ln=math.sqrt(sum(q*q for q in n));n=tuple(q/ln for q in n)
   start=len(vertices);vertices+=poly;vn=[]
   for vertex in poly:
    choices=[m for m in adj[(tuple(round(t,6) for t in vertex),c)] if sum(n[i]*m[i] for i in range(3))>.55] if c in (0,2,7,8,9) else [n]
    nn=[sum(m[i] for m in choices) for i in range(3)];length=math.sqrt(sum(t*t for t in nn));vn.append(tuple(t/length for t in nn))
   normals+=vn;face_normals.append(vn);uv +=self.uv(poly,c)
   faces +=[(start,start+i,start+i+1) for i in range(1,len(poly)-1)]
  def arr(items):return ',\n'.join(';'.join(f'{x:.6f}' for x in row)+';' for row in items)+';\n'
  # The game loader passes MAKE_LEFT_HANDED, cancelling the .x importer's own Z flip.
  # Keep authored coordinates/winding; default Jassimp.importFile() is not equivalent.
  ft=',\n'.join('3;'+','.join(map(str,f))+';' for f in faces)+';\n'
  out=f'xof 0303txt 0032\nFrame Root {{\n Mesh {name} {{\n{len(vertices)};\n'+arr(vertices)+f'{len(faces)};\n'+ft
  out+=f'MeshNormals {{\n{len(normals)};\n'+arr(normals)+f'{len(faces)};\n'+ft+'}\n'
  out+=f'MeshTextureCoords {{\n{len(uv)};\n'+arr(uv)+'}\n}\n}\n'
  dest=MEDIA/'models_X'/f'{name}.x';dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(out)
  return {'vertices':len(vertices),'triangles':len(faces),'polys':self.polys,'face_uvs':[self.uv(p,c) for p,c in self.polys],'face_normals':face_normals}
truck=Mesh();b=truck.box
# Chassis rails and cab suspension. Bed is a separate moving asset.
for x in [-.70,.70]:b(x,.24,-.25,.18,.30,7.5,2)
for z in [-3.5,-2,-.4,1.2,2.7]:b(0,.28,z,1.60,.16,.16,10)
for z in [-2.6,2.7]:truck.cyl(0,-.25,z,.10,2.05,10)
# Cab profile: upright rear, short nose, sloping windscreen and rounded roof corners.
cabStart=len(truck.polys)
truck.cab(0)
# Keep the rounded roof only. Real apertures replace the closed shell beneath it.
truck.polys=truck.polys[:cabStart]+[(p,c) for p,c in truck.polys[cabStart:] if min(v[1] for v in p)>1.98]
b(0,.27,2.78,1.97,.10,1.93,2)
truck.bevel(0,1.17,1.84,2.01,1.77,.10,0,.035)
truck.rounded(0,.70,3.925,2.06,.85,.16,0,.07)
b(0,1.10,3.48,1.88,.18,.45,2)
for side in [-1,1]:
 b(side*.98,1.56,1.92,.10,1.05,.12,0)
 b(side*.99,.32,2.74,.13,.12,1.65,0)
 b(side*.60,.61,2.53,.60,.15,.61,7)
 truck.bevel(side*.60,1.01,2.23,.60,.76,.13,7,.04)
 truck.bevel(side*.60,1.40,2.23,.33,.25,.12,2,.035)
# Windshield pillars follow its slope, leaving a genuinely open center.
for side in [-1,1]:
 truck.box(side*.97,1.59,3.76,.09,.91,.09,0,math.radians(-22))
 truck.box(side*1.035,.72,3.77,.07,.88,.33,0)
 frame=[(side*1.07,1.17,3.65),(side*1.0,2.02,3.37),(side*1.0,2.02,3.59),(side*1.07,1.17,3.93)]
 truck.face(frame,0);truck.face(frame[::-1],0)
b(0,1.995,3.602,1.88,.065,.07,0)
b(0,1.155,3.935,1.88,.045,.055,0)
truck.rounded(0,.56,3.99,2.12,.37,.18,8,.08);truck.rounded(0,.23,4.02,2.25,.21,.20,2,.09)
# Windscreen laid along sloped front profile.
b(0,1.57,3.758,.038,.84,.025,2,math.radians(-22))
for x in [-.54,.54]:b(x,1.24,3.93,.48,.025,.025,7,math.radians(-22))
for side in [-1,1]:
 x=side*1.068
 truck.bevel(side*1.13,-.01,1.99,.26,.10,.35,3,.025);b(side*1.12,.16,2.02,.21,.10,.33,2)
 b(side*1.28,1.57,3.35,.38,.04,.04,10);b(side*1.45,1.53,3.34,.10,.39,.20,2);b(side*1.506,1.53,3.34,.015,.32,.15,9)
 truck.bevel(side*.82,.81,3.998,.40,.235,.052,2,.025);truck.bevel(side*.82,.81,4.032,.34,.175,.025,5,.02);b(side*1.03,.80,3.99,.085,.19,.05,11)
 b(side*1.00,.80,1.805,.12,.12,.04,6)
 # Underbed lockers, fuel tank and rear mudguards.
 truck.bevel(side*.99,.13,-.25,.34,.53,1.80,3,.04);truck.bevel(side*1.165,.14,-.25,.025,.40,1.55,9,.008)
 b(side*1.185,.22,-.25,.024,.07,.18,2)
 for zz in [-.87,.37]:
  b(side*1.182,.12,zz,.02,.11,.045,10)
 for yy in [.0,.27]:
  for zz in [-.96,.46]:truck.cyl(side*1.18,yy,zz,.013,.02,2,8)
 truck.arch(side*1.07,-.25,-2.60,.435,.095,10)
 truck.arch(side*1.07,-.25,2.70,.425,.075,0)
 for z in [-3.17,-2.03]:b(side*1.03,.07,z,.43,.38,.08,10)
 b(side*1.03,-.24,-3.19,.43,.48,.035,7)
 b(side*.91,.15,-3.86,.42,.22,.06,2);b(side*.92,.16,-3.901,.28,.12,.015,6)
 b(side*1.12,.40,-3.50,.07,.08,.20,11)
# Grille, badge, number plate, marker lamps and roof lightbar.
for yy in [.63,.71,.79,.87]:b(0,yy,4.014,1.16,.031,.028,2)
truck.bevel(0,.25,4.108,.48,.14,.018,2,.012);b(0,.25,4.12,.43,.102,.008,12);b(0,.90,4.00,.14,.055,.018,9)
b(0,2.20,2.70,1.40,.07,.29,2);b(0,2.30,2.70,1.42,.14,.29,1)
for x in [-.72,.72]:b(x,2.28,2.70,.07,.16,.31,11)
# Hydraulic underframe and pivot shaft.
for x in [-.52,.52]:b(x,.50,-.80,.12,.14,5.6,9)
truck.cyl(0,.50,-2.80,.10,1.78,3)
b(0,.39,-3.85,.66,.12,.35,2)
# Separate body/side-glass meshes, authored around the front door hinge.
doors={};windows={}
for tag,side in [('L',-1),('R',1)]:
 door=Mesh();glass=Mesh()
 door.bevel(0,.755,-.82,.085,.87,1.64,0,.025)
 door.box(side*.047,.80,-.82,.012,.047,1.52,8)
 door.bevel(side*.055,1.06,-1.46,.025,.05,.22,2,.012)
 outer=[(0,1.17,-1.65),(-side*.055,1.995,-1.65),(-side*.055,1.995,-.23),(0,1.17,.05)]
 inner=[(side*.007,1.23,-1.59),(-side*.05,1.93,-1.59),(-side*.05,1.93,-.27),(side*.007,1.23,-.025)]
 for j in range(4):
  points=[outer[j],outer[(j+1)%4],inner[(j+1)%4],inner[j]]
  door.face(points,2);door.face(points[::-1],2)
 glass.face(inner,4);glass.face(inner[::-1],4)
 doors[tag]=door;windows[tag]=glass
windshield=Mesh()
windshield.face([(-.93,1.20,3.923),(.93,1.20,3.923),(.93,1.964,3.617),(-.93,1.964,3.617)],4)
windshield.face([(-.93,1.964,3.617),(.93,1.964,3.617),(.93,1.20,3.923),(-.93,1.20,3.923)],4)
bed=Mesh();b=bed.box
# Origin is the front upper surface. Extends 6m rearward as one rigid plate.
bed.prism(2.45,[(0,0),(0,-6),(-.15,-5.4),(-.15,0)],3)
for x in [-1.19,1.19]:b(x,.035,-2.94,.055,.10,5.88,9)
for x in [-.83,.83]:
 b(x,.009,-3,.58,.015,5.77,10)
 for i in range(38):b(x,.022,-.22-i*.148,.53,.012,.025,3)
for z in [-.35,-1.4,-2.45,-3.5,-4.55,-5.7]:
 for x in [-1.09,1.09]:b(x,.012,z,.07,.018,.14,7)
# Tapered leading edge at ground, yellow edge strip.
b(0,.009,-5.94,2.45,.012,.10,1)
# Headboard and winch move with the deck.
for x in [-1.12,1.12]:b(x,.56,-.08,.09,1.12,.09,8)
b(0,1.10,-.08,2.30,.09,.09,8);b(0,.38,-.08,2.28,.065,.07,8)
for x in [-.8,-.4,0,.4,.8]:b(x,.75,-.08,.045,.67,.045,3)
b(0,.18,-.28,.86,.24,.40,2);bed.cyl(0,.31,-.33,.16,.62,10)
for x in [-.39,.39]:bed.cyl(x,.31,-.33,.20,.06,3)
bed.bevel(0,.16,-.59,.36,.15,.13,9,.025)
for j in range(18):bed.cyl(-.27+j*.03,.31,-.33,.163,.009,9,20)
for x in [-.18,.18]:bed.cyl(x,.16,-.68,.042,.042,2,12)
for x in [-1.13,1.13]:
 for z in [-1,-3,-5]:b(x,.015,z,.08,.022,.20,1)
wheel=Mesh()
wheel.lathe([(-.15,.265),(-.176,.29),(-.18,.325),(-.17,.365),(-.135,.392),(-.10,.40),(.10,.40),(.135,.392),(.17,.365),(.18,.325),(.176,.29),(.15,.265)],7,64)
wheel.lathe([(-.155,.265),(-.165,.25),(-.17,.225),(-.12,.205),(.12,.205),(.17,.225),(.165,.25),(.155,.265)],9,48)
wheel.cyl(0,0,0,.205,.245,10,48);wheel.cyl(0,0,0,.113,.34,9,32);wheel.cyl(0,0,0,.075,.365,2,24)
# Separated tread blocks and circumferential channels on the tire shoulders.
for j in range(48):
 a=j*2*math.pi/48
 for xx in [-.074,.074]:
  wheel.box(xx,.401*math.cos(a),.401*math.sin(a),.095,.010,.034,2,a)
for side in [-1,1]:
 for j in range(10):
  a=j*2*math.pi/10;wheel.cyl(side*.125,.164*math.cos(a),.164*math.sin(a),.024,.010,7,8)

for side in [-1,1]:
 for i in range(8):
  a=i*math.pi/4;wheel.cyl(side*.16,.18*math.cos(a),.18*math.sin(a),.027,.013,2,6)
# A telescopic hydraulic strut is transformed per end points in the runtime.
ram=Mesh();ram.box(0,0,1.65,.14,.14,3.30,10);ram.box(0,0,.05,.22,.22,.10,3)
rod=Mesh();rod.box(0,0,1.65,.075,.075,3.30,9);rod.box(0,0,.05,.18,.18,.10,3)
make_atlas(MEDIA/'textures/Vehicles/VCD_Palette.png');png(MEDIA/'textures/Vehicles/VCD_Blank.png',[(0,0,0,0)]*16)
assets={name:mesh.save(name) for name,mesh in [('VCD_Carrier',truck),('VCD_Flatbed',bed),('VCD_Wheel',wheel),('VCD_Hydraulic',ram),('VCD_HydraulicRod',rod),('VCD_DoorL',doors['L']),('VCD_DoorR',doors['R']),('VCD_WindowL',windows['L']),('VCD_WindowR',windows['R']),('VCD_Windshield',windshield)]}
(ROOT/'build').mkdir(exist_ok=True)
(ROOT/'build/mesh-preview.json').write_text(json.dumps({'palette':COLORS,'assets':assets}))
print('Generated original rollback cab/chassis, rigid flatbed, wheel and hydraulic meshes')

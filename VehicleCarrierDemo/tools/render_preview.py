"""Offline orthographic previews rendered from the exported mesh polygons."""
import json,math
import numpy as np
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
r=Path(__file__).resolve().parents[1];data=json.loads((r/'build/mesh-preview.json').read_text());assets=data['assets'];palette=data['palette'];atlas=np.array(Image.open(r/'Contents/mods/Flatbed Recovery Truck/42/media/textures/Vehicles/VCD_Palette.png').convert('RGB'))
glassAtlas=np.array(Image.open(r/'Contents/mods/Flatbed Recovery Truck/42/media/textures/Vehicles/VCD_Glass.png').convert('RGBA'))
out=r/'previews';out.mkdir(exist_ok=True)
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',24);small=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',17)
def scene(progress,doorsOpen=False):
 def smooth(t):t=max(0,min(1,t));return t*t*(3-2*t)
 height=1.50;tilt=smooth((progress-.20)/.80);pitch=math.asin((height+.85)/6)*tilt
 front=1.7-3.8*smooth(progress/.60); y=.85+.85*tilt
 polys=[]
 def add(name,fn):
  for i,(poly,col) in enumerate(assets[name]['polys']):
   base=fn(0,0,0)
   normals=[tuple(fn(*n)[k]-base[k] for k in range(3)) for n in assets[name]['face_normals'][i]]
   polys.append(([fn(*v) for v in poly],col,assets[name]['face_uvs'][i],normals))
 add('VCD_Carrier',lambda x,y,z:(x,y+.65,z))
 for tag,side in [('L',-1),('R',1)]:
  da=math.radians(-side*70 if doorsOpen else 0)
  fn=lambda x,y,z,side=side,da=da:(side*1.04+x*math.cos(da)+z*math.sin(da),y+.65,3.6-x*math.sin(da)+z*math.cos(da))
  add('VCD_Door'+tag,fn);add('VCD_Window'+tag,fn)
 add('VCD_Windshield',lambda x,y,z:(x,y+.65,z))
 for x in [-1.,1.]:
  for z in [-2.6,2.7]:add('VCD_Wheel',lambda a,b,c,x=x,z=z:(a+x,b+.40,c+z))
 add('VCD_Flatbed',lambda a,b,c:(a,.65+y+b*math.cos(pitch)+c*math.sin(pitch),front+c*math.cos(pitch)-b*math.sin(pitch)))
 endz=front+(-1.5-1.7)*math.cos(pitch);endy=y+(-1.5-1.7)*math.sin(pitch)-.42
 angle=math.atan2(-(endy-.12),endz-1.25)
 for side in [-.48,.48]:
  add('VCD_Hydraulic',lambda a,b,c,side=side:(side+a,.65+.12+b*math.cos(angle)-c*math.sin(angle),1.25+b*math.sin(angle)+c*math.cos(angle)))
  add('VCD_HydraulicRod',lambda a,b,c,side=side:(side+a,.65+endy-b*math.cos(angle)+c*math.sin(angle),endz-b*math.sin(angle)-c*math.cos(angle)))
 return polys
# Front-right view exposes the cab, wheel hubs, deck top and slide movement.
def project(x,y,z):return ((x-z)*.7071,(x+z)*.33-y*.88)
def depth(v):x,y,z=v;return (x+z)*.66+y*.45
for progress,name in [(0,'transport'),(.55,'sliding'),(1,'loading'),(0,'cabin-open')]:
 im=Image.new('RGB',(1300,900),(232,237,240));draw=ImageDraw.Draw(im)
 polys=scene(progress,name=='cabin-open');flat=[v for poly,c,uv,normals in polys for v in poly];pts=[project(*v) for v in flat]
 lo=[min(v[i] for v in pts) for i in [0,1]];hi=[max(v[i] for v in pts) for i in [0,1]]
 scale=min(1120/(hi[0]-lo[0]),650/(hi[1]-lo[1]));cx=650-(lo[0]+hi[0])*scale/2;cy=460-(lo[1]+hi[1])*scale/2
 def screen(v):a,b=project(*v);return (a*scale+cx,b*scale+cy)
 for j in range(-10,7):
  draw.line([screen((-4,0,j)),screen((4,0,j))],fill=(215,223,228),width=1)
 for j in range(-4,5):draw.line([screen((j,0,-10)),screen((j,0,6))],fill=(215,223,228),width=1)
 pixels=np.array(im);zbuffer=np.full((900,1300),-np.inf)
 for poly,c,uv,normals in sorted(polys,key=lambda p:(p[1]==4,sum(depth(v) for v in p[0])/len(p[0]) if p[1]==4 else 0)):
  a,b,d=poly[:3];u=[b[i]-a[i] for i in range(3)];v=[d[i]-a[i] for i in range(3)];n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]);ln=math.sqrt(sum(t*t for t in n)) or 1
  if c==4 and n[0]*.66+n[1]*.45+n[2]*.66<=0:continue
  shade=.66+.34*abs((n[0]*.3+n[1]*.85+n[2]*.43)/ln)
  color=tuple(int(t*shade) for t in palette[c][:3])
  for i in range(1,len(poly)-1):
   verts=[poly[0],poly[i],poly[i+1]];pts=[screen(v) for v in verts];dep=[depth(v) for v in verts]
   x0=max(0,int(min(v[0] for v in pts)));x1=min(1299,int(max(v[0] for v in pts))+1)
   y0=max(0,int(min(v[1] for v in pts)));y1=min(899,int(max(v[1] for v in pts))+1)
   ax,ay=pts[0];bx,by=pts[1];cx1,cy1=pts[2];den=(by-cy1)*(ax-cx1)+(cx1-bx)*(ay-cy1)
   if abs(den)<1e-9:continue
   xx,yy=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5)
   u=((by-cy1)*(xx-cx1)+(cx1-bx)*(yy-cy1))/den
   v=((cy1-ay)*(xx-cx1)+(ax-cx1)*(yy-cy1))/den;w=1-u-v
   zz=u*dep[0]+v*dep[1]+w*dep[2];old=zbuffer[y0:y1+1,x0:x1+1]
   mask=(u>=-1e-7)&(v>=-1e-7)&(w>=-1e-7)&(zz>old)
   if c!=4:old[mask]=zz[mask]
   tx=np.clip(((u*uv[0][0]+v*uv[i][0]+w*uv[i+1][0])*1024).astype(int),0,1023)
   ty=np.clip(((u*uv[0][1]+v*uv[i][1]+w*uv[i+1][1])*1024).astype(int),0,1023)
   nx=u*normals[0][0]+v*normals[i][0]+w*normals[i+1][0]
   ny=u*normals[0][1]+v*normals[i][1]+w*normals[i+1][1]
   nz=u*normals[0][2]+v*normals[i][2]+w*normals[i+1][2]
   ll=np.maximum(np.sqrt(nx*nx+ny*ny+nz*nz),1e-9)
   light=.66+.34*np.abs((nx*.3+ny*.85+nz*.43)/ll)
   colors=(atlas[ty,tx]*light[:,:,None]).clip(0,255).astype(np.uint8)
   if c==4:
    tex=glassAtlas[ty,tx];alpha=tex[:,:,3:4]/255
    colors=(tex[:,:,:3]*light[:,:,None]*alpha+pixels[y0:y1+1,x0:x1+1]*(1-alpha)).clip(0,255).astype(np.uint8)
   pixels[y0:y1+1,x0:x1+1][mask]=colors[mask]
 im=Image.fromarray(pixels);draw=ImageDraw.Draw(im)
 draw.text((45,28),'VCD / ROLLBACK RECOVERY TRUCK',font=font,fill=(29,49,61))
 draw.text((45,66),{'transport':'01  Transport position','sliding':'02  Hydraulic rollback / tilt','loading':'03  Full deck lowered to the road','cabin-open':'04  Independent doors / transparent glazing / real cabin'}[name],font=small,fill=(68,88,101))
 draw.text((45,850),'Original game mesh - offline preview, not an in-game screenshot',font=small,fill=(68,88,101))
 im.save(out/f'flatbed-{name}.png')
imgs=[Image.open(out/f'flatbed-{n}.png').resize((650,450)) for n in ['transport','sliding','loading']]
board=Image.new('RGB',(1950,450))
for i,im in enumerate(imgs):board.paste(im,(650*i,0))
board.save(out/'flatbed-overview.png')
print(out/'flatbed-overview.png')

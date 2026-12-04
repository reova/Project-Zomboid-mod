import math,json
from pathlib import Path
from PIL import Image

def flatbed_details(base,exports,output):
    data={k:list(v) if isinstance(v,list) else v for k,v in base.items()}
    body=json.loads((exports/'VCD_Carrier.json').read_text())
    with Image.open(exports/'VCD_BakedAlbedo.png') as atlas:
        atlas.load()
        def tone(mesh,target):
            best=(1e9,(.5,.5))
            for face in mesh['faces'][::max(1,len(mesh['faces'])//2500)]:
                uv=tuple(sum(mesh['uv'][i][k] for i in face)/3 for k in (0,1))
                rgb=atlas.getpixel((min(atlas.width-1,max(0,int(uv[0]*atlas.width))),min(atlas.height-1,max(0,int(uv[1]*atlas.height)))))[:3]
                spread=max(rgb)-min(rgb)
                score=abs(sum(rgb)/3-target)+spread*2
                if score<best[0]:best=(score,uv)
            return best[1]
        silver=tone(base,165);dark=tone(body,60)
    def polygon(points,normal,uv):
        start=len(data['vertices']);data['vertices'].extend(points)
        data['normals'].extend([normal]*len(points));data['uv'].extend([uv]*len(points))
        for i in range(1,len(points)-1):
            a,b,c=points[0],points[i],points[i+1]
            u=[b[k]-a[k] for k in range(3)];v=[c[k]-a[k] for k in range(3)]
            cross=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
            face=[start,start+i,start+i+1]
            # Keep added face winding aligned with the outward normals.
            if sum(cross[k]*normal[k] for k in range(3))<0:face[1],face[2]=face[2],face[1]
            data['faces'].append(face);data['materials'].append(-1)
    def ridge(x,z,angle):
        ca,sa=math.cos(angle),math.sin(angle)
        def ring(width,length,height):
            return [(x+ca*a-sa*b,height,z+sa*a+ca*b) for a,b in [(-width,-length),(width,-length),(width,length),(-width,length)]]
        low=ring(.010,.058,.0008);high=ring(.006,.051,.0065)
        polygon(high,[0,1,0],silver)
        for i in range(4):
            points=[low[i],low[(i+1)%4],high[(i+1)%4],high[i]]
            edge=[points[1][k]-points[0][k] for k in range(3)]
            normal=[edge[2],.007,-edge[0]];norm=math.sqrt(sum(n*n for n in normal));normal=[n/norm for n in normal]
            polygon(points,normal,silver)
    for side in (-1,1):
        for row in range(37):
            z=-.38-row*.147
            for offset in (-.105,.105):ridge(side*.57+offset,z,math.pi/4 if row%2==0 else -math.pi/4)
    def bolt(x,z):
        n=6;low=[(x+math.cos(i*math.tau/n)*.013,.001,z+math.sin(i*math.tau/n)*.013) for i in range(n)]
        high=[(a,.009,c) for a,_,c in low]
        polygon(high,[0,1,0],dark)
        for i in range(n):
            angle=(i+.5)*math.tau/n
            polygon([low[i],low[(i+1)%n],high[(i+1)%n],high[i]],[math.cos(angle),0,math.sin(angle)],silver)
    for side in (-1,1):
        for i in range(13):bolt(side*1.07,-.25-i*.45)
    added=len(data['faces'])-len(base['faces'])
    output.write_text(json.dumps({'baseTriangles':len(base['faces']),'addedTriangles':added,'treadRidges':148,'bolts':26,'highestAddedSurface':.009},indent=2))
    return data


def body_hardware(base,exports):
    data={k:list(v) if isinstance(v,list) else v for k,v in base.items()}
    with Image.open(exports/'VCD_BakedAlbedo.png') as atlas:
        atlas.load();best=(1e9,(.5,.5))
        for face in base['faces'][::30]:
            uv=tuple(sum(base['uv'][i][k] for i in face)/3 for k in (0,1))
            rgb=atlas.getpixel((min(8191,max(0,int(uv[0]*8192))),min(8191,max(0,int(uv[1]*8192)))))[:3]
            score=abs(sum(rgb)/3-148)+(max(rgb)-min(rgb))*2
            if score<best[0]:best=(score,uv)
        uv=best[1]
    def box(lo,hi):
        for axis in range(3):
            other=[k for k in range(3) if k!=axis]
            for side in (0,1):
                normal=[0,0,0];normal[axis]=1 if side else -1
                points=[]
                for a,b in [(0,0),(1,0),(1,1),(0,1)]:
                    point=[0,0,0];point[axis]=(hi if side else lo)[axis]
                    point[other[0]]=(hi if a else lo)[other[0]];point[other[1]]=(hi if b else lo)[other[1]];points.append(point)
                u=[points[1][i]-points[0][i] for i in range(3)];v=[points[2][i]-points[0][i] for i in range(3)]
                cross=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
                if sum(cross[i]*normal[i] for i in range(3))<0:points.reverse()
                start=len(data['vertices']);data['vertices'].extend(points);data['normals'].extend([normal]*4);data['uv'].extend([uv]*4)
                data['faces'].extend([[start,start+1,start+2],[start,start+2,start+3]]);data['materials'].extend([-1,-1])
    for side in (-1,1):
        x=side*1.160
        for z in (-.44,1.20):
            for y in (-.285,.035):
                lo=[min(x,x+side*.013),y-.014,z-.039];hi=[max(x,x+side*.013),y+.014,z+.039];box(lo,hi)
        # Raised pull grip with two mounts, attached to the toolbox front skin.
        for z in (.31,.40):box([min(x,x+side*.028),-.142,z-.011],[max(x,x+side*.028),-.106,z+.011])
        box([min(x+side*.023,x+side*.030),-.132,.31],[max(x+side*.023,x+side*.030),-.116,.40])
    return data

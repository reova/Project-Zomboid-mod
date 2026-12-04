"""Deterministic original 1024px UV material atlas; no borrowed textures."""
from pathlib import Path
import math,random
from PIL import Image,ImageDraw,ImageFont,ImageFilter
COLORS=[(224,227,222),(232,159,26),(32,38,42),(110,122,128),(47,72,84),(225,228,206),(162,31,25),(29,29,29),(37,74,96),(164,178,185),(60,65,67),(231,97,23),(211,212,200),(27,39,48),(68,110,128),(129,59,34)]
def make_atlas(path):
 atlas=Image.new('RGB',(1024,1024));rng=random.Random(510)
 for c,base in enumerate(COLORS):
  tile=Image.new('RGB',(256,256));pixels=[]
  for y in range(256):
   for x in range(256):
    noise=rng.gauss(0,1.3 if c==0 else 2.1)
    edge=min(x,y,255-x,255-y)
    shade=1-.065*math.exp(-edge/13)
    if c in (0,8):shade-=.04*(y/255)**5
    if c in (3,9,10):noise+=1.5*math.sin(y*2.1)
    pixels.append(tuple(max(0,min(255,int(q*shade+noise))) for q in base))
  tile.putdata(pixels);d=ImageDraw.Draw(tile)
  if c==4:
   # Subtle cold-sky reflection with a dark cabin behind it, no literal transparency.
   for y in range(256):
    t=y/255;d.line((0,y,255,y),fill=(int(64-33*t),int(88-43*t),int(98-43*t)))
   d.rounded_rectangle((31,126,83,234),radius=14,fill=(32,43,47));d.rounded_rectangle((173,124,226,234),radius=14,fill=(32,43,47))
   overlay=Image.new('RGBA',(256,256));od=ImageDraw.Draw(overlay)
   od.polygon([(0,31),(163,0),(255,0),(255,29),(0,138)],fill=(192,211,211,40))
   od.polygon([(0,145),(255,37),(255,49),(0,157)],fill=(207,226,220,18))
   tile=Image.alpha_composite(tile.convert('RGBA'),overlay).convert('RGB');d=ImageDraw.Draw(tile)
   d.rectangle((3,3,252,252),outline=(22,30,34),width=5)
  if c in (5,6,11):
   for k in range(12,256,12):
    d.line((k,5,k,250),fill=tuple(min(255,q+20) for q in base),width=2)
    d.line((5,k,250,k),fill=tuple(max(0,q-17) for q in base))
   d.rounded_rectangle((6,6,249,249),radius=18,outline=tuple(min(255,q+30) for q in base),width=4)
  if c==3:
   for y in range(3,256,5):
    for x in range(3,256,5):
     d.line((x-1,y+1,x+1,y-1),fill=(118,130,136),width=1)
  if c==7:
   for y in range(12,256,35):d.line((0,y,255,y+15),fill=(19,20,20),width=3)
  if c in (2,3,9,10):
   for _ in range(34):
    x=rng.randrange(256);y=rng.randrange(256);d.line((x,y,x+rng.randrange(2,16),y),fill=tuple(min(255,q+8) for q in base))
  atlas.paste(tile,((c%4)*256,(c//4)*256))
 path=Path(path);path.parent.mkdir(parents=True,exist_ok=True);atlas.convert('RGBA').save(path)
 glass=Image.new('RGBA',(1024,1024),(0,0,0,0));g=Image.new('RGBA',(256,256))
 gd=ImageDraw.Draw(g)
 for y in range(256):gd.line((0,y,255,y),fill=(106,154,174,int(50+22*(1-y/255))))
 gd.polygon([(0,35),(170,0),(255,0),(255,15),(0,112)],fill=(182,207,217,90))
 gd.rectangle((3,3,252,252),outline=(75,124,143,130),width=2)
 glass.paste(g,(0,256));glass.save(path.with_name('VCD_Glass.png'))
 return atlas
if __name__=='__main__':make_atlas(Path(__file__).resolve().parents[1]/'Contents/mods/Flatbed Recovery Truck/42/media/textures/Vehicles/VCD_Palette.png')

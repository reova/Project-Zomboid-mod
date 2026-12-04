from pathlib import Path
import re,json
r=Path(__file__).resolve().parents[1]
roots=[Path('E:/Steam/steamapps/common/ProjectZomboid/media/scripts'),Path('E:/Steam/steamapps/workshop/content/108600')]
lookup={}
files=[]
for root in roots:files.extend(p for p in root.rglob('*.txt') if 'scripts' in p.parts)
files.sort(key=lambda p:('42.20' in p.parts,'42.13' in p.parts,'common' in p.parts,str(p)))
for p in files:
 try:text=p.read_text(encoding='utf-8-sig')
 except (UnicodeError,OSError):continue
 for m in re.finditer(r'template\s+vehicle\s+(\w+)\s*\{',text):
  i=m.end();depth=1
  while i<len(text) and depth:
   if text[i]=='{':depth+=1
   elif text[i]=='}':depth-=1
   i+=1
  body=text[m.end():i-1];wheels={}
  for w in re.finditer(r'wheel\s+(\w+)\s*\{([^{}]*)\}',body):
   radius=re.search(r'\bradius\s*=\s*([\d.]+)',w[2])
   if radius:wheels[w[1]]=float(radius[1])
  if wheels:lookup[m[1]]=wheels
lua='-- Numeric wheel radii from installed vehicle template declarations; no vehicle spawning.\nVCDWheelTemplateRadii={\n'+',\n'.join('['+json.dumps(k)+']={'+','.join('['+json.dumps(w)+']='+str(v) for w,v in wheels.items())+'}' for k,wheels in sorted(lookup.items()))+'\n}\n'
(r/'Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/WheelRadii.lua').write_text(lua)
print('wheel template records',len(lookup))

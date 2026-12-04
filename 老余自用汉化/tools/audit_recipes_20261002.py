from pathlib import Path
import re,sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json
from scan_local_20260912 import readlang,GAME
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/review-20261002'
mods=load_json(D/'inventory.json');maps=load_json(D/'maps.json')
known=set(readlang(GAME,'EN'))|set(readlang(GAME,'CN'))|{k for m in maps.values() for lang in ('EN','CN') for k in m[lang]}
rows={}
for mod in mods:
 for layer in dict.fromkeys([mod['commonDir'],mod['versionDir']]):
  if not layer:continue
  for p in (Path(layer)/'media/scripts').rglob('*.txt'):
   text=p.read_text(encoding='utf-8-sig',errors='replace');text=re.sub(r'/\*.*?\*/','',text,flags=re.S);text=re.sub(r'//[^\n]*','',text)
   for match in re.finditer(r'\b(?:craftRecipe|recipe)\s+([^\n{]+)\s*\{',text):
    name=match.group(1).strip();slug=name.replace(' ','_')
    if {name,slug,'Recipes_'+slug,'Recipe_'+slug}&known or re.search('[\u3400-\u9fff]',name):continue
    rows.setdefault(name,{'key':name,'value':name,'category':'Recipes','modId':mod['id'],'modName':mod['name'],'file':str(p)})
dump_json(D/'implicit-source.json',list(rows.values()))
print('Implicit recipes',len(rows))
for r in list(rows.values())[:30]:print(r['modId'],r['key'])

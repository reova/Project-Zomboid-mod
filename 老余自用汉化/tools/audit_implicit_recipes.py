from pathlib import Path
import json,re
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/full-20260912'
mods=json.loads((D/'inventory.json').read_text(encoding='utf-8'));maps=json.loads((D/'maps.json').read_text(encoding='utf-8'))
known={k for m in maps.values() for lang in ('EN','CN') for k in m[lang]}
# Vanilla recipe translations also satisfy mod recipes reusing vanilla identifiers.
game=Path('E:/Steam/steamapps/common/ProjectZomboid/media/lua/shared/Translate')
for lang in ('EN','CN'):
 for p in (game/lang).glob('Recipes*'):
  text=p.read_text(encoding='utf-8-sig',errors='replace')
  known.update(re.findall(r'(Recipes_[A-Za-z0-9_]+)',text))
out={}
for m in mods:
 for layer in dict.fromkeys([m['commonDir'],m['versionDir']]):
  if not layer:continue
  for p in (Path(layer)/'media/scripts').rglob('*.txt'):
   text=p.read_text(encoding='utf-8-sig',errors='replace');text=re.sub(r'/\*.*?\*/','',text,flags=re.S);text=re.sub(r'//[^\n]*','',text)
   for match in re.finditer(r'\b(?:craftRecipe|recipe)\s+([^\n{]+)\s*\{',text):
    name=match.group(1).strip();key='Recipes_'+name.replace(' ','_')
    if key in known or name in known or name.replace(' ','_') in known or re.search('[\u3400-\u9fff]',name):continue
    out.setdefault(key,{'key':key,'value':name,'modId':m['id'],'file':str(p),'category':'Recipes'})
(D/'implicit-recipes.json').write_text(json.dumps(list(out.values()),ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('Implicit recipe candidates',len(out))
for r in list(out.values())[:65]:print(r['modId'],r['key'])

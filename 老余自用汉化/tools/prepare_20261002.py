from pathlib import Path
import re,sys,collections
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json
from scan_local_20260912 import readlang,GAME
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/review-20261002'
mods={r['id']:r for r in load_json(D/'inventory.json')};maps=load_json(D/'maps.json')
cn=set(k for lang in maps.values() for k,r in lang['CN'].items() if re.search('[\u3400-\u9fff]',r['value']))
cn.update(k for k,v in readlang(GAME,'CN').items() if re.search('[\u3400-\u9fff]',v['value']))
excludedBefore={}
for folder in ('full-20260912','new-20260921'):
 for p in (ROOT/'reports'/folder).glob('*-result.json'):
  src=p.with_name(p.name.replace('-result','-source'))
  if not src.exists():continue
  rows=load_json(src);result=load_json(p)
  if not isinstance(rows,list):continue
  for row in rows:
   if row['key'] in result.get('excluded',{}):excludedBefore[(row['key'],row['value'])]=result['excluded'][row['key']]
recipes={};items={}
for mid,mod in mods.items():
 for layer in dict.fromkeys([mod['commonDir'],mod['versionDir']]):
  if not layer:continue
  for p in (Path(layer)/'media/scripts').rglob('*.txt'):
   text=p.read_text(encoding='utf-8-sig',errors='replace');text=re.sub(r'/\*.*?\*/','',text,flags=re.S);text=re.sub(r'//[^\n]*','',text)
   for match in re.finditer(r'\b(?:craftRecipe|recipe)\s+([^\n{]+)\s*\{',text):
    name=match.group(1).strip();recipes[(mid,name.replace(' ','_'))]=name
   module='Base'
   for match in re.finditer(r'\b(module|item)\s+([\w.]+)\s*\{',text):
    if match.group(1)=='module':module=match.group(2)
    else:
     name=match.group(2);items[(mid,module+'_'+name)]=module+'.'+name;items[(mid,name)]=module+'.'+name
unique={};excluded=[]
for r in load_json(D/'missing.json'):
 mid=r['modId'];old=r['key'];key=old;cat=r['category'];value=r['value'];reason=None
 if cat=='Recipes':
  short=re.sub('^Recipes?_','',key);key=recipes.get((mid,short),short.replace('_',' ') if old.startswith(('Recipe_','Recipes_')) else old)
 if cat.lower() in ('items','itemname'):
  cat='ItemName';short=re.sub('^(ItemName_|DisplayName_?)','',key);key=items.get((mid,short),short if '.' in short else key)
 if key in cn:reason='当前有效中文已覆盖（含键规范化）'
 elif cat.lower() in ('mod','language'):reason='元数据'
 elif re.search(r'(^_|comment)',key,re.I):reason='内部注释'
 elif re.search(r'New.?Music|^NM_|^NEWMUSIC|Music|Album|Mixtape',mid+' '+r.get('modName',''),re.I) or cat=='Recorded_Media':reason='音乐/专名类另行保留'
 elif value.startswith('zDoNotPickMe'):reason='隐藏内部值'
 elif (old,value) in excludedBefore:reason='历史审阅原文未变化：'+excludedBefore[(old,value)]
 if reason:excluded.append({**r,'canonicalKey':key,'reason':reason});continue
 unique.setdefault(key,{**r,'key':key,'originalKey':old,'category':cat})
groups={'settings':[],'items':[],'interface':[]}
for r in unique.values():
 g='settings' if r['category'] in ('Sandbox','Tooltip','Moodles') else 'items' if r['category'] in ('ItemName','Recipes','Moveables','Entity','Farming') else 'interface'
 groups[g].append(r)
for group,rows in groups.items():dump_json(D/(group+'-source.json'),rows)
dump_json(D/'excluded.json',excluded)
print({g:{'keys':len(rows),'words':sum(len(r['value'].split()) for r in rows)} for g,rows in groups.items()})
print(collections.Counter(r['modId'] for r in unique.values()))

from pathlib import Path
import json,re,sys,collections
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/new-20260921'
mods={r['id']:r for r in load_json(D/'new-mods.json')};maps=load_json(D/'maps.json');missing=load_json(D/'missing.json')
allcn={k for lang in maps.values() for k,r in lang['CN'].items() if re.search('[\u3400-\u9fff]',r['value'])}
enkeys=set(k for lang in maps.values() for k in lang['EN'])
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
for row in missing:
 mid=row['modId']
 if mid not in mods:continue
 old=row['key'];key=old;cat=row['category'];value=row['value'];why=None
 if cat=='Recipes':
  short=re.sub('^Recipes?_','',old);key=recipes.get((mid,short),short.replace('_',' ') if old.startswith(('Recipe_','Recipes_')) else old)
 elif cat.lower() in ('itemname','items'):
  cat='ItemName';short=re.sub('^(ItemName_|DisplayName_)','',old);key=items.get((mid,short),old)
 if key in allcn:why='已有有效中文（含旧式键规范化后的匹配）'
 elif row['category'].lower() in ('language','mod'):why='模组/语言元数据'
 elif re.search(r'(^_|comment)',key,re.I):why='内部注释标记'
 elif row['category']=='Recorded_Media' or re.search(r'New.?Music|^NM_|Music|Album',mid,re.I):why='音乐专辑/曲名等专名，不自动改写'
 elif value.startswith('zDoNotPickMe'):why='内部隐藏标记'
 if why:excluded.append({**row,'reason':why});continue
 unique.setdefault(key,{**row,'key':key,'originalKey':old,'category':cat})
groups={'snake':[],'vehicles':[],'other':[]}
for row in unique.values():
 mid=row['modId'];group='snake' if mid.startswith('SMP_') else 'vehicles' if re.match(r'^\d{2}',mid) else 'other'
 groups[group].append(row)
for group,rows in groups.items():dump_json(D/(group+'-source.json'),rows)
dump_json(D/'excluded.json',excluded)
print('NEW_MODS',len(mods),'SNAKE',sum(x.startswith('SMP_') for x in mods))
print({g:{'keys':len(rs),'words':sum(len(r['value'].split()) for r in rs)} for g,rs in groups.items()})

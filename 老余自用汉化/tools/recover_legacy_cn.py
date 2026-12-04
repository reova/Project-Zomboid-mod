"""Recover valid legacy Chinese text into current JSON keys, with script-backed aliases."""
from pathlib import Path
import json,re,sys,hashlib,collections
sys.dont_write_bytecode=True
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/full-20260912'
sys.path.insert(0,str(ROOT.parent/'reports'));import mapmodmanager_audit as parser
from translation_common import load_json,dump_json
def main():
 mods=load_json(D/'inventory.json');maps=load_json(D/'maps.json');m=load_json(ROOT/'mod_manifest.json')
 cn={k for mid,langs in maps.items() if mid!='老余自用汉化' for k,v in langs['CN'].items() if re.search('[\u3400-\u9fff]',v['value'])}
 owned={k for name,t in m['targets'].items() if name!='FullLocalLegacy' for p in (ROOT/t['sourceDir']).glob('*.json') for k in load_json(p)}
 recipes={};items={}
 for mod in mods:
  for layer in dict.fromkeys([mod['commonDir'],mod['versionDir']]):
   if not layer:continue
   for p in (Path(layer)/'media/scripts').rglob('*.txt'):
    txt=p.read_text(encoding='utf-8-sig',errors='replace');txt=re.sub(r'/\*.*?\*/','',txt,flags=re.S);txt=re.sub(r'//[^\n]*','',txt)
    for match in re.finditer(r'\b(?:craftRecipe|recipe)\s+([^\n{]+)\s*\{',txt):
     name=match.group(1).strip();recipes[(mod['id'],name.replace(' ','_'))]=name
    module='Base'
    for match in re.finditer(r'\b(module|item)\s+([\w.]+)\s*\{',txt):
     if match.group(1)=='module':module=match.group(2)
     else:
      name=match.group(2);items[(mod['id'],module+'_'+name)]=module+'.'+name;items[(mod['id'],name)]=module+'.'+name
 def canonical(mid,cat,key):
  if cat=='Recipes':
   short=re.sub(r'^Recipes?_','',key)
   return recipes.get((mid,short),short.replace('_',' ') if key.startswith(('Recipe_','Recipes_')) else key)
  if cat in ('Items','ItemName'):
   short=re.sub(r'^(ItemName_|DisplayName_)','',key)
   return items.get((mid,short),key)
  return key
 recovered={};provenance=[];normalization=[]
 # Normalize old Recipe_/ItemName_/DisplayName_ keys before considering coverage.
 # Current JSON lookup is by recipe identifier / full item type.
 origin=load_json(D/'integrated-origin.json')
 for name,t in m['targets'].items():
  if not name.startswith('FullLocal_'):continue
  counts={};allkeys=[]
  for p in (ROOT/t['sourceDir']).glob('*.json'):
   data=load_json(p);newdata={}
   for old,val in data.items():
    r=origin.get(old);key=canonical(r['modId'],p.stem,old) if r else old
    if key!=old:
     normalization.append({'old':old,'key':key,'covered':key in cn,'modId':r['modId']})
     if key in cn:continue
    newdata[key]=val
   dump_json(p,newdata);counts[p.stem]=len(newdata);allkeys+=list(newdata)
  t['expectedTotal']=sum(counts.values());t['expectedCategoryCounts']=counts;t['enKeys']=sorted(allkeys)
  snap=load_json(ROOT/t['enSnapshot']);snap['keys']=t['enKeys'];snap['count']=len(allkeys);dump_json(ROOT/t['enSnapshot'],snap)
 owned={k for name,t in m['targets'].items() if name!='FullLocalLegacy' for p in (ROOT/t['sourceDir']).glob('*.json') for k in load_json(p)}
 for mod in mods:
  for layer in dict.fromkeys([mod['commonDir'],mod['versionDir']]):
   if not layer:continue
   for p in (Path(layer)/'media/lua/shared/Translate/CN').glob('*.txt'):
    cat=re.sub('_CN$','',p.stem,flags=re.I)
    if cat.lower()=='items':cat='Items'
    for old,(val,line) in parser.parse_translate(str(p)).items():
     if not re.search('[\u3400-\u9fff]',val):continue
     key=canonical(mod['id'],cat,old);category='ItemName' if cat=='Items' else cat
     if key in cn or key in owned:continue
     # Old unmapped item/recipe aliases cannot be claimed as functional keys.
     if category in ('ItemName','Recipes') and key==old and key.startswith(('ItemName_','DisplayName_','Recipe_','Recipes_')):continue
     recovered.setdefault(category,{})[key]=val;provenance.append({'key':key,'legacyKey':old,'modId':mod['id'],'file':str(p),'line':line,'mode':'existing Chinese migration'})
 # Some currently reviewed source text also uses deprecated TXT key prefixes.
 origin=load_json(D/'integrated-origin.json')
 for old,r in origin.items():
  cat=r['category'];key=canonical(r['modId'],cat,old)
  if key==old or key in cn or key in owned:continue
  value=next((load_json(p)[old] for t in m['targets'].values() for p in (ROOT/t['sourceDir']).glob('*.json') if old in load_json(p)),None)
  if value:recovered.setdefault(cat,{})[key]=value;provenance.append({'key':key,'legacyKey':old,'modId':r['modId'],'file':r['file'],'mode':'reviewed translation alias'})
 name='FullLocalLegacy';keys=sorted(k for data in recovered.values() for k in data)
 t={'workshopId':'local','localSource':str(D),'modId':'老余自用汉化','displayName':'旧式中文与配方键迁移','sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':keys,'expectedTotal':len(keys),'expectedCategoryCounts':{c:len(d) for c,d in recovered.items()}}
 m['targets'][name]=t;dump_json(ROOT/'mod_manifest.json',m)
 for cat,data in recovered.items():dump_json(ROOT/t['sourceDir']/(cat+'.json'),data)
 dump_json(ROOT/t['enSnapshot'],{'keys':keys,'count':len(keys),'generated_from':'installed scripts and legacy CN references'})
 dump_json(D/'legacy-recovery.json',provenance)
 dump_json(D/'legacy-key-normalization.json',normalization)
 print('Recovered',len(keys),{c:len(d) for c,d in recovered.items()})
if __name__=='__main__':main()

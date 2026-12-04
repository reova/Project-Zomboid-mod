from pathlib import Path
import json,re,hashlib,sys,collections
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/full-20260912'
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import load_json,hash_files
m=load_json(ROOT/'mod_manifest.json');maps=load_json(D/'maps.json')
prod={};counts={}
cnpath=ROOT/'Contents/mods/老余自用汉化/common/media/lua/shared/Translate/CN'
for p in cnpath.glob('*.json'):
 vals=load_json(p);counts[p.stem]=len(vals)
 assert not set(prod)&set(vals),p
 assert all(isinstance(v,str) and '\ufffd' not in v for v in vals.values()),p
 prod.update(vals)
external={}
for owner in ('B42ModTrans_CN','GardeniaTranslate_CN'):external.update(maps[owner]['CN'])
assert not set(prod)&set(external)
chunks={}
for group in ('settings','items','interface','implicit-recipes','extra-ui'):
 source=load_json(D/(group+'-source.json')) if group!='implicit-recipes' else load_json(D/'implicit-recipes.json')
 result=load_json(D/(group+'-result.json'));expected={r['key'] for r in source}
 assert expected==set(result['translations'])|set(result['excluded'])
 assert not set(result['translations'])&set(result['excluded'])
 chunks[group]={'translated':len(result['translations']),'excluded':len(result['excluded'])}
 for r in source:
  if r['key'] not in result['translations']:continue
  value=result['translations'][r['key']]
  tokens=lambda x:collections.Counter(re.findall(r'%(?:\d+\$)?[-+0 #]*(?:\d+)?(?:\.\d+)?[sdf]|%[1-9]\d*',x))
  assert tokens(r['value'])==tokens(value),(group,r['key'],'placeholder')
  assert collections.Counter(re.findall(r'<[^>]+>',r['value']))==collections.Counter(re.findall(r'<[^>]+>',value)),(r['key'],'tags')
runtime=load_json(D/'runtime-mapping.json')
for text,row in runtime.items():
 assert row['key'] in prod or row['key'] in external or any(row['key'] in lang['CN'] for lang in maps.values())
 assert row['mods']
for p in (ROOT/'Contents/mods/老余自用汉化/common/media/lua/client').glob('*.lua'):p.read_bytes().decode('ascii')
report={'version':m['mod']['modversion'],'inventory_mods':len(load_json(D/'inventory.json')),'production_total':len(prod),'categories':counts,'reviewed_chunks':chunks,'runtime_mappings':len(runtime),'runtime_private_keys':sum(k.startswith('UI_LaoYu_Literal_') for k in prod),'external_key_overlap':0,'legacy_recovered':len({r['key'] for r in load_json(D/'legacy-recovery.json')}),'source_files':{}}
for r in load_json(D/'integrated-origin.json').values():
 p=Path(r['file'])
 assert p.is_file(),p
 report['source_files'][str(p)]=hashlib.sha256(p.read_bytes()).hexdigest()
stage=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余自用汉化')
if '--stage' in sys.argv:
 assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
 a=(ROOT/'workshop.txt').read_text(encoding='utf-8-sig');b=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
 assert a==re.sub(r'^id=.*\n','',b,flags=re.M)
 assert len(re.findall(r'^id=3782030282$',b,re.M))==1
 desc='\n'.join(l[12:] for l in b.splitlines() if l.startswith('description='))
 assert len(desc.encode())<7500
 report['stage']={'files':len(hash_files(stage/'Contents')),'description_bytes':len(desc.encode()),'id':'3782030282','identical':True}
(D/'verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps({k:v for k,v in report.items() if k!='source_files'},ensure_ascii=False,indent=2))

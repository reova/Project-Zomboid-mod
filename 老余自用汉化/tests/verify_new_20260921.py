from pathlib import Path
import re,sys,collections,hashlib,json
sys.dont_write_bytecode=True
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/new-20260921'
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import load_json,hash_files
fix=load_json(D/'source-corrections.json');keyfix=load_json(D/'key-corrections.json');origins=load_json(D/'integrated-origins.json');skipped=load_json(D/'integration-skipped.json')
prod={};counts={}
for p in (ROOT/'Contents/mods/老余自用汉化/common/media/lua/shared/Translate/CN').glob('*.json'):
 d=load_json(p);assert not set(prod)&set(d),p;prod.update(d);counts[p.stem]=len(d)
report={}
for group in ('snake','vehicles','other','implicit'):
 rows=load_json(D/(group+'-source.json'));result=load_json(D/(group+'-result.json'))
 assert {r['key'] for r in rows}==set(result['translations'])|set(result['excluded'])
 assert not set(result['translations'])&set(result['excluded'])
 for r in rows:
  k=r['key']
  if k not in result['translations']:continue
  en=fix.get(k,r['value']);zh=result['translations'][k]
  fmt=lambda s:collections.Counter(re.findall(r'(?<!%)%(?!%)[-+ #0]*\d*(?:\.\d+)?[sdfiugxX]|%[1-9]\d*',s))
  assert fmt(en)==fmt(zh),(k,'format')
  assert collections.Counter(re.findall('<[^>]+>',en))==collections.Counter(re.findall('<[^>]+>',zh)),(k,'tags')
  key=keyfix.get(k,k)
  assert key in skipped or prod.get(key)==zh,(key,'production')
 report[group]={'translated':len(result['translations']),'excluded':len(result['excluded'])}
maps=load_json(D/'maps.json');unified=maps['B42ModTrans_CN']['CN'];gardenia=maps['GardeniaTranslate_CN']['CN']
assert not set(prod)&set(unified)
assert set(prod)&set(gardenia)=={'Base.Chipote','LGUBeer.BeerDispenserBottle'}
assert all(not re.search('[\u3400-\u9fff]',gardenia[k]['value']) for k in set(prod)&set(gardenia))
client=ROOT/'Contents/mods/老余自用汉化/common/media/lua/client'
for p in client.glob('*.lua'):p.read_bytes().decode('ascii')
for text,row in load_json(D/'runtime-mapping.json').items():assert row['key'] in prod
report.update(version='1.6.0',inventory_mods=len(load_json(D/'inventory.json')),new_mods=len(load_json(D/'new-mods.json')),snake_components=21,new_standard_keys=len(origins),new_runtime_keys=len(load_json(D/'runtime-mapping.json')),production_total=len(prod),categories=counts,source_hashes={str(Path(r['file'])):hashlib.sha256(Path(r['file']).read_bytes()).hexdigest() for r in origins.values()})
assert load_json(ROOT/'mod_manifest.json')['mod']['modversion']=='1.6.0'
if '--stage' in sys.argv:
 stage=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余自用汉化')
 assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
 a=(ROOT/'workshop.txt').read_text(encoding='utf-8-sig');b=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
 assert a==re.sub(r'^id=.*\n','',b,flags=re.M)
 assert len(re.findall(r'^id=3782030282$',b,re.M))==1
 desc='\n'.join(l[12:] for l in b.splitlines() if l.startswith('description='))
 assert len(desc.encode())<7500
 report['stage']={'identical':True,'files':len(hash_files(stage/'Contents')),'description_bytes':len(desc.encode())}
(D/'verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps({k:v for k,v in report.items() if k!='source_hashes'},ensure_ascii=False))

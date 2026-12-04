from pathlib import Path
import re,sys,hashlib,collections,json
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/review-20261002'
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import load_json,hash_files
prod={};counts={}
for p in (ROOT/'Contents/mods/老余自用汉化/common/media/lua/shared/Translate/CN').glob('*.json'):
 v=load_json(p);assert not set(prod)&set(v);prod.update(v);counts[p.stem]=len(v)
report={};skipped=load_json(D/'integration-skipped.json')
tokens=lambda s:collections.Counter(re.findall(r'%[1-9]\d*(?!\$)|(?<!%)%(?!%)[-+ #0]*\d*(?:\.\d+)?[sdfiugxX]',s))
for group in ('settings','items','interface'):
 rows=load_json(D/(group+'-source.json'));result=load_json(D/(group+'-result.json'))
 assert {r['key'] for r in rows}==set(result['translations'])|set(result['excluded'])
 assert not set(result['translations'])&set(result['excluded'])
 for r in rows:
  k=r['key']
  if k not in result['translations']:continue
  value=result['translations'][k]
  assert tokens(r['value'])==tokens(value),(k,'format')
  assert collections.Counter(re.findall('<[^>]+>',r['value']))==collections.Counter(re.findall('<[^>]+>',value)),(k,'tags')
  assert k in skipped or prod.get(k)==value,(k,'production')
 report[group]={'translated':len(result['translations']),'excluded':len(result['excluded'])}
maps=load_json(D/'maps.json');uni=maps['B42ModTrans_CN']['CN'];gar=maps['GardeniaTranslate_CN']['CN']
assert not set(prod)&set(uni)
assert set(prod)&set(gar)=={'Base.Chipote','LGUBeer.BeerDispenserBottle'}
assert all(not re.search('[\u3400-\u9fff]',gar[k]['value']) for k in set(prod)&set(gar))
for p in (ROOT/'Contents/mods/老余自用汉化/common/media/lua/client').glob('*.lua'):p.read_bytes().decode('ascii')
origins=load_json(D/'integrated-origins.json');runtime=load_json(D/'runtime-mapping.json')
assert all(r['key'] in prod for r in runtime.values())
version=load_json(ROOT/'mod_manifest.json')['mod']['modversion']
report.update(version=version,mods=len(load_json(D/'inventory.json')),new_standard=len(origins),new_runtime=len(runtime),retired=len(load_json(D/'retired.json')),total=len(prod),categories=counts,source_hashes={r['file']:hashlib.sha256(Path(r['file']).read_bytes()).hexdigest() for r in origins.values()})
assert version in ('1.7.0','1.7.1')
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

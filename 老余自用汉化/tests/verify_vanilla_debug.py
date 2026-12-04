from pathlib import Path
import json,re,hashlib,collections,sys
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/debug-20260916'
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import load_json,hash_files
summary=load_json(D/'summary.json');raw={r['key']:r for r in load_json(D/'raw.json')}
for i in (1,2,3):
 source=load_json(D/f'chunk-{i}-source.json');result=load_json(D/f'chunk-{i}-result.json')
 assert {r['key'] for r in source}==set(result['translations'])|set(result['excluded'])
 assert not set(result['translations'])&set(result['excluded'])
 for key,zh in result['translations'].items():
  en=raw[key]['value']
  fmt=lambda x:collections.Counter(re.findall(r'(?<!%)%(?!%)[-+ #0]*\d*(?:\.\d+)?[sdfiugxX]|%[1-9]\d*',x))
  assert fmt(en)==fmt(zh),(key,'format',en,zh)
  assert '\ufffd' not in zh
  assert re.search('[\u3400-\u9fff]',zh),key
for path,sha in load_json(D/'fingerprints.json').items():assert hashlib.sha256(Path(path).read_bytes()).hexdigest()==sha,path
base=ROOT/'Contents/mods/老余自用汉化/common/media/lua'
for name in ('LaoYu_VanillaDebugData.lua','LaoYu_VanillaDebugRuntime.lua'):(base/'client'/name).read_bytes().decode('ascii')
assert (base/'client/LaoYu_VanillaDebugRuntime.lua').read_bytes()==(ROOT/'tools/vanilla_debug_runtime.lua').read_bytes()
assert load_json(ROOT/'mod_manifest.json')['mod']['modversion'] in ('1.5.0','1.5.1','1.5.2')
stage=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余自用汉化')
if '--stage' in sys.argv:
 assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
 a=(ROOT/'workshop.txt').read_text(encoding='utf-8-sig');b=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
 assert a==re.sub(r'^id=.*\n','',b,flags=re.M)
 assert len(re.findall(r'^id=3782030282$',b,re.M))==1
 desc='\n'.join(l[12:] for l in b.splitlines() if l.startswith('description='))
 assert len(desc.encode())<7500
 summary.update(stage_identical=True,stage_files=len(hash_files(stage/'Contents')),description_bytes=len(desc.encode()))
summary.update(version=load_json(ROOT/'mod_manifest.json')['mod']['modversion'],source_files_unchanged=len(load_json(D/'fingerprints.json')))
(D/'verification.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(summary,ensure_ascii=False))

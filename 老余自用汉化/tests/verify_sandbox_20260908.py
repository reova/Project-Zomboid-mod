"""Verify actual six-page effective CN coverage and external exclusions."""
import sys,re,json
from pathlib import Path
sys.dont_write_bytecode=True
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import load_json,find_cn_dirs,scan_cn_json_values,hash_files
from audit_sandbox_20260908 import TARGETS,WS
m=load_json(ROOT/'mod_manifest.json'); ext={}
for label in ('unified','gardenia'):
 meta=m[label];vals={}
 for d in find_cn_dirs(WS/meta['workshopId']/meta['modDir']):vals.update(scan_cn_json_values(d))
 ext[label]=vals
prod={}
for p in (ROOT/'Contents/mods/老余自用汉化/common/media/lua/shared/Translate/CN').glob('*.json'):prod.update(load_json(p))
assert not set(prod)&set(ext['unified'])
assert not set(prod)&set(ext['gardenia'])
report={}
for name,(wid,mod,layer) in TARGETS.items():
 t=m['targets'][name];base=WS/wid/mod/layer
 cn=scan_cn_json_values(base/'media/lua/shared/Translate/CN')
 effective=dict(cn);effective.update(prod);effective.update(ext['gardenia']);effective.update(ext['unified'])
 keys=load_json(ROOT/t['enSnapshot'])['keys']
 missing=[k for k in keys if not re.search('[\u3400-\u9fff]',effective.get(k,''))]
 assert not missing,(name,missing)
 added=load_json(ROOT/t['sourceDir']/'Sandbox.json')
 assert all('%' not in v and '\ufffd' not in v for v in added.values())
 if name=='ExpandedMoodles':
  for k in t['coveredByTargetCn']:assert effective[k]==cn[k]
 if name=='GunsOfMarz':
  for k in t['coveredByUnified']:assert effective[k]==ext['unified'][k]
 section=load_json(ROOT/'tests/test_data/workshop_files.sha256.json')['workshops'][wid]
 assert hash_files(WS/wid)==section['files'],name
 report[name]={'effective_keys':len(keys),'missing_cn':0,'owned_keys':len(added),'workshop_unchanged':True}
stage=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余自用汉化')
assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
a=(ROOT/'workshop.txt').read_text(encoding='utf-8-sig')
b=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
assert len(re.findall(r'^id=3782030282$',b,re.M))==1
assert a==re.sub(r'^id=.*\n','',b,flags=re.M)
desc='\n'.join(x[len('description='):] for x in b.splitlines() if x.startswith('description='))
assert len(desc.encode('utf-8'))<7500
report['summary']={'version':'1.3.5','new_keys':25,'production_keys':len(prod),'external_overlap':0,'workshop_description_bytes':len(desc.encode('utf-8')),'stage_matches':True}
out=ROOT/'reports/sandbox-20260908-verification.json'
out.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(report,ensure_ascii=False,indent=2))

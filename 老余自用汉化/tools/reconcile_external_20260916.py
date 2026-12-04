"""Retire newly covered external CN keys from the previous release."""
from pathlib import Path
import re,sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json,find_cn_dirs,scan_cn_json_values,DEFAULT_WORKSHOP_ROOT
from update_snapshots import gen_translation_snapshot
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/debug-20260916'
def main():
 m=load_json(ROOT/'mod_manifest.json');ext={};archive=load_json(D/'retired-external.json') if (D/'retired-external.json').exists() else {}
 for label,field in (('unified','coveredByUnified'),('gardenia','coveredByGardenia')):
  meta=m[label];root=DEFAULT_WORKSHOP_ROOT/meta['workshopId']/meta['modDir'];vals={}
  for d in find_cn_dirs(root):vals.update(scan_cn_json_values(d))
  dump_json(ROOT/'tests/test_data'/f'{label}_keys.json',gen_translation_snapshot(root,label))
  for k,v in vals.items():
   if re.search('[\u3400-\u9fff]',v) or k=='UI_NEQ_options_title':ext.setdefault(k,(field,v))
 for name,t in m['targets'].items():
  counts={}
  for p in (ROOT/t['sourceDir']).glob('*.json'):
   data=load_json(p)
   for k in list(data):
    if k not in ext:continue
    field,value=ext[k];archive[k]={'previous':data.pop(k),'external':value,'source':str(p.relative_to(ROOT))}
    t[field]=sorted(set(t.get(field,[]))|{k})
   counts[p.stem]=len(data);dump_json(p,data)
  t['expectedTotal']=sum(counts.values());t['expectedCategoryCounts']=counts
 dump_json(ROOT/'mod_manifest.json',m)
 if archive:dump_json(D/'retired-external.json',archive)
 print('Retired newly covered keys:',len(archive))
if __name__=='__main__':main()

"""Mechanically retire source keys now translated by external CN packs; archive all removed values."""
from pathlib import Path
import re, sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json,find_cn_dirs,scan_cn_json_values
ROOT=Path(__file__).resolve().parents[1]
WS=Path('E:/steam/steamapps/workshop/content/108600')
def main():
 m=load_json(ROOT/'mod_manifest.json'); ext={}
 for label in ('unified','gardenia'):
  meta=m[label]; vals={}
  for d in find_cn_dirs(WS/meta['workshopId']/meta['modDir']):vals.update(scan_cn_json_values(d))
  ext[label]=vals
 changes={}; edits=[]
 for name,t in m['targets'].items():
  retired={}; counts={}
  for p in sorted((ROOT/t['sourceDir']).glob('*.json')):
   data=load_json(p); keep={}
   for k,v in data.items():
    owner=next((label for label in ('unified','gardenia') if re.search('[\u3400-\u9fff]',ext[label].get(k,''))),None)
    if owner:
     retired[k]={'translation':v,'owner':owner,'externalValue':ext[owner][k]}
     field='coveredByUnified' if owner=='unified' else 'coveredByGardenia'
     t[field]=sorted(set(t.get(field,[]))|{k})
     t['overridesGardeniaEnglishResidual']=[x for x in t.get('overridesGardeniaEnglishResidual',[]) if x!=k]
    else:keep[k]=v
   counts[p.stem]=len(keep)
   if data!=keep:edits.append((p,keep))
  if retired:changes[name]=retired;t['expectedTotal']=sum(counts.values());t['expectedCategoryCounts']=counts
 archive=ROOT/'reports/retired-external-cn-20260908.json'
 if archive.exists():raise SystemExit('Archive exists; refuse to overwrite')
 dump_json(archive,changes)
 for p,data in edits:dump_json(p,data)
 dump_json(ROOT/'mod_manifest.json',m)
 print('Retired external duplicates: '+str(sum(map(len,changes.values()))))
 for n,rows in changes.items():print(n,len(rows))
if __name__=='__main__':main()

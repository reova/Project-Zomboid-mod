"""Integrate reviewed translation chunks, retaining a complete source backup."""
from pathlib import Path
import json,re,sys,shutil,hashlib,collections
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json,mod_options_generated_translations,load_mod_options_titles,load_mod_options_combo_values,load_mod_options_option_texts,load_mod_options_row_texts
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/full-20260912'
def main():
 backup=ROOT/'backups/source-before-1.4.0-20260912'
 if not backup.exists():
  backup.mkdir(parents=True)
  for name in ('mod_manifest.json','mod_options_titles.json','translation_sources','tests/test_data','Contents','README.md','workshop.txt'):
   p=ROOT/name;q=backup/name;q.parent.mkdir(parents=True,exist_ok=True)
   if p.is_dir():shutil.copytree(p,q)
   else:shutil.copy2(p,q)
 m=load_json(ROOT/'mod_manifest.json');maps=load_json(D/'maps.json');mods={x['id']:x for x in load_json(D/'inventory.json')}
 ext={}
 for owner in ('B42ModTrans_CN','GardeniaTranslate_CN'):ext.update({k:(v['value'],owner) for k,v in maps[owner]['CN'].items()})
 new={};origin={};excluded={}
 for group in ('settings','interface','items','implicit-recipes'):
  rows=load_json(D/(group+'-source.json')) if group!='implicit-recipes' else load_json(D/'implicit-recipes.json')
  result=load_json(D/(group+'-result.json'));rs={r['key']:r for r in rows}
  assert set(rs)==set(result['translations'])|set(result['excluded']),group
  assert not set(result['translations'])&set(result['excluded']),group
  for k,v in result['translations'].items():
   r=rs[k];actual=r['value'] if group=='implicit-recipes' else k
   # Modern Recipes.json is keyed by actual recipe name, not the old TXT prefix.
   new[actual]=v;origin[actual]={**r,'key':actual,'implicit':group=='implicit-recipes'}
  excluded.update(result['excluded'])
 # Retire old source keys now covered by either current external pack.
 retired={}
 for name,t in list(m['targets'].items()):
  if name.startswith('FullLocal_'):continue
  count={}
  for p in (ROOT/t['sourceDir']).glob('*.json'):
   data=load_json(p);removed={k:v for k,v in data.items() if k in ext and re.search('[\u3400-\u9fff]',ext[k][0])}
   if removed:
    retired[str(p.relative_to(ROOT))]=removed
    for k in removed:
     field='coveredByUnified' if ext[k][1]=='B42ModTrans_CN' else 'coveredByGardenia'
     t[field]=sorted(set(t.get(field,[]))|{k});data.pop(k)
    dump_json(p,data)
   count[p.stem]=len(data)
  t['expectedTotal']=sum(count.values());t['expectedCategoryCounts']=count
 # Scope aliases and identical recipe names are coalesced once.
 groups=collections.defaultdict(lambda:collections.defaultdict(dict));permod=collections.defaultdict(list)
 runtime_extra={}
 existing={k for t in m['targets'].values() if not t.get('fullLocalScan') for p in (ROOT/t['sourceDir']).glob('*.json') for k in load_json(p)}
 for k,v in new.items():
  r=origin[k]
  if k in existing:continue
  if k in ext:
   if re.search('[\u3400-\u9fff]',ext[k][0]):raise AssertionError(('external CN',k))
   runtime_extra[r['value']]={'value':v,'mods':[r['modId']]};continue
  mid=r['modId'];token=hashlib.sha256(mid.encode()).hexdigest()[:10];name='FullLocal_'+token
  groups[name][r['category']][k]=v;permod[name].append(r)
 for name,cats in groups.items():
  rs=permod[name];mid=rs[0]['modId'];mdata=mods[mid]
  match=re.search(r'[/\\]108600[/\\](\d+)',rs[0]['file']);wid=match.group(1) if match else 'local'
  t={'workshopId':wid,'modId':mid,'displayName':mdata['name'],'sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':sorted(k for d in cats.values() for k in d),'expectedTotal':sum(map(len,cats.values())),'expectedCategoryCounts':{c:len(d) for c,d in cats.items()},'fullLocalScan':'20260912'}
  if wid=='local':t['localSource']=mdata['dir']
  if any(r.get('ownCN') for r in rs):t['loadModAfterTarget']=True
  m['targets'][name]=t
  for cat,data in cats.items():dump_json(ROOT/t['sourceDir']/(cat+'.json'),data)
  dump_json(ROOT/t['enSnapshot'],{'generated_from':'reviewed-current-installed-source','keys':t['enKeys'],'count':len(t['enKeys']),'sourceFiles':sorted({r['file'] for r in rs})})
 m['mod']['modversion']='1.4.0'
 m['mod']['loadModBefore']=sorted({t['modId'] for t in m['targets'].values() if t.get('loadModBeforeTarget')}|{'B42ModTrans_CN','GardeniaTranslate_CN'})
 m['mod']['loadModAfter']=sorted({t['modId'] for t in m['targets'].values() if t.get('overrideTargetCn') or t.get('loadModAfterTarget')})
 assert not set(m['mod']['loadModBefore'])&set(m['mod']['loadModAfter'])
 dump_json(ROOT/'mod_manifest.json',m)
 # The upstream push-doors page now has proper translation keys; retire its obsolete literal hook.
 options=load_json(ROOT/'mod_options_titles.json')
 options['optionTexts']=[x for x in options.get('optionTexts',[]) if x.get('modOptionsId')!='CyesPushDoors']
 dump_json(ROOT/'mod_options_titles.json',options)
 dump_json(D/'runtime-extra.json',runtime_extra);dump_json(D/'integrated-origin.json',origin);dump_json(D/'integration-retired.json',retired)
 dump_json(D/'integration-summary.json',{'reviewed_translations':len(new),'new_standard_keys':sum(sum(map(len,c.values())) for c in groups.values()),'new_groups':len(groups),'excluded':excluded,'runtime_external_english':runtime_extra})
 print('Integrated',len(new),'reviewed keys into',len(groups),'groups')
if __name__=='__main__':main()

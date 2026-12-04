"""Integrate reviewed additions without rewriting upstream mods."""
from pathlib import Path
import collections,hashlib,re,shutil,sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json
from build_full_menu_runtime import luaquote
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/new-20260921'
def main():
 backup=ROOT/'backups/source-before-1.6.0-20260921'
 if not backup.exists():
  backup.mkdir(parents=True)
  for name in ('Contents','translation_sources','mod_manifest.json','README.md','workshop.txt','tests/test_data'):
   p=ROOT/name;q=backup/name;q.parent.mkdir(parents=True,exist_ok=True)
   if p.is_dir():shutil.copytree(p,q)
   else:shutil.copy2(p,q)
 m=load_json(ROOT/'mod_manifest.json');maps=load_json(D/'maps.json');mods={r['id']:r for r in load_json(D/'inventory.json')}
 cn={k for mid,lang in maps.items() if mid!='老余自用汉化' for k,v in lang['CN'].items() if re.search('[\u3400-\u9fff]',v['value'])}
 external={k for mid in ('B42ModTrans_CN','GardeniaTranslate_CN') for k in maps[mid]['CN']}
 corrections=load_json(D/'key-corrections.json');sourceFix=load_json(D/'source-corrections.json')
 owned={k for name,t in m['targets'].items() if not name.startswith('New20260921_') for p in (ROOT/t['sourceDir']).glob('*.json') for k in load_json(p)}
 groups=collections.defaultdict(lambda:collections.defaultdict(dict));owners={};origins={};skipped={};residual={}
 for group in ('snake','vehicles','other','implicit'):
  source=load_json(D/(group+'-source.json'));result=load_json(D/(group+'-result.json'))
  assert {r['key'] for r in source}==set(result['translations'])|set(result['excluded'])
  for r in source:
   k=r['key']
   if k not in result['translations']:continue
   key=corrections.get(k,k);mid=r['modId'];zh=result['translations'][k]
   if key in cn or key in owned:skipped[key]='现有有效中文或当前生产已承担';continue
   if key=='Sandbox_RadArchery':skipped[key]='保留外部品牌标题；通过显示映射补充中文';continue
   if key in external:
    assert key in ('LGUBeer.BeerDispenserBottle','Base.Chipote'),key
    residual[key]=mid
   token=hashlib.sha256(mid.encode()).hexdigest()[:12];name='New20260921_'+token;owners[name]=mid
   cat='ItemName' if k in corrections else r['category']
   groups[name][cat][key]=zh;origins[key]={**r,'key':key,'value':sourceFix.get(k,r['value'])}
 for name,cats in groups.items():
  mid=owners[name];mod=mods[mid];match=re.search(r'[/\\]108600[/\\](\d+)',mod['dir']);wid=match.group(1) if match else 'local'
  keys=sorted(k for data in cats.values() for k in data)
  t={'workshopId':wid,'modId':mid,'displayName':mod['name'],'sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':keys,'expectedTotal':len(keys),'expectedCategoryCounts':{c:len(d) for c,d in cats.items()}}
  if wid=='local':t['localSource']=mod['dir']
  if any(origins[k].get('ownCN') for k in keys):t['loadModAfterTarget']=True
  overrides=[k for k in keys if k in residual]
  if overrides:t['overridesGardeniaEnglishResidual']=overrides
  m['targets'][name]=t
  for cat,data in cats.items():dump_json(ROOT/t['sourceDir']/(cat+'.json'),data)
  dump_json(ROOT/t['enSnapshot'],{'keys':keys,'count':len(keys),'generated_from':'reviewed-current-source','files':sorted({origins[k]['file'] for k in keys})})
 runtime=load_json(D/'runtime-translations.json');runtime['RadArchery']={'RadArchery':'RadArchery 弓箭'}
 data={};private={}
 for mid,values in runtime.items():
  for source,zh in values.items():
   key='UI_LaoYu_New20260921_'+hashlib.sha256(source.encode()).hexdigest()[:12]
   private[key]=zh;entry=data.setdefault(source,{'key':key,'mods':[]});entry['mods'].append(mid)
 name='New20260921_Runtime';keys=sorted(private)
 t={'workshopId':'local','localSource':str(D),'modId':'老余自用汉化','displayName':'新增模组设置显示','sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':keys,'expectedTotal':len(keys),'expectedCategoryCounts':{'UI':len(keys)}}
 m['targets'][name]=t;dump_json(ROOT/t['sourceDir']/'UI.json',private);dump_json(ROOT/t['enSnapshot'],{'keys':keys,'count':len(keys)})
 m['mod']['modversion']='1.6.0'
 m['mod']['loadModBefore']=sorted({t['modId'] for t in m['targets'].values() if t.get('loadModBeforeTarget')}|{'B42ModTrans_CN'})
 m['mod']['loadModAfter']=sorted({t['modId'] for t in m['targets'].values() if t.get('loadModAfterTarget') or t.get('overrideTargetCn')}|{'GardeniaTranslate_CN'})
 assert not set(m['mod']['loadModBefore'])&set(m['mod']['loadModAfter'])
 dump_json(ROOT/'mod_manifest.json',m)
 client=ROOT/'Contents/mods/老余自用汉化/common/media/lua/client'
 lines=['LaoYuNewModsData = {']+[f'[{luaquote(s)}]={{key={luaquote(row["key"])},mods={{'+','.join(luaquote(mid) for mid in row['mods'])+'}},' for s,row in sorted(data.items())]+['}']
 (client/'LaoYu_NewModsData.lua').write_text('\n'.join(lines)+'\n',encoding='ascii')
 (client/'LaoYu_NewModsRuntime.lua').write_text('require "LaoYu_FullMenuRuntime"\nrequire "LaoYu_NewModsData"\nLaoYuFullMenuRuntime.register(LaoYuNewModsData)\n',encoding='ascii')
 (client/'LaoYu_FullMenuRuntime.lua').write_bytes((ROOT/'tools/full_menu_runtime.lua').read_bytes())
 dump_json(D/'integrated-origins.json',origins);dump_json(D/'runtime-mapping.json',data);dump_json(D/'integration-skipped.json',skipped)
 print('Added standard',len(origins),'runtime',len(private),'groups',len(groups),'Gardenia residuals',sorted(residual))
if __name__=='__main__':main()

"""Integrate reviewed current-mod translations and audited display templates."""
from pathlib import Path
import re,sys,hashlib,collections,shutil
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json,find_cn_dirs,scan_cn_json_values,DEFAULT_WORKSHOP_ROOT
from update_snapshots import gen_translation_snapshot
from build_full_menu_runtime import luaquote
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/review-20261002'
def escape(s):return ''.join('%'+c if c in '^$()%.[]*+-?' else c for c in s)
def main():
 backup=ROOT/'backups/source-before-1.7.0-20261002'
 if not backup.exists():
  backup.mkdir(parents=True)
  for name in ('Contents','translation_sources','mod_manifest.json','README.md','workshop.txt','tests/test_data'):
   p=ROOT/name;q=backup/name;q.parent.mkdir(parents=True,exist_ok=True)
   if p.is_dir():shutil.copytree(p,q)
   else:shutil.copy2(p,q)
 m=load_json(ROOT/'mod_manifest.json');maps=load_json(D/'maps.json');mods={r['id']:r for r in load_json(D/'inventory.json')}
 ext={}
 for owner in ('unified','gardenia'):
  meta=m[owner];root=DEFAULT_WORKSHOP_ROOT/meta['workshopId']/meta['modDir'];values={}
  for path in find_cn_dirs(root):values.update(scan_cn_json_values(path))
  ext[owner]=values;dump_json(ROOT/'tests/test_data'/f'{owner}_keys.json',gen_translation_snapshot(root,owner))
 retired={}
 for name,t in m['targets'].items():
  if name.startswith('Review20261002_'):continue
  counts={};snap=load_json(ROOT/t['enSnapshot'])
  for p in (ROOT/t['sourceDir']).glob('*.json'):
   data=load_json(p)
   for k in list(data):
    owner=next((o for o in ('unified','gardenia') if re.search('[\u3400-\u9fff]',ext[o].get(k,''))),None)
    if not owner:continue
    retired[k]={'value':data.pop(k),'source':str(p.relative_to(ROOT)),'external':ext[owner][k]}
    field='coveredByUnified' if owner=='unified' else 'coveredByGardenia'
    t[field]=sorted(set(t.get(field,[]))|{k})
    t['overridesGardeniaEnglishResidual']=[x for x in t.get('overridesGardeniaEnglishResidual',[]) if x!=k]
    if k not in snap['keys']:snap['keys'].append(k)
    if t.get('enKeys') is not None and k not in t['enKeys']:t['enKeys'].append(k)
   counts[p.stem]=len(data);dump_json(p,data)
  t['expectedTotal']=sum(counts.values());t['expectedCategoryCounts']=counts
  snap['keys']=sorted(snap['keys']);snap['count']=len(snap['keys']);dump_json(ROOT/t['enSnapshot'],snap)
 own={k for name,t in m['targets'].items() if not name.startswith('Review20261002_') for p in (ROOT/t['sourceDir']).glob('*.json') for k in load_json(p)}
 cn={k for langs in maps.values() for k,v in langs['CN'].items() if re.search('[\u3400-\u9fff]',v['value'])}
 groups=collections.defaultdict(lambda:collections.defaultdict(dict));owners={};origins={};skipped={}
 runtime=load_json(D/'runtime-lg.json')
 for group in ('settings','items','interface'):
  rows=load_json(D/(group+'-source.json'));result=load_json(D/(group+'-result.json'))
  assert {r['key'] for r in rows}==set(result['translations'])|set(result['excluded'])
  for r in rows:
   k=r['key'];mid=r['modId']
   if k not in result['translations']:continue
   zh=result['translations'][k]
   if k in own or k in cn:skipped[k]='已有有效中文';continue
   if k in ext['unified'] or k in ext['gardenia']:
    skipped[k]='外部品牌/前缀保持标准键；需要时仅补显示'
    if k in ('UI_XP_NB_modPrefix','UI_XP_NC_modPrefix'):
     value=ext['unified'].get(k,ext['gardenia'].get(k,''));runtime.setdefault(mid,{})[value+'%s']=zh+'%s'
    continue
   name='Review20261002_'+hashlib.sha256(mid.encode()).hexdigest()[:12];owners[name]=mid
   cat='IG_UI' if r['category']=='IGUI' else r['category']
   groups[name][cat][k]=zh;origins[k]={**r,'category':cat}
 for name,cats in groups.items():
  mid=owners[name];mod=mods[mid];match=re.search(r'[/\\]108600[/\\](\d+)',mod['dir']);wid=match.group(1) if match else 'local'
  keys=sorted(k for data in cats.values() for k in data)
  t={'workshopId':wid,'modId':mid,'displayName':mod['name'],'sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':keys,'expectedTotal':len(keys),'expectedCategoryCounts':{c:len(v) for c,v in cats.items()}}
  if wid=='local':t['localSource']=mod['dir']
  if any(origins[k].get('ownCN') for k in keys):t['loadModAfterTarget']=True
  m['targets'][name]=t
  for cat,data in cats.items():dump_json(ROOT/t['sourceDir']/(cat+'.json'),data)
  dump_json(ROOT/t['enSnapshot'],{'keys':keys,'count':len(keys),'files':sorted({origins[k]['file'] for k in keys})})
 data={};private={};token=re.compile(r'(?<!%)%(?!%)[-+ #0]*(?:\d+)?(?:\.\d+)?[sdfiugxX]')
 for mid,values in runtime.items():
  for source,zh in values.items():
   key='UI_LaoYu_Review20261002_'+hashlib.sha256(source.encode()).hexdigest()[:12]
   assert key not in private or private[key]==zh
   private[key]=zh;entry=data.setdefault(source,{'key':key,'mods':[]});entry['mods'].append(mid)
   matches=list(token.finditer(source))
   if matches:
    parts=[];pos=0
    for match in matches:
     parts.append(escape(source[pos:match.start()].replace('%%','%')));parts.append('(.-)' if match.group()[-1]=='s' else '([%d.,+%-]+)');pos=match.end()
    parts.append(escape(source[pos:].replace('%%','%')))
    entry.update(pattern='^'+''.join(parts)+'$',head=source[:matches[0].start()][:16],count=len(matches))
 name='Review20261002_Runtime';keys=sorted(private)
 t={'workshopId':'local','localSource':str(D),'modId':'老余自用汉化','displayName':'现有模组动态提示补充','sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':keys,'expectedTotal':len(keys),'expectedCategoryCounts':{'UI':len(keys)}}
 m['targets'][name]=t;dump_json(ROOT/t['sourceDir']/'UI.json',private);dump_json(ROOT/t['enSnapshot'],{'keys':keys,'count':len(keys)})
 m['mod']['modversion']='1.7.0'
 after=set(m['mod']['loadModAfter'])
 after.update(m['targets'][name]['modId'] for name in groups if m['targets'][name].get('loadModAfterTarget'))
 m['mod']['loadModAfter']=sorted(after) if m['mod'].get('enforceLoadOrder',True) else []
 dump_json(ROOT/'mod_manifest.json',m)
 client=ROOT/'Contents/mods/老余自用汉化/common/media/lua/client'
 lines=['LaoYuReviewData = {']
 for source,row in sorted(data.items()):
  fields='key='+luaquote(row['key'])+',mods={'+','.join(luaquote(mid) for mid in row['mods'])+'}'
  if 'pattern' in row:fields+=',pattern='+luaquote(row['pattern'])+',head='+luaquote(row['head'])+',count='+str(row['count'])
  lines.append('['+luaquote(source)+']={'+fields+'},')
 lines.append('}')
 (client/'LaoYu_ReviewData.lua').write_text('\n'.join(lines)+'\n',encoding='ascii')
 (client/'LaoYu_ReviewRuntime.lua').write_text('require "LaoYu_FullMenuRuntime"\nrequire "LaoYu_ReviewData"\nLaoYuFullMenuRuntime.register(LaoYuReviewData)\n',encoding='ascii')
 (client/'LaoYu_FullMenuRuntime.lua').write_bytes((ROOT/'tools/full_menu_runtime.lua').read_bytes())
 dump_json(D/'retired.json',retired);dump_json(D/'integrated-origins.json',origins);dump_json(D/'runtime-mapping.json',data);dump_json(D/'integration-skipped.json',skipped)
 print('standard',len(origins),'runtime',len(private),'retired',len(retired),'groups',len(groups))
if __name__=='__main__':main()

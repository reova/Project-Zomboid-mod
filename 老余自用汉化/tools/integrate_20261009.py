"""Integrate only this review; preserve prior payloads and disabled ordering."""
from pathlib import Path
import collections, hashlib, re, shutil, sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json,DEFAULT_WORKSHOP_ROOT,find_cn_dirs,scan_cn_json_values
from update_snapshots import gen_translation_snapshot
from build_full_menu_runtime import luaquote
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/upstream-20261009'

def escape(s):return ''.join('%'+c if c in '^$()%.[]*+-?' else c for c in s)

def main():
    backup=ROOT/'backups/before-upstream-1.7.2-20261009'
    if not backup.exists():
        backup.mkdir(parents=True)
        for name in ('Contents','translation_sources','mod_manifest.json','README.md','workshop.txt','tests/test_data'):
            src=ROOT/name;dst=backup/name;dst.parent.mkdir(parents=True,exist_ok=True)
            if src.is_dir():shutil.copytree(src,dst)
            else:shutil.copy2(src,dst)
    manifest=load_json(ROOT/'mod_manifest.json')
    assert manifest['mod']['modversion']=='1.7.1','one-time integration; do not repeat'
    assert not manifest['mod']['enforceLoadOrder']
    maps=load_json(D/'maps.json');mods={r['id']:r for r in load_json(D/'inventory.json')}
    ext={}
    for owner in ('unified','gardenia'):
        meta=manifest[owner];root=DEFAULT_WORKSHOP_ROOT/meta['workshopId']/meta['modDir']
        ext[owner]={}
        for path in find_cn_dirs(root):ext[owner].update(scan_cn_json_values(path))
        dump_json(ROOT/'tests/test_data'/f'{owner}_keys.json',gen_translation_snapshot(root,owner))
    retired={}
    for name,t in manifest['targets'].items():
        snapshot=load_json(ROOT/t['enSnapshot']);counts={}
        for p in (ROOT/t['sourceDir']).glob('*.json'):
            values=load_json(p)
            for key in list(values):
                owner=next((o for o in ext if re.search('[\u3400-\u9fff]',ext[o].get(key,''))),None)
                if owner is None:continue
                retired[key]={'translation':values.pop(key),'owner':owner,'replacement':ext[owner][key]}
                field='coveredByUnified' if owner=='unified' else 'coveredByGardenia'
                t[field]=sorted(set(t.get(field,[]))|{key})
                t['overridesGardeniaEnglishResidual']=[k for k in t.get('overridesGardeniaEnglishResidual',[]) if k!=key]
                if key not in snapshot['keys']:snapshot['keys'].append(key)
                if t.get('enKeys') is not None and key not in t['enKeys']:t['enKeys'].append(key)
            counts[p.stem]=len(values);dump_json(p,values)
        t['expectedCategoryCounts']=counts;t['expectedTotal']=sum(counts.values())
        snapshot['keys']=sorted(snapshot['keys']);snapshot['count']=len(snapshot['keys']);dump_json(ROOT/t['enSnapshot'],snapshot)
    own={k for t in manifest['targets'].values() for p in (ROOT/t['sourceDir']).glob('*.json') for k in load_json(p)}
    groups=collections.defaultdict(lambda:collections.defaultdict(dict));origins={};skipped={}
    runtime=load_json(D/'runtime-reviewed.json')
    # Reuse existing private display keys when the literal was previously reviewed.
    existing={}
    for folder in ('full-20260912','review-20261002'):
        p=ROOT/'reports'/folder/'runtime-mapping.json'
        if p.exists():existing.update(load_json(p))
    for group in ('settings','items','interface'):
        result=load_json(D/(group+'-result.json'))
        for r in load_json(D/(group+'-source.json')):
            mid,key=r['modId'],r['key']
            if key not in result['translations']:continue
            zh=result['translations'][key]
            if key in own:skipped[key]='已有普通包译文';continue
            if key in ext['unified'] or key in ext['gardenia']:
                skipped[key]='保留外部标准键，只补显示'
                if key in ('UI_XP_NB_modPrefix','UI_XP_NC_modPrefix'):
                    for source in {r['value'],ext['unified'].get(key,''),ext['gardenia'].get(key,'')} - {''}:
                        runtime.setdefault(mid,{})[source+'%s']=zh+'%s'
                else:runtime.setdefault(mid,{})[r['value']]=zh
                continue
            groups[mid][r['category']][key]=zh;origins[key]=r;own.add(key)
    def add_target(name,mid,cats,local=None):
        keys=sorted(k for values in cats.values() for k in values)
        mod=mods.get(mid);match=re.search(r'[/\\]108600[/\\](\d+)',mod['dir']) if mod else None
        wid=match.group(1) if match else 'local'
        target={'workshopId':wid,'modId':mid,'displayName':mod['name'] if mod else '本轮上游硬编码显示文本',
            'sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json',
            'enKeys':keys,'expectedTotal':len(keys),'expectedCategoryCounts':{c:len(v) for c,v in cats.items()}}
        if wid=='local':target['localSource']=str(local or D)
        manifest['targets'][name]=target
        for cat,values in cats.items():dump_json(ROOT/target['sourceDir']/(cat+'.json'),values)
        dump_json(ROOT/target['enSnapshot'],{'keys':keys,'count':len(keys),'files':sorted({origins[k]['file'] for k in keys if k in origins})})
    for mid,cats in groups.items():add_target('Upstream20261009_'+hashlib.sha256(mid.encode()).hexdigest()[:12],mid,cats)
    mapping={};private={};token=re.compile(r'(?<!%)%(?!%)[-+ #0]*\d*(?:\.\d+)?[sdfiugxX]')
    for mid,values in runtime.items():
        for source,zh in values.items():
            key=existing[source]['key'] if source in existing else 'UI_LaoYu_Upstream20261009_'+hashlib.sha256(source.encode()).hexdigest()[:12]
            if source not in existing:private[key]=zh
            row=mapping.setdefault(source,{'key':key,'mods':[]});row['mods'].append(mid)
            matches=list(token.finditer(source))
            if matches:
                parts=[];pos=0
                for match in matches:
                    parts.extend([escape(source[pos:match.start()].replace('%%','%')),'(.-)' if match.group()[-1]=='s' else '([%d.,+%-]+)']);pos=match.end()
                parts.append(escape(source[pos:].replace('%%','%')))
                row.update(pattern='^'+''.join(parts)+'$',head=source[:matches[0].start()][:16],count=len(matches))
    add_target('Upstream20261009_Runtime','老余自用汉化',{'UI':private},D)
    client=ROOT/'Contents/mods/老余自用汉化/common/media/lua/client'
    lines=['LaoYuUpstreamData = {']
    for source,row in sorted(mapping.items()):
        fields='key='+luaquote(row['key'])+',mods={'+','.join(luaquote(mid) for mid in sorted(set(row['mods'])))+'}'
        if 'pattern' in row:fields+=',pattern='+luaquote(row['pattern'])+',head='+luaquote(row['head'])+',count='+str(row['count'])
        lines.append('['+luaquote(source)+']={'+fields+'},')
    lines.append('}')
    (client/'LaoYu_UpstreamData.lua').write_text('\n'.join(lines)+'\n',encoding='ascii')
    (client/'LaoYu_UpstreamRuntime.lua').write_text('require "LaoYu_FullMenuRuntime"\nrequire "LaoYu_UpstreamData"\nLaoYuFullMenuRuntime.register(LaoYuUpstreamData)\n',encoding='ascii')
    manifest['mod']['modversion']='1.7.2'
    manifest['mod']['description']='面向《僵尸毁灭工程》42.20及以上版本的补充汉化，覆盖模组菜单、制作配方、沙盒与模组选项。不重复覆盖统一模组汉化和栀子汉化的有效中文，不声明强制加载顺序，仅提供文本汉化。'
    dump_json(ROOT/'mod_manifest.json',manifest)
    dump_json(D/'retired.json',retired);dump_json(D/'integrated-origins.json',origins);dump_json(D/'integration-skipped.json',skipped);dump_json(D/'runtime-mapping.json',mapping)
    print('standard',len(origins),'runtime_keys',len(private),'runtime_mappings',len(mapping),'retired',len(retired))

if __name__=='__main__':main()

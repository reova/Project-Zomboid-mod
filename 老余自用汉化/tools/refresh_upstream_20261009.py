"""Refresh current language paths and verify shared-source coverage explicitly."""
from pathlib import Path
import re,sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json,DEFAULT_WORKSHOP_ROOT
from update_snapshots import gen_en_snapshot
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/upstream-20261009'

def main():
    manifest=load_json(ROOT/'mod_manifest.json');maps=load_json(D/'maps.json');mods={r['id']:r for r in load_json(D/'inventory.json')}
    own={k for t in manifest['targets'].values() for p in (ROOT/t['sourceDir']).glob('*.json') for k in load_json(p)}
    report={};unresolved=[];pending={}
    for name,t in manifest['targets'].items():
        if not t.get('enSources'):continue
        mod=mods.get(t['modId'])
        if not mod and t['expectedTotal']==0:
            t['historicalEnSources']=t.pop('enSources')
            t['enKeys']=load_json(ROOT/t['enSnapshot'])['keys']
            if t.get('sandboxOptions'):t['historicalSandboxOptions']=t.pop('sandboxOptions')
            report[name]={'status':'inactive-empty-target-preserved'}
            continue
        if not mod:unresolved.append((name,'target not installed'));continue
        current_id=re.search(r'[/\\]108600[/\\](\d+)',mod['dir'])
        if current_id:t['workshopId']=current_id.group(1)
        before=load_json(ROOT/t['enSnapshot']);wanted={re.sub('_(EN|CN)$','',Path(f).stem) for g in t['enSources'] for f in g['files']}
        files={}
        for layer in dict.fromkeys([mod['commonDir'],mod['versionDir']]):
            if not layer:continue
            candidates=sorted((Path(layer)/'media/lua/shared/Translate/EN').glob('*'),key=lambda p:p.suffix=='.json')
            for p in candidates:
                stem=re.sub('_(EN|CN)$','',p.stem,flags=re.I)
                match=next((w for w in wanted if w.lower()==stem.lower()),None)
                if match and p.suffix in ('.json','.txt'):files[match]=p
        if name=='SimpleBeltFlashlightPlus' and not files:
            t['historicalEnSources']=t.pop('enSources')
            t['enKeys']=before['keys']
            t['historicalSandboxOptions']=t.pop('sandboxOptions')
            t['upstreamStatus']='当前选中的同ID手电模组没有此沙盒功能，保留旧版译文'
            report[name]={'status':'same-id-fork-without-sandbox-preserved'}
            continue
        if not wanted <= files.keys():unresolved.append((name,'missing current EN',sorted(wanted-files.keys())));continue
        ws=DEFAULT_WORKSHOP_ROOT/t['workshopId'];old_sources=t['enSources']
        formats={p.suffix for p in files.values()}
        if len(formats)!=1:unresolved.append((name,'mixed EN formats'));continue
        fmt='json' if '.json' in formats else 'txt'
        t['enSources']=[{'label':'current-effective-version','root':'','files':[p.relative_to(ws).as_posix() for p in files.values()],'format':fmt}]
        snapshot=gen_en_snapshot(DEFAULT_WORKSHOP_ROOT,name,t);keys=set(snapshot['keys'])
        values={k:r['value'] for k,r in maps[t['modId']]['EN'].items()}
        tkeys={k for p in (ROOT/t['sourceDir']).glob('*.json') for k in load_json(p)}
        covered={field:set() for field in ('coveredByUnified','coveredByGardenia','coveredByTargetCn')}
        supplement=set();excluded={}
        for key in keys-tkeys:
            if key in own:supplement.add(key);continue
            owner=next((mid for mid in ('B42ModTrans_CN','GardeniaTranslate_CN',t['modId']) if key in maps.get(mid,{}).get('CN',{})),None)
            if owner:
                field='coveredByUnified' if owner=='B42ModTrans_CN' else 'coveredByGardenia' if owner=='GardeniaTranslate_CN' else 'coveredByTargetCn'
                covered[field].add(key);continue
            other=next((mid for mid,langs in maps.items() if mid not in ('老余自用汉化','LaoYuTranslationJava') and re.search('[\u3400-\u9fff]',langs['CN'].get(key,{}).get('value',''))),None)
            if other:
                excluded[key]='本地其它有效中文已覆盖：'+other
                continue
            value=values.get(key,'')
            if re.search(r'(^_|comment)',key,re.I):excluded[key]='上游内部注释键，不是显示文本'
            elif re.search('[\u3400-\u9fff]',value):excluded[key]='上游EN表已提供中文，保留语言回退'
            elif not re.search('[A-Za-z]{3}',value):excluded[key]='数值、符号或单位，不需另译'
            else:unresolved.append((name,key,value))
        for field,k in covered.items():t[field]=sorted(k)
        t['coveredBySupplement']=sorted(supplement);t['excludedEnKeys']=excluded
        t['allowedExtraKeys']=sorted(set(t.get('allowedExtraKeys',[])) | (tkeys-keys))
        t['overridesGardeniaEnglishResidual']=[k for k in t.get('overridesGardeniaEnglishResidual',[]) if k in keys]
        if t.get('sandboxOptions'):
            sandbox=next((Path(layer)/'media/sandbox-options.txt' for layer in (mod['versionDir'],mod['commonDir']) if layer and (Path(layer)/'media/sandbox-options.txt').exists()),None)
            if sandbox:t['sandboxOptions']=sandbox.relative_to(ws).as_posix()
        pending[t['enSnapshot']]=snapshot
        report[name]={'oldSources':old_sources,'newSources':t['enSources'],'added':sorted(keys-set(before['keys'])),'removed':sorted(set(before['keys'])-keys),
                      'supplement':sorted(supplement),'excluded':excluded}
    dump_json(D/'source-refresh.json',report);dump_json(D/'source-unresolved.json',unresolved)
    if unresolved:
        print('unresolved',unresolved);raise SystemExit(1)
    for path,snapshot in pending.items():dump_json(ROOT/path,snapshot)
    dump_json(ROOT/'mod_manifest.json',manifest)
    print('refreshed',len(report),'supplement-covered',sum(len(r.get('supplement',[])) for r in report.values()))

if __name__=='__main__':main()

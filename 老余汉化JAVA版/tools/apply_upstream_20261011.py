"""Connect reviewed 0.1.6 display text and refreshed add-on inventories."""
import hashlib,json,re,shutil,sys,zipfile
from pathlib import Path
from viewpoint_classfile import references
from prepare_pzopt import TOKEN,decode
from build_pzopt import prepare

ROOT=Path(__file__).resolve().parents[1]
SNAP=ROOT/'build/workshop-snapshot-1.11.0'
VP=ROOT/'translation_reviews/viewpoint-0.1.6-20261011'
MISC=ROOT/'translation_reviews/upstream-20261011'

def read(path):return json.loads(path.read_text(encoding='utf-8-sig'))
def dump(path,value):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def files(root):return [{'file':str(f),'sha256':hashlib.sha256(f.read_bytes()).hexdigest()} for f in sorted(root.rglob('*')) if f.is_file()]
def update_keys(target,catalogs):
    target.update(categories=list(catalogs),expectedCategoryCounts={k:len(v) for k,v in catalogs.items()},
                  expectedTotal=sum(map(len,catalogs.values())),enKeys=sorted(k for v in catalogs.values() for k in v))

def main():
    manifest=read(ROOT/'mod_manifest.json')
    assert manifest['mod']['modversion']=='1.10.0'
    misc=read(MISC/'records-reviewed.json')
    assert len(misc)==70 and all(r['status']=='reviewed' for r in misc)
    translated={(r['target'],r['source']):r['translation'] for r in misc}
    target=manifest['targets']['PZ_Optimization'];old=read(ROOT/target['reviewFile'])
    folder=ROOT/'translation_reviews/pzopt-20261011-zh-CN';known={r['source']:r for r in old['records']}
    rows=[]
    for r in read(folder/'source.json'):
        prev=known.get(r['source']) or next(x for x in misc if x['target']=='PZ_Optimization' and x['id']==r['id'])
        row={k:v for k,v in dict(r,translation=prev['translation'],reason=prev['reason'],status='reviewed').items() if k not in ('known','previous_translation')}
        if r['source']=='world':
            row.update(translation='世界空间排序（world）',reason='新版涟漪绘制方式的可见档位，原参数值保持。')
        rows.append(row)
    dump(folder/'records-reviewed.json',rows)
    for name in ['overlay-reviewed.json','dynamic-reviewed.json']:shutil.copyfile(ROOT/target['reviewDirectory']/name,folder/name)
    dump(folder/'cleanup.json',{'removed_records':read(folder/'removed-source.json'),'retired_records':[],
                              'removed_overlay':[],'retired_overlay':[]})
    target.update(upstreamVersion=read(folder/'inventory.json')['version'],reviewDirectory=str(folder.relative_to(ROOT)).replace('\\','/'),
                  reviewFile='translation_reviews/pzopt-20261011.json')
    target['sourceStatistics']=dict(luaLiterals=len(rows),luaDisplay=sum(r['translation'] is not None for r in rows),
        luaTechnical=sum(r['translation'] is None for r in rows),overlayMappings=len(old['overlay']),dynamicTemplates=len(old['dynamic']))
    dump(ROOT/'mod_manifest.json',manifest)
    ui,_=prepare();update_keys(target,{'UI':ui});dump(ROOT/'tests/test_data/pzopt_en_keys.json',sorted(ui))

    # Retain old text only while present in the current Java/resources/Lua snapshot.
    old_vp=read(ROOT/manifest['targets']['Viewpoint']['reviewFile']);current=set(read(VP/'all-source.json'))
    jar=SNAP/'3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'
    with zipfile.ZipFile(jar) as archive:
        for name in archive.namelist():
            if name.startswith('viewpoint/') and name.endswith('.class'):
                _,ss=references(archive.read(name));current.update(ss);current.update(s.replace('\x01','%s') for s in ss)
    for f in (SNAP/'3809306528').rglob('*.lua'):
        current.update(decode(m.group()) for m in TOKEN.finditer(f.read_text('utf-8-sig')) if not m.group().startswith('--'))
    retired=[r for r in old_vp['records'] if r['source'] not in current]
    retained=[r for r in old_vp['records'] if r['source'] in current]
    sources=[];reviewed=[]
    for stem in ['chunk-01','chunk-02','supplement','metadata']:
        before=read(VP/(stem+'-source.json'));after=read(VP/(stem+'-reviewed.json'))
        assert len(before)==len(after) and {(r['key'],r['source']) for r in before}=={(r['key'],r['source']) for r in after}
        assert all(r['status']=='reviewed' and r['reason'] for r in after)
        sources+=before;reviewed+=after
    # The generated shader directory README is copied to disk, not drawn.
    for row in reviewed:
        if row['translation'] and row['source'].startswith('Controls/'):
            row['translation']='控制/'+row['translation'].split('/',1)[1]
        if row['id']==1400:
            row.update(translation=None,reason='原作者导出的光影目录README正文，不属于显示入口，保持原文。')
    dump(VP/'records-reviewed.json',reviewed)
    live=retained+[r for r in reviewed if r['translation'] is not None]
    seen={r['source'] for r in live};next_id=max(r['id'] for r in reviewed)+1
    for row in misc:
        if row['target']=='ViewpointLua' and row['translation'] is not None and row['source'] not in seen:
            live.append(dict(key=f'UI_LaoYu_Viewpoint_{next_id:04d}',source=row['source'],translation=row['translation'],status='reviewed',origin='Viewpoint 0.1.6 Lua display'))
            seen.add(row['source']);next_id+=1
    assert len(seen)==len(live),'duplicate native display source'
    final=dict(old_vp,version='0.1.6',compatibleVersions=['0.1.6'],records=live)
    dump(VP/'review.json',final);dump(VP/'cleanup.json',{'removed_records':retired})
    ui={r['key']:r['translation'] for r in live}
    for key in ['UI_LaoYu_Viewpoint_MenuFramerate','UI_LaoYu_Viewpoint_SameAsGame']:
        ui[key]=read(ROOT/'translation_sources/Viewpoint/UI.json')[key]
    dump(ROOT/'translation_sources/Viewpoint/UI.json',ui)
    vp_target=manifest['targets']['Viewpoint'];vp_target.update(upstreamVersion='0.1.6',reviewFile=str((VP/'review.json').relative_to(ROOT)).replace('\\','/'))
    update_keys(vp_target,{'UI':ui});dump(ROOT/'tests/test_data/viewpoint_en_keys.json',sorted(ui))

    mappings=read(ROOT/'mod_options_titles.json')
    # The native page is now built from the key/pad API and has a scoped display adapter.
    for section in ['optionTexts','rowTexts','comboValues']:
        mappings[section]=[r for r in mappings[section] if r['modOptionsId']!='Viewpoint']
    source_keys={r['source']:r['key'] for r in live}
    key_text=(ROOT/'build/upstream-20261011/decompiled/viewpoint/platform/Keys.java').read_text('utf-8')
    bindings=[]
    for match in re.finditer(r'Keys\.(?:press|hold|menu)\("([^"]+)",\s*"([^"]+)"',key_text):
        id,label=match.groups();assert label in source_keys,label
        bindings.append({'id':id,'source':label,'key':source_keys[label]})
    mappings['displayOnlyKeybinds']=bindings
    final['keybinds']=bindings;dump(VP/'review.json',final)

    ads_target=manifest['targets']['ProjectViewpointADS'];ads_old=read(ROOT/ads_target['reviewFile'])
    known={r['source']:r for r in ads_old};ads_folder=ROOT/'translation_reviews/viewpoint-ads-20261011'
    ads_rows=read(ads_folder/'records-source.json')
    for row in ads_rows:
        previous=known.get(row['source'])
        row.update(translation=previous['translation'] if previous else translated[('ProjectViewpointADS',row['source'])],status='reviewed')
    dump(ads_folder/'records-reviewed.json',ads_rows)
    dump(ads_folder/'cleanup.json',{'removed_records':[r for r in ads_old if r['key'] not in {x['key'] for x in ads_rows}]})
    ui={r['key']:r['translation'] for r in ads_rows if r['delivery']=='catalog'}
    dump(ROOT/ads_target['sourceDir']/'UI.json',ui);update_keys(ads_target,{'UI':ui})
    ads_target.update(upstreamVersion='1.7.2',reviewFile=str((ads_folder/'records-reviewed.json').relative_to(ROOT)).replace('\\','/'),
                      upstreamJar=str(SNAP/'3812612054/mods/ProjectViewpointADS/42/media/java/client/ProjectViewpointADS.jar'))
    settings=read(ads_folder/'options-source.json');by_key={r['key']:r['translation'] for r in ads_rows}
    for section in ['optionTexts','rowTexts','comboValues']:mappings[section]=[r for r in mappings[section] if r['modOptionsId']!='ProjectViewpointADS']
    base={'modOptionsId':'ProjectViewpointADS','workshopId':'3812612054','source':'Workshop 3812612054 / Project Viewpoint ADS 1.7.2',
          'sourceFile':'mods/ProjectViewpointADS/42/media/lua/client/PVADS/PVADS_Options.lua'}
    for option in settings['options']:
        fields={field:{'sourceValue':option[field],'zhCN':by_key[f"UI_LaoYu_ModOptionsText_ProjectViewpointADS_{option['id']}_{field.title()}"]} for field in ['name','tooltip'] if option.get(field)}
        mappings['optionTexts'].append(dict(base,optionId=option['id'],fields=fields))
    for row in settings['groups']:mappings['rowTexts'].append(dict(base,rowType=row['type'],sourceValue=row['source'],translationKey=row['key'],zhCN=by_key[row['key']]))
    for id,values in settings['choices'].items():
        mappings['comboValues'].append(dict(base,optionId=id,values=[{'sourceValue':s,'zhCN':by_key[f'UI_LaoYu_ADS_Combo_{id}_{i+1}'],
            'translationKey':f'UI_LaoYu_ADS_Combo_{id}_{i+1}'} for i,s in enumerate(values)]))
    dump(ROOT/'mod_options_titles.json',mappings)

    movement_old=(ROOT/manifest['targets']['ViewpointThirdPerson']['reviewFile']).parent
    movement_new=ROOT/'translation_reviews/viewpoint-movement-20261011';rows=read(movement_old/'records-reviewed.json')
    for row in rows:
        if row['key']=='Sandbox_PVParkour_vault_tooltip':
            new=next(r for r in misc if r['target']=='ProjectViewpointParkour')
            row.update(source=new['source'],translation=new['translation'])
    dump(movement_new/'records-reviewed.json',rows);shutil.copyfile(movement_old/'options-source.json',movement_new/'options-source.json')
    dump(movement_new/'cleanup.json',{'removed_records':[]})
    all_files=[]
    for name,wid in [('ViewpointThirdPerson','3811587776'),('ViewpointSourceMovement','3811141563'),('ProjectViewpointParkour','3811645644')]:
        data=manifest['targets'][name];data['reviewFile']=str((movement_new/'records-reviewed.json').relative_to(ROOT)).replace('\\','/')
        data['upstreamJar']=str(next((SNAP/wid).rglob('*.jar')));all_files+=files(SNAP/wid)
        if name=='ProjectViewpointParkour':data['upstreamVersion']='workshop-20261011'
    dump(movement_new/'upstream-files.json',all_files)
    sandbox=read(ROOT/'translation_sources/Parkour/Sandbox.json');row=next(r for r in rows if r['key']=='Sandbox_PVParkour_vault_tooltip')
    sandbox[row['key']]=row['translation'];dump(ROOT/'translation_sources/Parkour/Sandbox.json',sandbox)

    qol_target=manifest['targets']['ProjectViewpointQOL'];qol_old=(ROOT/qol_target['reviewFile']).parent;qol_new=ROOT/'translation_reviews/viewpoint-qol-20261011'
    rows=read(qol_old/'records-reviewed.json');old_log="[ProjectViewpointQOL] Fix: run ZombieBuddy's one-time setup, then approve the 'Project Viewpoint QOL' JAR when it asks (tick Allow)."
    rows=[r for r in rows if r['source']!=old_log];next_id=max(r['id'] for r in rows)+1
    for s in ["[ProjectViewpointQOL] Fix: run ZombieBuddy's one-time setup and approve the 'Project Viewpoint QOL' JAR (tick Allow); re-approve after mod updates.",
              '[ProjectViewpointQOL] If it persists, load Project Viewpoint QOL AFTER Viewpoint in the mod list; the mod retries automatically and recovers without a restart.',
              '[ProjectViewpointQOL] Java bridge recovered after retry (mod load order).']:
        rows.append(dict(id=next_id,source=s,locations=[],translation=None,status='reviewed',reason='诊断日志保持原文。',native=False));next_id+=1
    dump(qol_new/'records-reviewed.json',rows)
    for name in ['native-reviewed.json','options-reviewed.json']:shutil.copyfile(qol_old/name,qol_new/name)
    dump(qol_new/'upstream-files.json',files(SNAP/'3811256204'))
    qol_target.update(reviewFile=str((qol_new/'records-reviewed.json').relative_to(ROOT)).replace('\\','/'),upstreamVersion='workshop-20261011')
    manifest['mod']['modversion']='1.11.0'
    manifest['upstreamAudit']={'date':'2026-10-11','snapshot':'build/workshop-snapshot-1.11.0','report':'reports/upstream-20261011/inventory.json',
                             'baselineBackup':'backups/before-1.11.0-upstream-20261011/project.zip'}
    dump(ROOT/'mod_manifest.json',manifest)
    print('1.11.0 ready',len(live),'VP mappings',len(retired),'old VP removed',len(bindings),'keyboard bindings',target['sourceStatistics'])

if __name__=='__main__':main()

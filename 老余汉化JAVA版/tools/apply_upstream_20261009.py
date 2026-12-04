"""Integrate the reviewed October upstream snapshot while retaining stable keys."""
import copy
import hashlib
import json
import re
import shutil
from pathlib import Path
from build_pzopt import prepare
from prepare_pzopt import TOKEN, decode

ROOT = Path(__file__).resolve().parents[1]
SNAPSHOT = ROOT/'build/workshop-snapshot-1.10.0'
REVIEW = ROOT/'translation_reviews/upstream-20261009'

def read(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))

def dump(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')

def files(root):
    return [{'file':str(p), 'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
            for p in sorted(root.rglob('*')) if p.is_file()]

def main():
    manifest = read(ROOT/'mod_manifest.json')
    assert manifest['mod']['modversion'] == '1.9.0', 'Only apply to the backed-up release.'
    reviewed = read(REVIEW/'records-reviewed.json')
    original = read(REVIEW/'records-source.json')
    assert len(reviewed) == len(original) == 48
    assert {(r['target'],r['id'],r['source']) for r in reviewed} == {(r['target'],r['id'],r['source']) for r in original}
    assert all(r['status'] == 'reviewed' for r in reviewed)
    translations = {(r['target'],r['source']):r['translation'] for r in reviewed}
    pz_target = manifest['targets']['PZ_Optimization']
    old = read(ROOT/pz_target['reviewFile'])
    by_source = {r['source']:r for r in old['records']}
    folder = ROOT/'translation_reviews/pzopt-20261009-84f875ec-zh-CN'
    rows = []
    for row in read(folder/'source.json'):
        previous = by_source.get(row['source'])
        draft = previous if previous else next(r for r in reviewed if r['target']=='PZ_Optimization' and r['id']==row['id'])
        rows.append({k:v for k,v in dict(row, translation=draft['translation'], reason=draft['reason'], status='reviewed').items()
                     if k not in ('known','previous_translation')})
    dump(folder/'records-reviewed.json', rows)
    for name in ['overlay-reviewed.json','dynamic-reviewed.json']:
        shutil.copyfile(ROOT/pz_target['reviewDirectory']/name, folder/name)
    dump(folder/'cleanup.json', {'removed_records':read(folder/'removed-source.json'), 'retired_records':[],
                                'removed_overlay':[], 'retired_overlay':[]})
    pz_target.update(upstreamVersion='84f875ec', reviewDirectory=str(folder.relative_to(ROOT)).replace('\\','/'),
                     reviewFile='translation_reviews/pzopt-20261009.json',
                     notes='84f875ec 的统一设置页、角色及车辆阴影、物件反射、低配预设和性能浮层；本体按原作者流程手动安装。')
    pz_target.pop('supplementalSnapshotReview', None)
    pz_target['sourceStatistics'] = dict(luaLiterals=len(rows),luaDisplay=sum(r['translation'] is not None for r in rows),
        luaTechnical=sum(r['translation'] is None for r in rows),overlayMappings=len(old['overlay']),dynamicTemplates=len(old['dynamic']))
    dump(ROOT/'mod_manifest.json', manifest)
    pz_ui, _ = prepare()
    pz_target.update(expectedTotal=len(pz_ui),expectedCategoryCounts={'UI':len(pz_ui)},enKeys=sorted(pz_ui))
    dump(ROOT/'tests/test_data/pzopt_en_keys.json', sorted(pz_ui))

    movement = ROOT/'translation_reviews/viewpoint-movement-20261009'
    previous_movement = ROOT/'translation_reviews/viewpoint-movement-20261007'
    records = read(previous_movement/'records-reviewed.json')
    settings = read(previous_movement/'options-source.json')
    removed = [r for r in records if r['key'].startswith('UI_LaoYu_ModOptionsText_ProjectViewpointParkour_wallLogKey_')
               or r['source']=='Source movement: no answer from the server, off for this game']
    records = [r for r in records if r not in removed]
    rename = {'toggleKey':'Source movement on/off', 'jumpKey':'Source jump'}
    for option in settings['ViewpointSourceMovement']['options']:
        if option['id'] in rename:
            source = rename[option['id']]
            option['name'] = source
            row = next(r for r in records if r['key']==f"UI_LaoYu_ModOptionsText_ViewpointSourceMovement_{option['id']}_Name")
            row.update(source=source,translation=translations[('ViewpointSourceMovement',source)])
    settings['ProjectViewpointParkour']['options'] = [r for r in settings['ProjectViewpointParkour']['options'] if r['id']!='wallLogKey']
    settings['ViewpointThirdPerson']['settings'] += [
        {'id':'thirdPersonCamera.indoorZoom','label':'Zoom in indoors'},
        {'id':'thirdPersonCamera.mouseSmoothing','label':'Mouse smoothing (s)'},
        {'id':'thirdPersonCamera.mouseAimSpeed','label':'Mouse speed while aiming'}]
    for row in reviewed:
        target = row['target']
        if target not in ('ViewpointThirdPerson','ViewpointSourceMovement') or row['translation'] is None:
            continue
        if row['source'] in rename.values():
            continue
        slug = 'ThirdPerson' if target=='ViewpointThirdPerson' else 'SourceMovement'
        key = row.get('key') or 'UI_LaoYu_'+slug+'_'+hashlib.sha256(row['source'].encode()).hexdigest()[:12]
        records.append(dict(target=target,key=key,category=row.get('category','UI'),source=row['source'],delivery='catalog',
                            translation=row['translation'],status='reviewed'))
    parkour_extra = read(ROOT/manifest['targets']['ProjectViewpointParkour']['supplementalReview'])
    for row in parkour_extra['records']:
        records.append(dict(row,target='ProjectViewpointParkour',category='Sandbox',delivery='catalog',status='reviewed'))
    dump(movement/'records-reviewed.json', records)
    dump(movement/'records-source.json', [dict(r,translation=None,status='pending') for r in records])
    dump(movement/'options-source.json', settings)
    dump(movement/'cleanup.json', {'removed_records':removed})
    movement_files = []
    mappings = read(ROOT/'mod_options_titles.json')
    mappings['optionTexts'] = [r for r in mappings['optionTexts'] if not(r['modOptionsId']=='ProjectViewpointParkour' and r['optionId']=='wallLogKey')]
    for row in mappings['optionTexts']:
        if row['modOptionsId']=='ViewpointSourceMovement' and row['optionId'] in rename:
            source = rename[row['optionId']]
            row['fields']['name'].update(sourceValue=source,zhCN=translations[('ViewpointSourceMovement',source)])
    for target, wid, version in [('ViewpointThirdPerson','3811587776','0.3.9'),
                                  ('ViewpointSourceMovement','3811141563','workshop-20261009'),
                                  ('ProjectViewpointParkour','3811645644','workshop-20261009')]:
        data = manifest['targets'][target]
        catalogs = {}
        for row in records:
            if row['target']==target and row['delivery']=='catalog':
                catalogs.setdefault(row['category'],{})[row['key']] = row['translation']
        for category, values in catalogs.items():
            dump(ROOT/data['sourceDir']/(category+'.json'), values)
        data.update(upstreamVersion=version, reviewFile=str((movement/'records-reviewed.json').relative_to(ROOT)).replace('\\','/'),
                    upstreamJar=str(next((SNAPSHOT/wid).rglob('*.jar'))),
                    expectedTotal=sum(map(len,catalogs.values())),enKeys=sorted(k for c in catalogs.values() for k in c),
                    expectedCategoryCounts={c:len(v) for c,v in catalogs.items()},categories=list(catalogs))
        data.pop('supplementalReview',None)
        movement_files += files(SNAPSHOT/wid)
    dump(movement/'upstream-files.json',movement_files)
    dump(ROOT/'mod_options_titles.json', mappings)

    # QoL changed only diagnostic strings. Keep all 232 reviewed display texts.
    qol_target = manifest['targets']['ProjectViewpointQOL']
    qol_old = (ROOT/qol_target['reviewFile']).parent
    qol_new = ROOT/'translation_reviews/viewpoint-qol-20261009'
    rows = read(qol_old/'records-reviewed.json')
    removed_qol = {'vanilla corpse menu bug','[ProjectViewpointQOL] Skipped an interaction gather on a corpse that trips a vanilla null-sprite bug (ISWorldObjectContextMenuLogic.fetch).'}
    rows = [r for r in rows if r['source'] not in removed_qol]
    next_id = max(r['id'] for r in rows)+1
    for source in ['known vanilla harvest bug','[ProjectViewpointQOL] Skipped an interaction gather that trips a known vanilla bug (null sprite on a corpse or missing inventory UI).','inventoryPane']:
        assert not any(r['source']==source for r in rows)
        rows.append(dict(id=next_id,source=source,locations=[],translation=None,status='reviewed',reason='内部字段或诊断日志，保留原样。',native=False))
        next_id += 1
    dump(qol_new/'records-reviewed.json',rows)
    for name in ['native-reviewed.json','options-reviewed.json']:
        shutil.copyfile(qol_old/name, qol_new/name)
    dump(qol_new/'upstream-files.json',files(SNAPSHOT/'3811256204'))
    qol_target.update(upstreamVersion='workshop-20261009',reviewFile=str((qol_new/'records-reviewed.json').relative_to(ROOT)).replace('\\','/'))

    for target,wid,version,slug in [('ViewpointTileFix','3814178814','1.2','viewpoint-tilefix-20261009'),
                                   ('Construction1PViewpoint','3812312558','0.1.5','construction1p-20261009')]:
        data = manifest['targets'][target]
        review = read(ROOT/data['reviewFile'])
        review.update(version=version,upstream=str(SNAPSHOT/wid),files=files(SNAPSHOT/wid))
        dest=ROOT/'translation_reviews'/slug/'review.json'
        dump(dest,review)
        data.update(upstreamVersion=version,reviewFile=str(dest.relative_to(ROOT)).replace('\\','/'))
    vp_target=manifest['targets']['Viewpoint']
    vp_review=read(ROOT/vp_target['reviewFile'])
    vp_review['version']='0.1.5a-hotfix'
    vp_review['compatibleVersions']=list(dict.fromkeys(vp_review['compatibleVersions']+['0.1.5a-hotfix']))
    dump(ROOT/'translation_reviews/viewpoint-0.1.5a-hotfix-20261009.json',vp_review)
    vp_target.update(upstreamVersion='0.1.5a-hotfix',reviewFile='translation_reviews/viewpoint-0.1.5a-hotfix-20261009.json')
    manifest['mod']['modversion']='1.10.0'
    manifest['upstreamAudit']={'date':'2026-10-09','snapshot':'build/workshop-snapshot-1.10.0',
                             'report':'reports/upstream-20261009/inventory.json',
                             'baselineBackup':'backups/before-1.10.0-upstream-20261009/project.zip'}
    dump(ROOT/'mod_manifest.json',manifest)
    print('Applied 1.10.0', 'PZO',len(pz_ui),pz_target['sourceStatistics'], 'movement records',len(records))

if __name__=='__main__':
    main()

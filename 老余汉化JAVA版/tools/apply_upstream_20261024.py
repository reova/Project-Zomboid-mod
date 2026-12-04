"""Update INM and the current/legacy RV profiles without changing vehicle data."""
import json,re,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
SNAP=ROOT/'build/workshop-snapshot-1.20.0'
REVIEW=ROOT/'translation_reviews/upstream-20261024'
def read(p):return json.loads(p.read_text('utf-8-sig'))
def dump(p,v):
    p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def update(target,cats):
    target.update(categories=list(cats),expectedCategoryCounts={c:len(v) for c,v in cats.items()},expectedTotal=sum(map(len,cats.values())),enKeys=sorted(k for v in cats.values() for k in v))
def main():
    m=read(ROOT/'mod_manifest.json');assert m['mod']['modversion']=='1.19.0'
    delta=read(REVIEW/'records-reviewed.json');native=read(REVIEW/'framework-native-reviewed.json')
    translations={r['source']:r['translation'] for r in delta if r['translation']}
    rv=m['targets']['ViewpointRVs'];old=read(ROOT/rv['reviewFile']);known={r['source']:r['translation'] for r in old if r.get('source') and r.get('translation')}
    known.update(translations);rvdir=ROOT/rv['sourceDir'];cats={f.stem:read(f) for f in rvdir.glob('*.json')};added=[];branch={}
    for mod in ['DeadWorksNomadRV','DeadWorksDaleRV']:
        for f in (SNAP/'3820158673/mods'/mod).glob('**/Translate/EN/*.json'):
            category=f.stem;out=cats.setdefault(category,{})
            for key,source in read(f).items():
                if key in out:
                    # Shared keys retain their legacy meaning; three changed values get branch aliases.
                    if key in ['IGUI_GridRV_BackupNotice','IGUI_GridRV_BackupNoticeServer','Tooltip_item_GridRVArmourManual']:
                        branch[key]='UI_LaoYu_DeadWorks_'+key
                    continue
                zh=known.get(source) or next((v for k,v in known.items() if k.casefold()==source.casefold()),None)
                assert zh,(key,source)
                out[key]=zh;added.append(dict(category=category,key=key,source=source,translation=zh,status='reviewed'))
    for row in native:
        assert row['status']=='reviewed' and row['translation'];out=cats.setdefault(row['category'],{})
        assert row['key'] not in out;out[row['key']]=row['translation'];added.append(dict(row))
    branch_text={
        'IGUI_GridRV_BackupNotice': '<CENTRE> <SIZE:medium> <RGB:1,0.75,0.25> 房车已迁移到框架 <LINE> <LINE> <LEFT> <SIZE:small> <RGB:1,1,1> Nomad 和 Dale 房车现由 DeadWorks Vehicle Framework 驱动。每辆房车首次载入时，会转换车内所有家具、冰箱、储物柜、水和电池。<LINE> 转换应会自动完成，但请保留此次更新前的备份，以防发生问题。<LINE> <LINE> <RGB:1,0.75,0.25> 备份方法 <RGB:1,1,1> <LINE> 1. 返回主菜单。<LINE> 2. 打开 <RGB:0.55,0.85,1> Zomboid <RGB:1,1,1> 文件夹，Windows 通常位于 <RGB:0.55,0.85,1> C:/Users/your name/Zomboid <RGB:1,1,1> <LINE> 3. 把 <RGB:0.55,0.85,1> Saves <RGB:1,1,1> 文件夹复制到安全位置。<LINE> 要撤销更新，请恢复备份并回到先前版本。<LINE> <LINE> <CENTRE> <RGB:0.6,0.6,0.6> 此消息只显示一次。',
        'IGUI_GridRV_BackupNoticeServer': '<CENTRE> <SIZE:medium> <RGB:1,0.75,0.25> 房车已迁移到框架 <LINE> <LINE> <LEFT> <SIZE:small> <RGB:1,1,1> Nomad 和 Dale 房车现由 DeadWorks Vehicle Framework 驱动。每辆房车首次载入时，会转换车内所有家具、冰箱、储物柜、水和电池。<LINE> 转换应会自动完成，但请保留此次更新前的备份，以防发生问题。<LINE> <LINE> <RGB:1,0.75,0.25> 备份方法 <RGB:1,1,1> <LINE> 1. 停止服务器。<LINE> 2. 打开 <RGB:0.55,0.85,1> Zomboid <RGB:1,1,1> 文件夹，Windows 通常位于 <RGB:0.55,0.85,1> C:/Users/your name/Zomboid <RGB:1,1,1> <LINE> 3. 把 <RGB:0.55,0.85,1> Saves/Multiplayer <RGB:1,1,1> 下该服务器的文件夹复制到安全位置。<LINE> 要撤销更新，请恢复备份并回到先前版本。<LINE> <LINE> <CENTRE> <RGB:0.6,0.6,0.6> 此消息只显示一次。',
        'Tooltip_item_GridRVArmourManual':'传授：焊接房车尖刺冲角（V 形楔）、焊接房车侧裙装甲、焊接房车排障器'}
    for key,alias in branch.items():cats['UI'][alias]=branch_text[key]
    # Bed is starter profile data, not a new runtime display entry; do not change profiles.
    ui=ROOT/m['targets']['IsometricNoMore']['sourceDir']/'IG_UI.json';inm=read(ui)
    source=read(SNAP/'3819166046/mods/isometricnomore/42/media/lua/shared/Translate/EN/IG_UI.json')
    for key,value in source.items():
        if key not in inm:inm[key]=translations[value]
    dump(ui,inm)
    rows=read(ROOT/m['targets']['IsometricNoMore']['reviewFile'])
    existing={r['key'] for r in rows}
    for key,value in source.items():
        if key not in existing:rows.append(dict(category='IG_UI',key=key,source=value,translation=inm[key],status='reviewed'))
    dump(REVIEW/'inm-reviewed.json',rows);target=m['targets']['IsometricNoMore'];target.update(upstreamVersion='0.1.22',reviewFile='translation_reviews/upstream-20261024/inm-reviewed.json')
    update(target,{c:read(ROOT/target['sourceDir']/(c+'.json')) for c in target['categories']})
    for c,values in cats.items():dump(rvdir/(c+'.json'),values)
    dump(REVIEW/'rvs-reviewed.json',old+added)
    rv.update(upstreamVersion='0.9.0 / Dale 0.2.0 / legacy 0.8.50',reviewFile='translation_reviews/upstream-20261024/rvs-reviewed.json',supportedModIds=['GridRV','GridRVHost','DaleChieftainRV','DeadWorksNomadRV','DeadWorksDaleRV'],frameworkVersion='1.0.0',frameworkWorkshopId='3825724093')
    update(rv,cats)
    for name in ['DeadWorksVehicleFramework','DeadWorksNomadRV','DeadWorksDaleRV']:
        if name not in m['mod']['loadModAfter']:m['mod']['loadModAfter'].append(name)
    m['mod']['modversion']='1.20.0';m['upstreamAudit']={'date':'2026-10-24','snapshot':'build/workshop-snapshot-1.20.0','report':'reports/upstream-20261024/inventory.json','baselineBackup':'backups/before-1.20.0-upstream-20261024/project.zip'}
    dump(ROOT/'mod_manifest.json',m)
    data=ROOT/'Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_RvData.lua'
    data.write_text(data.read_text('ascii')+'\nLaoYuRvBranchKeys = {\n'+''.join('    ['+json.dumps(k)+'] = '+json.dumps(v)+',\n' for k,v in branch.items())+'}\n',encoding='ascii')
    dump(REVIEW/'integration.json',{'new_native_keys':len(added),'branch_keys':branch,'legacy_texts_retained':True,'framework_version':'1.0.0'})
    print('Applied native keys',len(added),'branches',len(branch))
if __name__=='__main__':main()

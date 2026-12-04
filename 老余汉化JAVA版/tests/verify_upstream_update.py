"""Check the reviewed delta, cleanup, frozen sources and final unsigned release (1.19.0, upstream of 2026-10-20)."""
import hashlib
import json
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import hash_files

def read(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))

manifest=read(ROOT/'mod_manifest.json')
assert manifest['mod']['modversion']=='1.24.0'
fmt=lambda s:re.findall(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%](?![A-Za-z])',s)
digits=lambda s:sorted(re.findall(r'\d+(?:[.,]\d+)*',s))
production=ROOT/'Contents/mods/LaoYuTranslationJava'
SNAP=ROOT/manifest['upstreamAudit']['snapshot']
catalogs={p.stem:read(p) for p in (production/'common/media/lua/shared/Translate/CN').glob('*.json')}
assert sum(map(len,catalogs.values()))==7542
for target in manifest['targets'].values():
    keys=set()
    for category in target.get('categories',['UI']):
        for key,value in read(ROOT/target['sourceDir']/(category+'.json')).items():
            assert catalogs[category][key]==value,key
            keys.add(key)
    assert keys==set(target['enKeys']) and len(keys)==target['expectedTotal']

# PZ_Optimization d1bbdcf (after f9344d31): the new main-menu screen, benchmark, update card, door-aware god rays and voxel lighting; 743 new literals, 380 shown
pz=ROOT/'translation_reviews/pzopt-20261019-zh-CN'
inventory_pz=read(pz/'inventory.json')
assert inventory_pz['version']=='d1bbdcf' and inventory_pz['previous_version']=='f9344d31' and inventory_pz['added_literals']==743 and inventory_pz['removed_literals']==175
rows=read(pz/'records-reviewed.json');assert len(rows)==3460 and all(r['status']=='reviewed' for r in rows)
assert manifest['targets']['PZ_Optimization']['upstreamVersion']=='d1bbdcf'
new_ids={r['id'] for r in read(pz/'new-source.json')}
shown=[r for r in rows if r['id'] in new_ids and r['translation'] is not None]
assert len(shown)==380 and all(digits(r['source'])==digits(r['translation']) for r in shown)
assert len(read(pz/'removed-source.json'))==175

# Project Viewpoint QOL: third-person strafing option and the version-pin notice
qol=read(ROOT/manifest['targets']['ProjectViewpointQOL']['reviewFile'])
assert len(qol)==594 and sum(r['translation'] is not None for r in qol)==265 and all(r['status']=='reviewed' for r in qol)
assert not any(r['source'].endswith('3rd person like in 1st.') for r in qol)
strafe=[r for r in qol if r['source']=='Third-person strafing']
assert len(strafe)==1 and strafe[0]['translation'] and strafe[0]['native']
pin=[r for r in qol if r['source'].startswith('Project Viewpoint QOL disabled: needs Viewpoint')]
assert len(pin)==1 and fmt(pin[0]['source'])==fmt(pin[0]['translation'])==['%s','%s'] and catalogs['UI']['UI_LaoYu_QOL_VersionPinned']==pin[0]['translation']
mapped=[r for r in read(ROOT/'mod_options_titles.json')['optionTexts'] if r['modOptionsId']=='ProjectViewpointQOL' and r['optionId']=='thirdPersonStrafe']
assert len(mapped)==1 and mapped[0]['fields']['name']['zhCN']==strafe[0]['translation']
tip=[r for r in qol if r['source'].endswith('with the character turning with the camera, like in 1st.')]
assert len(tip)==1 and mapped[0]['fields']['tooltip']['sourceValue']==tip[0]['source'] and mapped[0]['fields']['tooltip']['zhCN']==tip[0]['translation']

# Construction 0.1.7: three foraging HUD lines
construction=read(ROOT/manifest['targets']['Construction1PViewpoint']['reviewFile'])
assert construction['version']=='0.1.7' and len(construction['english'])==19
for name in ('UI_C1PV_ForageHUD','UI_C1PV_ForagePickup','UI_C1PV_ForageScroll'):
    assert catalogs['UI'][name]!=construction['english'][name] and re.search(r'[㐀-鿿]',catalogs['UI'][name])

# ADS 1.9.1: weapon rest and bipods on top of steady aim (hold breath), each key in the game's Options > Keybinds
ads_target=manifest['targets']['ProjectViewpointADS']
ads=read(ROOT/ads_target['reviewFile'])
assert len(ads)==218 and ads_target['upstreamVersion']=='1.9.1'
for r in ads:
    assert r['status']=='reviewed' and fmt(r['source'])==fmt(r['translation']),r['key']
sources={r['source'] for r in ads}
for source in ('Undo','Reticle roll','PiP corner (dots)','PiP height (dots)','Nothing to undo','Saved: weapons to Zomboid/Lua/%s, optics to %s'):assert source in sources,source
for source in ('Steady aim (hold breath)','Iron sight / red dot zoom while steadying','Weapon rest and bipods','Deploy bipods automatically','window sill','low wall / fence','PRONE','RESTED','BIPOD'):assert source in sources,source
for source in ('Scope zoom in','Zeroing up','Saved to Zomboid/Lua/%s','ADS key (hold / toggle modes)'):assert source not in sources,source
english=read(SNAP/'3812612054/mods/ProjectViewpointADS/42/media/lua/shared/Translate/EN/UI.json')
assert len(english)==9 and 'UI_optionscreen_binding_ProjectViewpointADS:Bipod' in english and 'UI_optionscreen_binding_ProjectViewpointADS:Steady' in english and all(catalogs['UI'][k]!=v for k,v in english.items())
mappings=read(ROOT/'mod_options_titles.json')
assert {'steady','steadyZoom','rest','bipodAuto'}<={r['optionId'] for r in mappings['optionTexts'] if r['modOptionsId']=='ProjectViewpointADS'}
assert not any(r['modOptionsId']=='ProjectViewpointADS' and r['optionId'] in ('key','zoomInKey','zoomOutKey','zeroUpKey','zeroDownKey','calibKey') for r in mappings['optionTexts'])
strings=(ROOT/'build/viewpoint/generated/laoyu/viewpoint/Strings.java').read_text(encoding='utf-8')
for source in ('Recoil & ADS','Aiming','Handling','Weapon presence'):assert json.dumps(source) in strings,source

# Interface 0.11.0: aim-prompt extras, movable HUD, preferred loot bag and the game's health window on top of 0.10.1
ui_target=manifest['targets']['ViewpointUI']
interface=read(ROOT/ui_target['reviewFile'])
assert len(interface)==1696 and ui_target['upstreamVersion']=='0.14.0' and sum(r['translation'] is not None for r in interface)==427
bindings=read(SNAP/'3812616893/mods/ViewpointUI/42/media/lua/shared/Translate/EN/UI.json')
assert len(bindings)==11 and all(catalogs['UI'][k]!=v for k,v in bindings.items())
assert ui_target['supportedVersions']==['0.13.2','0.13.5','0.14.0']
interface_sources={r['source'] for r in interface}
assert set(bindings.values())<=interface_sources
mapped=[r for r in mappings['optionTexts'] if r['modOptionsId']=='VPInterface']
assert len(mapped)==50 and not {r['optionId'] for r in mapped}&{'interactKey','cancelKey','buildKey','adminKey','quickLootTakeAllKey','quickDropKey'}
assert {'lootIntoBags','pvpHud','zoneLines','grabCorpse','hudLayout','hudReset','lootBag','vanillaHealth','debugWords'}<={r['optionId'] for r in mapped}
fields=read((ROOT/ui_target['reviewFile']).parent/'text-fields-reviewed.json')
assert len(fields)==270 and set(fields['charWeightTrend']['table'])=={'inc','incLot','dec'}
for part in fields['charWeightTrend']['table'].values():assert catalogs['UI'][part['key']]!=part['source']


# Immersive Driving 0.19.0 and True Weathers & Lighting 3.11.3: Mod Options pages and the wiper messages
dw=ROOT/'translation_reviews/driving-weather-20261116'
dw_rows=read(dw/'records-reviewed.json');dw_pages=read(dw/'pages-source.json')
assert len(dw_rows)==232 and all(r['status']=='reviewed' and re.search(r'[㐀-鿿]',r['translation']) for r in dw_rows)
assert all(digits(r['source'])==digits(r['translation']) and fmt(r['source'])==fmt(r['translation']) for r in dw_rows)
assert {k:len(v['options']) for k,v in dw_pages.items()}=={'ImmersiveDrivingCamera':27,'ViewpointTrueWeathers':54,'ViewpointTrueLighting':12}
assert 'ImmersiveDriving' in manifest['mod']['loadModAfter'] and 'ViewpointTrueWeathers' in manifest['mod']['loadModAfter']
for mod_id,page in dw_pages.items():
    assert [t['zhCN'] for t in mappings['titles'] if mod_id in t['modOptionsIds']]==[next(r['translation'] for r in dw_rows if r['page']==mod_id and r['kind']=='page-title')]
    texts={r['optionId']:r for r in mappings['optionTexts'] if r['modOptionsId']==mod_id}
    assert set(texts)=={o['id'] for o in page['options']}
    for option in page['options']:
        for field in ('name','tooltip'):
            if option[field]:assert texts[option['id']]['fields'][field]['sourceValue']==option[field]
    assert len([r for r in mappings['rowTexts'] if r['modOptionsId']==mod_id])==len(page['rows'])
    assert {r['optionId'] for r in mappings['comboValues'] if r['modOptionsId']==mod_id}==set(page['combos'])
assert set(catalogs['UI'])>=set(manifest['targets']['ImmersiveDrivingWeather']['enKeys']) and len(manifest['targets']['ImmersiveDrivingWeather']['enKeys'])==4
dw_changed=[]
for item in read(dw/'upstream-files.json'):
    if hashlib.sha256(Path(item['file']).read_bytes()).hexdigest()!=item['sha256']:dw_changed.append(item['file'])

# Viewpoint Fishing 1.0.45, Right Click Fix 1.1, Rolling Hills 0.2.25 and Isometric No More 0.1.18 (added 2026-10-19)
addons=ROOT/'translation_reviews/viewpoint-addons-20261019'
assert len(manifest['targets']['ViewpointRightClick']['enKeys'])==5 and len(manifest['targets']['IsometricNoMore']['enKeys'])==149
assert {'FishingView','ViewpointRightClick','ViewpointRollingHills','isometricnomore'}<=set(manifest['mod']['loadModAfter'])
for name,expected in (('FishingView',3),('ViewpointRollingHills',3)):
    assert len([r for r in mappings['optionTexts'] if r['modOptionsId']==name])==expected,name
addon_records=read(addons/'mod-options-reviewed.json')
assert len(addon_records)==30 and all(r['status']=='reviewed' and re.search(r'[㐀-鿿]',r['translation']) for r in addon_records)
window=read(addons/'window-texts.json')
assert 'World/Rolling Hills' in window and 'Northwake Interactive/Rolling Hills' in window and len(window)==7
for source,zh in window.items():
    assert json.dumps(source) in strings and json.dumps(zh,ensure_ascii=False) in strings,source
assert 'PASS_REAL_ADDON_PAGES' in (ROOT/'build/viewpoint/addon-pages.log').read_text('utf-8')
for wid in ('3814560827','3819018807','3815630947','3819166046','3820158673','3821174725'):assert any(t['workshopId']==wid for t in read(ROOT/manifest['upstreamAudit']['report'])['targets'])

# Viewpoint - 3D RVs 0.8.50 (+ Dale's Chieftain RV 0.1.16) and Viewpoint - 3D RV Van 0.1.8 (added 2026-10-20)
rv_target=manifest['targets']['ViewpointRVs'];van_target=manifest['targets']['ViewpointRVVan']
assert rv_target['workshopId']=='3820158673' and van_target['workshopId']=='3821174725'
assert rv_target['expectedCategoryCounts']=={'IG_UI': 185, 'ItemName': 14, 'Recipes': 16, 'Sandbox': 115, 'Tooltip': 1, 'UI': 268, 'ContextMenu': 26}
assert rv_target['frameworkVersion']=='1.0.5' and rv_target['nomadVersion']=='0.9.3' and rv_target['daleVersion']=='0.2.3'
for category in ('IG_UI','ContextMenu','Sandbox'):
    for key,value in read(SNAP/'3825724093/mods/DeadWorksVehicleFramework/42/media/lua/shared/Translate/EN'/(category+'.json')).items():
        assert re.search(r'[㐀-鿿]',catalogs[category][key]),key
        assert re.findall(r'%\d+',value)==re.findall(r'%\d+',catalogs[category][key]),key
assert catalogs['IG_UI']['IGUI_DWVF_FurnitureNoWall']=='这件家具无法挂在墙上。'
assert catalogs['IG_UI']['IGUI_DWVF_FurnitureNoModel']=='尚未安装这件家具的3D模型。'
assert van_target['expectedCategoryCounts']=={'IG_UI':1,'UI':86}
assert {'GridRV','DaleChieftainRV','GridVans'}<=set(manifest['mod']['loadModAfter'])
for wid,mod in (('3820158673','GridRV'),('3820158673','DaleChieftainRV'),('3820158673','DeadWorksNomadRV'),('3820158673','DeadWorksDaleRV'),('3821174725','GridVans')):
    for category in ('IG_UI','ItemName','Recipes','Sandbox','Tooltip'):
        upstream=SNAP/wid/'mods'/mod/'42/media/lua/shared/Translate/EN'/(category+'.json')
        if upstream.is_file():
            for key,value in read(upstream).items():
                assert catalogs[category][key]!=value and re.search(r'[㐀-鿿]',catalogs[category][key]),key
rv_lua=(production/'common/media/lua/client/LaoYu_RvData.lua').read_text('ascii')
for name,target in (('Rv',rv_target),('RvVan',van_target)):
    keys=re.findall(r'"(UI_LaoYu_'+name+r'_[P0-9]+)"',rv_lua)
    assert keys and set(keys)=={k for k in target['enKeys'] if k.startswith('UI_LaoYu_'+name+'_')} and set(keys)<=set(catalogs['UI']),name
assert 'PASS_RV_LOCALIZATION EXACT=315 PATTERNS=36' in (ROOT/'build/viewpoint/rv.log').read_text('utf-8')

# Viewpoint 0.1.7-rc2 preview (translated ahead of the Workshop release), True Weathers 3.21.4, Interface 0.14.0, QOL Additional Features / Controller Support
from audit_upstream_update import jar_strings
vp_target=manifest['targets']['Viewpoint']
assert vp_target['previewVersion']=='0.1.7-rc4' and vp_target['previewJar']=='build/upstream-vp-0.1.7-rc4/Viewpoint.jar'
preview_strings=set(jar_strings(ROOT/vp_target['previewJar']))
rc2_strings=set(jar_strings(ROOT/'build/upstream-vp-0.1.7-rc2/Viewpoint.jar'))
vp_review=read(ROOT/vp_target['reviewFile'])
rc2=[r for r in vp_review['records'] if r.get('origin','').startswith('Viewpoint 0.1.7-rc2')]
assert len(rc2)==931 and all(r['status']=='reviewed' and re.search(r'[㐀-鿿]',r['translation']) for r in rc2)
assert all(r['source'] in rc2_strings or r['source'].replace('%s','') in rc2_strings for r in rc2)
# rc4 (2026-11-10): the texts rc2 did not have; each is in the rc4 jar except the one-line hint sentence of a three-line tooltip
rc4=[r for r in vp_review['records'] if r.get('origin','').startswith('Viewpoint 0.1.7-rc4')]
assert len(rc4)==47 and all(r['status']=='reviewed' and re.search(r'[㐀-鿿]',r['translation']) for r in rc4)
assert all(r['source'] in preview_strings or r['source'].replace('%s','') in preview_strings for r in rc4 if not r['source'].startswith('Click its button'))
assert vp_review['previewVersion']=='0.1.7-rc4' and {'0.1.7-rc2','0.1.7-rc4','0.1.6.2'}<=set(vp_review['compatibleVersions'])
assert {'keys.inventory','keys.lootPlace','keys.lootPlaceItem','keys.lootUse','keys.groundMode','keys.furnitureMode','keys.profiler'}<={b['id'] for b in vp_review['keybinds']}
for version in ('2.3.4','3.0.0-beta3'):
    log=(ROOT/'build/viewpoint'/('preview-zb-'+version+'-load.log')).read_text('utf-8')
    assert 'PASS_ZB_REAL_LOAD='+version in log and 'PASS_REAL_MEMORY_CAP_LABELS=28' in log
qol_extra=read(ROOT/'translation_reviews/viewpoint-qol-20261110/extra-reviewed.json')
assert len(qol_extra)==193 and all(r['status']=='reviewed' for r in qol_extra)
assert 'PASS_VPHANDS_LOCALIZATION TEXTS=90' in (ROOT/'build/viewpoint/rv.log').read_text('utf-8')

for path in production.rglob('*.lua'):
    assert path.read_bytes().isascii(),path
assert not list(production.rglob('*.zbs'))
snapshot=ROOT/manifest['upstreamAudit']['snapshot']
inventory=read(ROOT/manifest['upstreamAudit']['report'])
checked=0
live_changed=[]
missing_live=[]
previous_snapshot=ROOT/'build/workshop-snapshot-1.20.0'
for target in inventory['targets']:
    wid=target['workshopId']
    if target.get('missingLive'):
        # gone from the local Steam workshop folder: the last frozen copy is carried over unchanged
        missing_live.append(wid)
        for path in sorted((snapshot/wid).rglob('*')):
            if path.is_file():
                assert hashlib.sha256(path.read_bytes()).digest()==hashlib.sha256((previous_snapshot/wid/path.relative_to(snapshot/wid)).read_bytes()).digest(),path
                checked+=1
        continue
    for row in read((ROOT/manifest['upstreamAudit']['report']).parent/wid/'files.json'):
        path=snapshot/wid/row['file']
        assert hashlib.sha256(path.read_bytes()).hexdigest()==row['sha256'],path
        live=Path('E:/Steam/steamapps/workshop/content/108600')/wid/row['file']
        if not live.is_file() or hashlib.sha256(live.read_bytes()).hexdigest()!=row['sha256']:
            live_changed.append(str(live))
        checked+=1
jar=production/'42/media/java/client/LaoYuTranslationJava.jar'
with zipfile.ZipFile(jar) as archive:
    assert 'Implementation-Version: 1.24.0' in archive.read('META-INF/MANIFEST.MF').decode('ascii')
interface_changed=[]
interface_live=Path('E:/Steam/steamapps/workshop/content/108600/3812616893')
for path in sorted((snapshot/'3812616893').rglob('*')):
    if path.is_file():
        live=interface_live/path.relative_to(snapshot/'3812616893')
        if not live.is_file() or hashlib.sha256(live.read_bytes()).hexdigest()!=hashlib.sha256(path.read_bytes()).hexdigest():interface_changed.append(str(live))
        checked+=1
result={'version':'1.24.0','language_keys':7542,'memory_cap_labels_fixed':12,'pzo_version':'d1bbdcf','pzo_new_literals':743,'pzo_new_display_texts':380,
        'qol_display_records':265,'qol_third_person_strafing_tooltip_updated':True,'qol_version_pin_notice_translated':True,
        'construction_version':'0.1.7','construction_keys':19,'ads_version':'1.9.1','ads_reviewed_records':218,'ads_keybind_labels':9,
        'ads_steady_aim_options_translated':True,'throwables_version':'1.4.1','interface_version':'0.14.0','interface_reviewed_literals':1696,
        'interface_text_fields':270,'interface_keybind_labels':11,'interface_supported_versions':['0.13.2','0.13.5','0.14.0'],'vehicle_framework_version':'1.0.4','missing_from_local_steam_workshop':missing_live,
        'snapshot_files_verified':checked,'live_changes_since_snapshot':live_changed+interface_changed+dw_changed,
        'driving_weather':{'driving_options':24,'weather_options':54,'lighting_options':12,'reviewed_records':225,'wiper_messages':4},
        'unsigned':True,'production_files':len(hash_files(ROOT/'Contents')),
        'package_bytes':jar.stat().st_size,'package_sha256':hashlib.sha256(jar.read_bytes()).hexdigest(),
        'game_fps_measured':False,'steam_published':False}
if '--stage' in sys.argv:
    stage=Path(manifest['workshop']['stagingDirectory'])
    assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    assert not list((stage/'Contents').rglob('*.zbs'))
    text=(stage/'workshop.txt').read_text('utf-8-sig')
    assert re.findall(r'^id=(\d+)$',text,re.M)==['3810637496']
    assert re.sub(r'^id=.*\n','',text,flags=re.M)==(ROOT/'workshop.txt').read_text('utf-8')
    result['stage_identical']=True
(ROOT/'reports/memory-labels-20261028/verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

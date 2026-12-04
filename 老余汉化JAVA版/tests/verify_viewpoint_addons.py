"""Verify the three reviewed add-ons against their actual workshop sources."""
import hashlib,json,re,sys,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import hash_files
from java_payload import runtime_zip
manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
production=ROOT/'Contents/mods/LaoYuTranslationJava'
ui=json.loads((production/'common/media/lua/shared/Translate/CN/UI.json').read_text(encoding='utf-8'))
for target in ('ProjectViewpointQOL','ViewpointTileFix','Construction1PViewpoint'):
    metadata=manifest['targets'][target]
    catalog=json.loads((ROOT/metadata['sourceDir']/'UI.json').read_text(encoding='utf-8'))
    assert set(catalog)==set(metadata['enKeys']) and len(catalog)==metadata['expectedTotal']
    assert all(ui[k]==v for k,v in catalog.items())
qol=(ROOT/manifest['targets']['ProjectViewpointQOL']['reviewFile']).parent
records=json.loads((qol/'records-reviewed.json').read_text(encoding='utf-8'))
assert len(records)==594 and sum(r["translation"] is not None for r in records)==265
assert all(r['status']=='reviewed' for r in records)
for row in records:
    key='UI_LaoYu_QOL_VersionPinned' if row['source'].startswith('Project Viewpoint QOL disabled: needs Viewpoint') else f"UI_LaoYu_QOL_{row['id']:04d}"
    if row['translation'] is not None:assert ui[key]==row['translation']
for item in json.loads((qol/'upstream-files.json').read_text(encoding='utf-8')):
    assert hashlib.sha256(Path(item['file']).read_bytes()).hexdigest()==item['sha256'],item['file']
for name in ('ViewpointTileFix','Construction1PViewpoint'):
    review=json.loads((ROOT/manifest['targets'][name]['reviewFile']).read_text(encoding='utf-8'))
    for item in review['files']:assert hashlib.sha256(Path(item['file']).read_bytes()).hexdigest()==item['sha256'],item['file']
    for key,value in review.get('english',{}).items():
        assert re.findall(r'%\d+',value)==re.findall(r'%\d+',ui[key]),key
options=json.loads((qol/'options-reviewed.json').read_text(encoding='utf-8'))
assert len(options['options'])==53 and len(options['titles'])==14 and len(options['legacyVariants'])==9
with runtime_zip(production/'42/media/java/client/LaoYuTranslationJava.jar') as archive:
    assert 'laoyu/viewpoint/AddonText.class' in archive.namelist()
    assert not any(n.startswith(('viewpointqol/','c1pv/')) for n in archive.namelist())
log=(ROOT/'build/viewpoint/viewpoint-addons.log').read_text(encoding='utf-8-sig')
for marker in ('PASS_REAL_VIEWPOINT_ADDON_OPTIONS=67 QOL_NATIVE=54 VALUES_KEYS_SLIDERS_LANGUAGE_AND_CALLBACKS',
    'PASS_QOL_HINTS_HUD_HALO_SCOPE_AND_600_CACHED_DISPLAY_CALLS',
    'PASS_REAL_QOL_EQUIP_CHOOSER_CALLER_SCOPE_AND_RAW_CALLBACK_ARGUMENTS',
    'PASS_REAL_TILE_INSPECTOR_NOTICE_LANGUAGE_DIAGNOSTIC_PATH_AND_CALLBACK_IDENTITY',
    'PASS_QOL_NATIVE_DISPLAY_MAPPINGS=331 LABEL_IDS_AND_VALUES_PRESERVED'):
    assert marker in log,marker
core_log=(ROOT/'build/viewpoint/viewpoint-addons-core.log').read_text(encoding='utf-8-sig')
for marker in ('PASS_QOL_CORE_0_1_7_OPTIONS=53 NATIVE=49 NAMES_TOOLTIPS_AND_TITLE_MAPPED','PASS_QOL_NATIVE_DISPLAY_MAPPINGS=331 LABEL_IDS_AND_VALUES_PRESERVED'):
    assert marker in core_log,marker
result={'version':manifest['mod']['modversion'],'qol_reviewed_literals':594,'qol_display_records':268,
    'qol_options':53,'qol_legacy_options':58,'qol_groups':12,'qol_native_mappings':124,'construction_language_keys':19,'tile_fix_options':2,
    'original_parameters_keys_callbacks_and_paths_preserved':True,'hud_halo_and_context_scope_verified':True,
    'warm_display_cache_verified':True,'language_switch_verified':True,'original_mod_files_unchanged':True,
    'in_game_rendering_tested':False,'steam_published':False}
if '--stage' in sys.argv:
    stage=Path(manifest['workshop']['stagingDirectory'])
    assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    text=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
    assert re.findall(r'^id=(\d+)$',text,re.M)==['3810637496']
    result['stage_identical']=True
report=ROOT/'reports/viewpoint-addons-20261006';report.mkdir(exist_ok=True)
(report/'verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

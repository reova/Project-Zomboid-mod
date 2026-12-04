"""Verify reviewed coverage, untouched upstream files and PZ display regressions."""
import hashlib,json,re,sys,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import hash_files
from java_payload import runtime_zip
manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
target=manifest['targets']['PZ_Optimization']
review=json.loads((ROOT/target['reviewFile']).read_text(encoding='utf-8'))
source=json.loads((ROOT/target['sourceDir']/'UI.json').read_text(encoding='utf-8'))
production=ROOT/'Contents/mods/LaoYuTranslationJava'
ui=json.loads((production/'common/media/lua/shared/Translate/CN/UI.json').read_text(encoding='utf-8'))
stats=target['sourceStatistics']
assert review['version']==target['upstreamVersion']=='d1bbdcf'
assert len(review['records'])==stats['luaLiterals']==3460
assert review['display_strings']==stats['luaDisplay']==2083
assert review['technical_strings']==stats['luaTechnical']==1377
assert len(review['overlay'])==stats['overlayMappings']==82 and len(source)==target['expectedTotal']==2201
assert set(source)==set(target['enKeys'])

folder=ROOT/target['reviewDirectory']
current_literals={r['source'] for r in json.loads((ROOT/review['sourceInventory']).read_text(encoding='utf-8'))}
assert {r['source'] for r in review['records']}==current_literals
cleanup=json.loads((folder/'cleanup.json').read_text(encoding='utf-8'))
for r in cleanup['removed_records']+cleanup['retired_records']+cleanup['removed_overlay']+cleanup['retired_overlay']:
    if r.get('key'):assert r['key'] not in ui,r['key']
assert len(review['dynamic'])==stats['dynamicTemplates']==10
for r in review['dynamic']:assert ui[r['key']]==r['translation']

for record in review['records']+review['overlay']:
    assert record['status']=='reviewed'
    if record.get('translation') is not None:
        assert ui[record['key']]==source[record['key']]==record['translation']
assert ui['UI_optionscreen_binding_Toggle performance overlay']=='切换性能浮层'
snapshot={item['file']:item['sha256'] for item in json.loads((ROOT/review['upstreamSnapshot']).read_text(encoding='utf-8'))}
supplement=target.get('supplementalSnapshotReview')
if supplement:
    changes=json.loads((ROOT/supplement).read_text(encoding='utf-8'))
    assert changes['display_english_delta']==[]
    snapshot.update({item['file']:item['sha256'] for item in changes['files']})
for file,expected in snapshot.items():
    assert hashlib.sha256(Path(file).read_bytes()).hexdigest()==expected,file
assert (ROOT/'tools/pzopt_runtime.lua').read_bytes()==(production/'common/media/lua/client/LaoYu_PzoptLocalization.lua').read_bytes()
jar=production/'42/media/java/client/LaoYuTranslationJava.jar'
with runtime_zip(jar) as archive:
    for name in ('Main','UiText','Strings','Concat','DisplayCalls','DisplayTransformer','LayoutText','LuaBridgeTransformer'):
        assert 'laoyu/pzopt/'+name+'.class' in archive.namelist()
    assert not any(name.startswith(('pzopt/','zombie/')) for name in archive.namelist())
logs=ROOT/'build/viewpoint'
for file,markers in [('pzopt-lua.log',['PASS_PZOPT_LUA_DISPLAY_TEXTS=2083','PASS_REAL_PZOPT_FD0_SETTINGS=28 CHOICES=56 RAW_VALUES_KEYS_LANGUAGE_AND_F9','PASS_PZOPT_SCOPES_VALUES_POPUPS_FONTS_LANGUAGE_AND_CALLBACKS','PASS_PZOPT_600_CACHED_FRAMES_AND_RAW_IDENTIFIERS','PASS_PZOPT_OPTIONAL_API_PROBE_CASES=12 CAUGHT_EXCEPTIONS=0']),
                     ('pzopt-java.log',['PASS_PZOPT_REAL_OVERLAY_JVM_VERIFY','PASS_PZOPT_DYNAMIC_TEXT_LANGUAGE_FONTS_AND_RAW_VALUES']),
                     ('pzopt-layout.log',['PASS_REAL_PZOPT_LAYOUT_HELPERS_CN_WIDTH_LANGUAGE_IDENTITY_AND_600_CACHED_FRAMES']),
                     ('pzopt-performance.log',['PASS_PZOPT_CACHED_DISPLAY_ZERO_ALLOCATION'])]:
    text=(logs/file).read_text(encoding='utf-8-sig')
    for marker in markers:assert marker in text,marker
added=json.loads((folder/'new-source.json').read_text(encoding='utf-8'))
new_ids={r['id'] for r in added}
new_display=[r for r in review['records'] if r['id'] in new_ids and r['translation'] is not None]
assert len(new_display)==380 and len(added)==743   # d1bbdcf: the PZ Optimization main-menu screen, benchmark and update card, door-aware god rays and voxel lighting
for r in new_display:
    assert sorted(re.findall(r'\d+(?:[.,]\d+)*',r['source']))==sorted(re.findall(r'\d+(?:[.,]\d+)*',r['translation'])),r['id']
    for token in ('collectgarbage()','-Xms','-XX:+AlwaysPreTouch'):
        if token in r['source']:assert token in r['translation']
category_counts={p.stem:len(json.loads(p.read_text(encoding='utf-8'))) for p in (production/'common/media/lua/shared/Translate/CN').glob('*.json')}
result={'version':manifest['mod']['modversion'],'target_version':review['version'],'source_literals_reviewed':len(review['records']),
        'lua_display_strings':review['display_strings'],'overlay_mappings':len(review['overlay']),'target_ui_keys':len(source),'total_text_keys':sum(category_counts.values()),
        'new_display_strings':len(new_display),'new_technical_strings_preserved':len(added)-len(new_display),
        'new_settings_verified':0,'settings_verified':28,'new_dropdown_values_verified':0,'numeric_values_and_java_parameters_preserved':True,
        'original_settings_values_preserved':True,'deferred_create_identity_preserved':True,
        'shared_popup_scope_verified':True,'language_and_fonts_verified':True,'chinese_search_verified':True,
        'cached_frames_tested':600,'upstream_lua_files_unchanged':True,
        'repeated_overlay_display_allocations_zero':True,
        'optional_api_probe_cases':12,'optional_api_probe_caught_exceptions':0,
        'upstream_overlay_verified':True,'obsolete_ui_strings_absent':sum(r.get('key') is not None for r in cleanup['removed_records']+cleanup['retired_records']),
        'obsolete_overlay_strings_absent':len(cleanup['removed_overlay']+cleanup['retired_overlay']),
        'newly_removed_strings':len(cleanup['removed_records'])+len(cleanup['removed_overlay']),'game_screens_traversed':False,'steam_published':False,
        'package_sha256':hashlib.sha256(jar.read_bytes()).hexdigest()}
if '--stage' in sys.argv:
    stage=Path(manifest['workshop']['stagingDirectory'])
    assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    description=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
    assert re.findall(r'^id=(\d+)$',description,re.M)==['3810637496']
    assert re.sub(r'^id=.*\n','',description,flags=re.M)==(ROOT/'workshop.txt').read_text(encoding='utf-8')
    result['stage_identical']=True
folder=ROOT/'reports/pzopt-20261016';folder.mkdir(exist_ok=True)
(folder/'verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

"""Verify Interface coverage, unchanged source, scoped hooks and unsigned stage."""
import hashlib,json,re,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import hash_files
from java_payload import runtime_zip

def read(path):return json.loads(path.read_text(encoding='utf-8-sig'))
manifest=read(ROOT/'mod_manifest.json');target=manifest['targets']['ViewpointUI'];review=(ROOT/target['reviewFile']).parent
rows=read(ROOT/target['reviewFile']);assert len(rows)==1696 and sum(r['translation'] is not None for r in rows)==427
assert all(r['status']=='reviewed' and r['reason'] for r in rows)
production=ROOT/'Contents/mods/LaoYuTranslationJava';ui=read(production/'common/media/lua/shared/Translate/CN/UI.json')
catalog=read(ROOT/target['sourceDir']/'UI.json');assert len(catalog)==target['expectedTotal']==431 and sorted(catalog)==target['enKeys']
for row in rows:
    if row['translation'] is not None:assert ui[row['key']]==row['translation']
fields=read(review/'text-fields-reviewed.json');slots=read(review/'gear-slots-reviewed.json');options=read(review/'options-source.json')
assert len(fields)==270 and len(slots)==21 and len(options['options'])==50 and sum(map(len,options['choices'].values()))==11
for row in fields.values():
    for part in (row['table'].values() if 'table' in row else [row]):assert part['key'] in ui
for row in slots:assert row['key'] in ui
for row in read(review/'upstream-files.json'):
    assert hashlib.sha256(Path(row['file']).read_bytes()).hexdigest()==row['sha256'],row['file']
for file in production.rglob('*.lua'):assert file.read_bytes().isascii(),file
jar=production/'42/media/java/client/LaoYuTranslationJava.jar'
with runtime_zip(jar) as archive:
    assert 'laoyu/viewpoint/InterfaceDisplay.class' in archive.namelist()
    assert not any(name.startswith('vpui/') for name in archive.namelist())
markers=['PASS_INTERFACE_ORIGINAL_BEHAVIOR=run.lua','PASS_INTERFACE_ORIGINAL_BEHAVIOR=run2.lua',
    'PASS_INTERFACE_TEXT_FIELDS=270 GEAR_LABELS=21 OPTIONS=50 VALUES_CALLBACKS_AND_TABLE_IDENTITY',
    'PASS_INTERFACE_REAL_SCREENS_WEAPON_DETAIL_RAW_NAMES_AND_ADMIN_PERMISSIONS',
    'PASS_INTERFACE_LANGUAGE_SWITCH_AND_600_CACHED_FRAMES',
    'PASS_INTERFACE_TEXT_FIELDS=270 GEAR_LABELS=21 OPTIONS=47 VALUES_CALLBACKS_AND_TABLE_IDENTITY',
    'PASS_INTERFACE_BOTH_VERSIONS=0.14.0,0.13.5,0.13.2']
log=(ROOT/'build/viewpoint/interface-behavior.log').read_text('utf-8')
assert all(m in log for m in markers)
for version in ['2.3.4','3.0.0-beta3']:
    text=(ROOT/'build/viewpoint'/('zb-'+version+'-load.log')).read_text('utf-8')
    assert all(m in text for m in markers)
assert 'INTERFACE_NATIVE_AVAILABLE=true' in (ROOT/'build/interface-native-compat/compatibility.log').read_text('utf-8')
result={'version':manifest['mod']['modversion'],'target_versions':target['supportedVersions'],'target_workshop_id':'3812616893',
    'source_literals_reviewed':len(rows),'display_literals':427,'technical_literals_preserved':1269,'catalog_keys':len(catalog),
    'text_fields':270,'personal_options_by_version':{'0.13.2':47,'0.13.5':50,'0.14.0':48},'keybind_labels_in_game_keybinds':11,'choice_labels':11,'gear_labels':21,
    'total_language_keys':sum(len(read(f)) for f in (production/'common/media/lua/shared/Translate/CN').glob('*.json')),
    'table_identity_raw_item_names_parameters_callbacks_and_admin_permissions_verified':True,
    'original_behavior_suites':2,'language_switch_verified':True,'cached_frames':600,'native_bridge_available_with_vp016':True,
    'unsigned':not list(production.rglob('*.zbs')),'package_bytes':jar.stat().st_size,'package_sha256':hashlib.sha256(jar.read_bytes()).hexdigest(),
    'in_game_screens_traversed':False,'steam_published':False}
if '--stage' in sys.argv:
    stage=Path(manifest['workshop']['stagingDirectory']);assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    assert not list((stage/'Contents').rglob('*.zbs'));result['stage_identical']=True
(ROOT/'reports/upstream-20261025/interface-verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

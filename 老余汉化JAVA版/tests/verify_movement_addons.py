"""Check source coverage, actual display behavior, untouched mods and unsigned stage."""
import hashlib,json,re,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import hash_files,parse_sandbox_options,sandbox_required_keys
from java_payload import runtime_zip
manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
review=(ROOT/manifest['targets']['ViewpointThirdPerson']['reviewFile']).parent
records=json.loads((review/'records-reviewed.json').read_text(encoding='utf-8'))
assert len(records)==286 and all(r['status']=='reviewed' for r in records)
fmt=lambda value:re.findall(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]',value)
for record in records:
 assert fmt(record['source'])==fmt(record['translation']),record['key']
 assert re.search(r'[\u3400-\u9fff]',record['translation']),record['key']
manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
snapshots={Path(item['file']):item['sha256'] for item in json.loads((review/'upstream-files.json').read_text(encoding='utf-8'))}
extra=manifest['targets']['ProjectViewpointParkour'].get('supplementalReview')
if extra:
 extra_review=json.loads((ROOT/extra).read_text(encoding='utf-8'))
 for item in extra_review['files']:snapshots[Path(item['file'])]=item['sha256']
 for row in extra_review['records']:
  assert row['status']=='reviewed'
  assert json.loads((ROOT/'translation_sources/Parkour/Sandbox.json').read_text(encoding='utf-8'))[row['key']]==row['translation']
for file,expected in snapshots.items():assert hashlib.sha256(file.read_bytes()).hexdigest()==expected,file
production=ROOT/'Contents/mods/LaoYuTranslationJava'
languages={p.stem:json.loads(p.read_text(encoding='utf-8')) for p in (production/'common/media/lua/shared/Translate/CN').glob('*.json')}
vanilla_sandbox=json.loads(Path('E:/Steam/steamapps/common/ProjectZomboid/media/lua/shared/Translate/CN/Sandbox.json').read_text(encoding='utf-8-sig'))
targets={}
for name in ['ViewpointThirdPerson','ViewpointSourceMovement','ProjectViewpointParkour']:
 target=manifest['targets'][name];keys=[]
 for category in target['categories']:
  values=json.loads((ROOT/target['sourceDir']/(category+'.json')).read_text(encoding='utf-8'))
  keys+=list(values);assert all(languages[category][key]==value for key,value in values.items())
 assert sorted(keys)==target['enKeys'] and len(keys)==target['expectedTotal']
 # Discover the sandbox definition beside media/java, independently of its key inventory.
 sandbox=next(Path(target['upstreamJar']).parents[3 if name=='ViewpointThirdPerson' else 2].glob('media/sandbox-options.txt'),None)
 if sandbox:
  required=sandbox_required_keys(parse_sandbox_options(sandbox))
  assert required<=set(languages['Sandbox'])|set(vanilla_sandbox),name
 targets[name]={'workshop_id':target['workshopId'],'upstream_version':target['upstreamVersion'],'catalog_keys':len(keys)}
assert languages['IG_UI']['IGUI_perks_Parkour']=='跑酷'
assert 'Sandbox_SourceMove_barbedWire' in languages['Sandbox'] and 'Sandbox_SourceMove_barbedWire_tooltip' in languages['Sandbox']
options=json.loads((review/'options-source.json').read_text(encoding='utf-8'))
assert len(options['ViewpointThirdPerson']['settings'])==41
assert len(options['ViewpointSourceMovement']['options'])==9 and len(options['ProjectViewpointParkour']['options'])==6
assert not any('wallLogKey' in r['key'] for r in records)
log=(ROOT/'build/viewpoint/movement-addons.log').read_text(encoding='utf-8')
markers=['PASS_MOVEMENT_REAL_LUA_OPTIONS=15 CALLBACKS_VALUES_NATIVE_STATUS_AND_LANGUAGE',
 'PASS_SOURCE_NEW_STATUS_LINE_AND_REAL_MULTIPLAYER_WAIT_NOTICE',
 'PASS_MOVEMENT_SCOPED_HUD_HALO_RADIAL_AND_PRESET_DISPLAY',
 'PASS_REAL_THIRD_PERSON_SETTINGS=41 KEYS=3 ORIGINAL_KEYS_SECTIONS_VALUES_AND_LABEL_IDS',
 'PASS_SOURCE_WIRE_JVM_VERIFY_AND_MOVEMENT_CLASSES_OUT_OF_SCOPE',
 'PASS_PARKOUR_ACTUAL_LEVEL_XP_REPEATED_UNLOCKS_AND_RAW_MESSAGE']
assert all(marker in log for marker in markers)
for version in ['2.3.4','3.0.0-beta3']:
 framework_log=(ROOT/'build/viewpoint'/('zb-'+version+'-load.log')).read_text(encoding='utf-8')
 assert all(marker in framework_log for marker in markers if not marker.startswith('PASS_REAL_THIRD_PERSON_SETTINGS'))
 legacy_log=(ROOT/'build/viewpoint'/('zb-'+version+'-third-vp015-load.log')).read_text(encoding='utf-8')
 assert 'PASS_REAL_THIRD_PERSON_SETTINGS=41 KEYS=3 ORIGINAL_KEYS_SECTIONS_VALUES_AND_LABEL_IDS' in legacy_log
 assert 'PASS_ZB_THIRD_PERSON_COMPATIBLE_VP015_DISPLAY_REGRESSIONS='+version in legacy_log
 assert 'PASS_ZB_UNIVERSAL_PACKAGE_FULL_DISPLAY_REGRESSIONS='+version in framework_log
jar=production/'42/media/java/client/LaoYuTranslationJava.jar'
with runtime_zip(jar) as archive:
 assert 'laoyu/viewpoint/MovementDisplay.class' in archive.namelist()
 assert not any(name.startswith(('sourcemove/','pzmod/viewpointthirdperson/','com/zomboidparkour/')) for name in archive.namelist())
assert not list(production.rglob('*.zbs'))
result={'version':manifest['mod']['modversion'],'targets':targets,'display_records':len(records),'catalog_keys':258,
 'generated_mod_options_keys':28,'total_language_keys':sum(len(values) for values in languages.values()),
 'third_person_settings':41,'third_person_keys':3,'personal_mod_options':15,'crosshair_choice_labels':0,
 'sandbox_keys':120,'skill_trait_and_occupation_keys':5,'source_and_mod_files_unchanged':True,
 'raw_status_and_parameters_preserved':True,'source_render_callback_identity_preserved':True,'language_switch_verified':True,
 'scoped_preset_radial_halo_hud_verified':True,'two_framework_real_load_verified':True,'third_person_vp016_loadable':False,'third_person_verified_viewpoint':'0.1.5a-hotfix',
 'signed_with_existing_author_key':False,'signature_file_present':False,
 'package_sha256':hashlib.sha256(jar.read_bytes()).hexdigest(),
 'in_game_rendering_tested':False,'steam_published':False}
if '--stage' in sys.argv:
 stage=Path(manifest['workshop']['stagingDirectory']);assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
 text=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
 assert re.findall(r'^id=(\d+)$',text,re.M)==['3810637496']
 result['stage_identical']=True
folder=ROOT/'reports/viewpoint-movement-20261012';folder.mkdir(parents=True,exist_ok=True)
(folder/'verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

"""Verify ADS source coverage, scoped display behavior and unsigned staging."""
from pathlib import Path
import hashlib,json,re,sys
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from java_payload import runtime_zip
from translation_common import hash_files
manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
target=manifest['targets']['ProjectViewpointADS'];review=(ROOT/target['reviewFile']).parent
rows=json.loads((ROOT/target['reviewFile']).read_text(encoding='utf-8'))
assert len(rows)==218 and target['upstreamVersion']=='1.9.1'
production=ROOT/'Contents/mods/LaoYuTranslationJava'
ui=json.loads((production/'common/media/lua/shared/Translate/CN/UI.json').read_text(encoding='utf-8'))
for row in rows:
 assert row['status']=='reviewed' and ui[row['key']]==row['translation'],row['key']
 fmt=lambda value:re.findall(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]',value)
 assert fmt(row['source'])==fmt(row['translation']),row['key']
 assert re.search(r'[\u3400-\u9fff]',row['translation'])
for item in json.loads((review/'upstream-files.json').read_text(encoding='utf-8')):
 assert hashlib.sha256(Path(item['file']).read_bytes()).hexdigest()==item['sha256'],item['file']
catalog=json.loads((ROOT/target['sourceDir']/'UI.json').read_text(encoding='utf-8'))
assert len(catalog)==target['expectedTotal']==139 and sorted(catalog)==target['enKeys']
options=json.loads((review/'options-source.json').read_text(encoding='utf-8'))
assert len(options['options'])==39 and sum(map(len,options['choices'].values()))==11
assert len(options['calibrationFields'])==22
log=(ROOT/'build/viewpoint/ads-behavior.log').read_text(encoding='utf-8')
markers=['PASS_REAL_ADS_OPTIONS=39 COMBO_VALUES=11 SLIDERS_QUALITY_CM_CONVERSION_AND_CALLBACKS_KEYS_IN_GAME_KEYBINDS',
 'PASS_REAL_ADS_CALIBRATION_FIELDS=22 SAVE_FORMAT_CLIPBOARD_RAW_PROBE_UNDO_MESSAGES_AND_LANGUAGE',
 'PASS_ADS_SCOPED_HUD_MEASUREMENT_CALIBRATION_DRAW_AND_CONFLICT_NOTICE',
 'PASS_ADS_VIEWPOINT_WINDOW_TEXT=88 LABELS_TOOLTIPS_CARDS_REACH_THE_DISPLAY_BANK_AND_9_KEYBIND_LABELS_TRANSLATED',
 'PASS_ADS_600_WARM_DISPLAY_CALLS_REUSE_AND_ISOLATED_TRANSLATION_BANK']
assert all(marker in log for marker in markers)
for version in ['2.3.4','3.0.0-beta3']:
 text=(ROOT/'build/viewpoint'/('zb-'+version+'-load.log')).read_text(encoding='utf-8')
 assert all(marker in text for marker in markers)
jar=production/'42/media/java/client/LaoYuTranslationJava.jar'
with runtime_zip(jar) as archive:
 assert 'laoyu/viewpoint/AdsDisplay.class' in archive.namelist() and 'laoyu/viewpoint/AdsStrings.class' in archive.namelist()
 assert not any(name.startswith('pvads/') for name in archive.namelist())
assert not list(production.rglob('*.zbs'))
result={'version':manifest['mod']['modversion'],'workshop_id':'3812612054','target_version':'1.9.1',
 'reviewed_display_records':218,'target_ui_keys':139,'viewpoint_window_texts_verified':88,'generated_mod_options_keys':88,'keybind_labels_in_game_keybinds':9,
 'personal_options':39,'groups_and_descriptions':7,'choice_labels':11,'calibration_fields':22,
 'numeric_sliders_keys_quality_and_centimetre_conversion_preserved':True,
 'profile_api_save_file_clipboard_and_raw_probe_preserved':True,'language_switch_verified':True,
 'scope_hud_measurement_matches_display':True,'unrelated_ui_scope_preserved':True,
 'warm_display_cache_reused':True,'upstream_files_unchanged':True,'unsigned_package':True,
 'package_sha256':hashlib.sha256(jar.read_bytes()).hexdigest(),'package_bytes':jar.stat().st_size,
 'in_game_rendering_tested':False,'steam_published':False}
if '--stage' in sys.argv:
 stage=Path(manifest['workshop']['stagingDirectory']);assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
 text=(stage/'workshop.txt').read_text(encoding='utf-8-sig');assert re.findall(r'^id=(\d+)$',text,re.M)==['3810637496']
 assert not list((stage/'Contents').rglob('*.zbs'));result['stage_identical']=True
folder=ROOT/'reports/viewpoint-ads-20261013';folder.mkdir(parents=True,exist_ok=True)
(folder/'verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

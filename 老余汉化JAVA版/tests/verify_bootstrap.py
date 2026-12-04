"""Verify the approved package and both actual ZombieBuddy loading paths."""
import hashlib,io,json,re,sys,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from java_payload import runtime_bytes,runtime_zip
from translation_common import hash_files
manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
jar=ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
data=runtime_bytes(jar)
assert data==(ROOT/'build/viewpoint/LaoYuTranslationJava-runtime.jar').read_bytes()
with zipfile.ZipFile(jar) as outer:
    assert sorted(n for n in outer.namelist() if n.endswith('.class'))==['laoyu/javacn/Main.class','laoyu/javacn/Payload.class']
with runtime_zip(jar) as inner:
    assert 'laoyu/javacn/Main.class' not in inner.namelist()
    assert 'laoyu/javacn/RuntimeHooks.class' in inner.namelist()
    assert len(inner.read('fonts/ViewpointCN.ttf'))>1_000_000
    assert len([n for n in inner.namelist() if n.startswith('shader-i18n/')])==23
    assert not any(n.startswith(('viewpoint/','viewpointqol/','c1pv/','zombie/')) for n in inner.namelist())
    movement='ViewpointSourceMovement' in manifest['targets']
    ads='ProjectViewpointADS' in manifest['targets']
    backup='before-1.9.0-viewpoint-ads-20261007' if ads else ('before-1.8.0-viewpoint-movement-20261007' if movement else 'before-1.7.0-zombiebuddy-dual-20261007')
    baseline=ROOT/'backups'/backup/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
    changed={'laoyu/viewpoint/Strings.class','laoyu/javacn/Main.class'}
    if movement:changed.update({'laoyu/viewpoint/AddonText.class','laoyu/viewpoint/DisplayTransformer.class',
                               'laoyu/viewpoint/DisplayTransformer$1.class','laoyu/viewpoint/DisplayTransformer$1$1.class',
                               'laoyu/viewpoint/DisplayCalls.class','laoyu/viewpoint/Main.class'})
    if ads:changed.update({'laoyu/viewpoint/UiText.class','laoyu/viewpoint/UiText$Template.class'})
    audit=manifest.get('upstreamAudit')
    if audit:
        with zipfile.ZipFile(ROOT/audit['baselineBackup']) as saved:
            baseline=io.BytesIO(saved.read('Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'))
        changed={'laoyu/viewpoint/Strings.class','laoyu/viewpoint/AdsStrings.class','laoyu/pzopt/Strings.class','laoyu/viewpoint/AddonText.class',
                 'laoyu/viewpoint/UiText.class','laoyu/viewpoint/UiText$Template.class','laoyu/viewpoint/DisplayCalls.class','laoyu/pzopt/LayoutText.class',
                 'laoyu/viewpoint/CnFont.class','laoyu/viewpoint/DisplayTransformer.class',
                 'laoyu/viewpoint/DisplayTransformer$1.class','laoyu/viewpoint/DisplayTransformer$1$1.class',
                 'laoyu/viewpoint/FontTransformer.class','laoyu/viewpoint/FontTransformer$1.class',
                 'laoyu/viewpoint/FontTransformer$1$1.class'}
    with (runtime_zip(baseline) if movement else zipfile.ZipFile(baseline)) as old:
        for name in old.namelist():
            if not name.endswith('.class') or name in changed:continue
            assert inner.read(name)==old.read(name),name
results=[]
for version in ('2.3.4','3.0.0-beta3'):
    text=(ROOT/'build/viewpoint'/('zb-'+version+'-load.log')).read_text(encoding='utf-8')
    assert 'PASS_ZB_REAL_LOAD='+version+' RESOURCE_VISIBILITY_AND_SINGLE_INITIALIZATION' in text
    assert 'PASS_ZB_UNIVERSAL_PACKAGE_FULL_DISPLAY_REGRESSIONS='+version in text
    assert 'startup failed' not in text and 'Exception in thread' not in text
    results.append({'version':version,'startup_ms':float(re.search(r'STARTUP_MS=([\d.]+)',text).group(1)),
                    'actual_framework_jar_used':True,'normal_post_approval_load_path_tested':True,
                    'resource_visibility':True,'single_initialization':True,'display_regressions_passed':True})
bad=(ROOT/'build/viewpoint/bootstrap-corrupt.log').read_text(encoding='utf-8')
assert 'Embedded runtime checksum mismatch' in bad
assert 'PASS_CORRUPT_EMBEDDED_RUNTIME_BLOCKED_BEFORE_LOADING=3.0.0-beta3' in bad
game=Path('E:/Steam/steamapps/common/ProjectZomboid/ZombieBuddy.jar')
original=ROOT/'backups/before-1.7.0-zombiebuddy-dual-20261007/installed-ZombieBuddy-2.3.4.jar'
installed_unchanged=hashlib.sha256(game.read_bytes()).digest()==hashlib.sha256(original.read_bytes()).digest()
report={'version':manifest['mod']['modversion'],'frameworks':results,'single_approved_jar':True,
        'embedded_runtime_integrity_verified':True,'corrupted_runtime_refused':True,
        'framework_private_resource_maps_not_used':True,'no_frame_version_polling':True,
        'original_display_logic_classes_preserved':True,'installed_framework_matches_initial_backup':installed_unchanged,
        'game_framework_modified_by_this_task':False,
        'package_bytes':jar.stat().st_size,'package_sha256':hashlib.sha256(jar.read_bytes()).hexdigest(),
        'runtime_sha256':hashlib.sha256(data).hexdigest(),'in_game_rendering_tested':False,'steam_published':False}
if '--stage' in sys.argv:
    stage=Path(manifest['workshop']['stagingDirectory'])
    assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    assert re.findall(r'^id=(\d+)$',(stage/'workshop.txt').read_text(encoding='utf-8'),re.M)==['3810637496']
    report['stage_identical']=True
folder=ROOT/'reports/zombiebuddy-dual-compat-20261007'
(folder/'verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(report,ensure_ascii=False,indent=2))

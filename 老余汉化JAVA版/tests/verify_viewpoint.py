"""Check Viewpoint review, all built-in shader text, package, and optional stage."""
import collections,hashlib,json,re,sys,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from viewpoint_classfile import references
from translation_common import hash_files
from java_payload import runtime_zip

manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
jar=ROOT/manifest['upstreamAudit']['snapshot']/'3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'
review=json.loads((ROOT/manifest['targets']['Viewpoint']['reviewFile']).read_text(encoding='utf-8'))
source=json.loads((ROOT/'translation_sources/Viewpoint/UI.json').read_text(encoding='utf-8'))
production=ROOT/'Contents/mods/LaoYuTranslationJava'
prod=json.loads((production/'common/media/lua/shared/Translate/CN/UI.json').read_text(encoding='utf-8'))
texts={r['source']:r['translation'] for r in review['records']}
assert len(texts)==len(review['records'])
fmt=lambda s:re.findall(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]',s)
for record in review['records']:
    assert record['status']=='reviewed'
    assert source[record['key']]==prod[record['key']]==record['translation']
    assert fmt(record['source'])==fmt(record['translation']),record['source']
    assert re.search('[\u3400-\u9fff]',record['translation']) or re.fullmatch(r'\d+%（SSAA \d+x）',record['translation']) or not re.search('[A-Za-z]',
        re.sub(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]','',record['translation'])),record['source']
target=manifest['targets']['Viewpoint']
# 0.1.7 ships its own IG_UI keys; their Chinese lives beside the display texts
native=json.loads((ROOT/'translation_sources/Viewpoint/IG_UI.json').read_text(encoding='utf-8'))
prod_native=json.loads((production/'common/media/lua/shared/Translate/CN/IG_UI.json').read_text(encoding='utf-8'))
assert all(prod_native[k]==v for k,v in native.items()) and {r['key']:r['translation'] for r in review['nativeIgUi']}==native
assert target['expectedTotal']==len(source)+len(native) and set(target['enKeys'])==set(source)|set(native)
assert target['loadModAfterTarget'] and 'Viewpoint' in manifest['mod']['loadModAfter']
assert 'javaPkgName=laoyu.javacn' in (production/'42/mod.info').read_text(encoding='utf-8')
assert 'javaPkgName=' not in (production/'common/mod.info').read_text(encoding='utf-8')
properties=0
with zipfile.ZipFile(jar) as z:
    for name in z.namelist():
        if not name.endswith('pack.properties'):continue
        data=re.sub(r'\\\r?\n[ \t]*','',z.read(name).decode('utf-8'))
        for line in data.splitlines():
            if '=' not in line or line.lstrip().startswith('#'):continue
            key,value=line.split('=',1);value=value.strip().replace(r'\n','\n').replace(r'\t','\t')
            if key in ('name','description') or key.endswith(('.label','.tooltip')):
                if not value or value=='Viewpoint':continue
                assert value in texts,(name,key,value)
                properties+=1
            elif key.endswith('.values'):
                for word in value.split():
                    if re.search('[A-Za-z]',word):
                        shown=re.search(r'^'+re.escape(key[:-7]+'.value.'+word)+r'=(.*)$',data,re.M)
                        value_label=shown.group(1).strip() if shown else word
                        assert value_label in texts or value_label=='XeSS' or re.fullmatch(r'[A-Z0-9+/ %]+',value_label),(name,key,value_label)
package=production/'42/media/java/client/LaoYuTranslationJava.jar'
with runtime_zip(package) as z:
    for required in ['laoyu/javacn/RuntimeHooks.class','laoyu/viewpoint/Main.class','laoyu/viewpoint/DisplayTransformer.class',
                     'laoyu/viewpoint/DisplayCalls.class','fonts/ViewpointCN.ttf',
                     'laoyu/viewpoint/TranslationCache.class',
                     'laoyu/viewpoint/FontTransformer.class','laoyu/viewpoint/NativeGlyphRanges.class',
                     'META-INF/ASM-LICENSE.txt','META-INF/OFL-NotoSansSC.txt']:
        assert required in z.namelist(),required
    assert not any(n.startswith(('viewpoint/','org/objectweb/asm/')) for n in z.namelist())
report={'version':manifest['mod']['modversion'],'target_version':review['version'],
        'java_text_mappings':len(texts),'standard_ui_keys':len(source),
        'keybinds':len(review['keybinds']),'builtin_shader_property_occurrences':properties,
        'target_sha256':hashlib.sha256(jar.read_bytes()).hexdigest(),
        'package_sha256':hashlib.sha256(package.read_bytes()).hexdigest(),
        'game_screens_traversed':False,'steam_published':False}
java_log=(ROOT/'build/viewpoint/java-behavior.log').read_text(encoding='utf-8-sig')
lua_log=(ROOT/'build/viewpoint/lua-behavior.log').read_text(encoding='utf-8-sig')
native_log=(ROOT/'build/viewpoint/native-translations.log').read_text(encoding='utf-8-sig')
for token in ['PASS_LANGUAGE_IDS_VALUES_DYNAMIC_TOOLTIPS',
              'PASS_REAL_MEMORY_CAP_LABELS=28 IDS_VALUES_ENGLISH_AND_600_CACHED_FRAMES',
              'PASS_NATIVE_IMGUI_CN_GLYPHS']:
    assert token in java_log,token
assert 'PASS_VP016_REAL_FPS_DATA_IDS_CALLBACKS_LANGUAGE_AND_600_CACHED_FRAMES' in lua_log
native_total=sum(len(json.loads(p.read_text(encoding='utf-8'))) for p in (production/'common/media/lua/shared/Translate/CN').glob('*.json'))
assert 'PASS_NATIVE_TRANSLATIONS='+str(native_total) in native_log
classes=int(re.search(r'PASS_REAL_VIEWPOINT_JVM_VERIFY=(\d+)',java_log)[1])
assert classes>=11
key_log=(ROOT/'build/viewpoint/keybind-behavior.log').read_text(encoding='utf-8-sig')
assert 'PASS_UPSTREAM_KEYS_CAPTURE_APPLY_AND_LANGUAGE' in key_log
assert 'PASS_KEYS_UNCHANGED_FRAMES_AND_REBUILT_CONTROLS' in key_log
assert 'PASS_VP016_PAD_DIALOG_PROMPTS_RADIAL_OPTIONS_RAW_APIS_AND_LANGUAGE' in lua_log
font_log=(ROOT/'build/viewpoint/font-reuse.log').read_text(encoding='utf-8-sig')
assert 'PASS_NATIVE_FONT_PREPARE_CONTEXT_PRESERVATION_AND_REUSE' in font_log
for variant in ['font-compatibility','font-compatibility-preloaded']:
    compat_log=(ROOT/'build/viewpoint'/(variant+'.log')).read_text(encoding='utf-8')
    for token in ['PASS_FONT_BINDING_JVM_VERIFY_AND_8_RANGE_OVERLOADS',
                  'PASS_EXTENSION_BEFORE_CN_CONTEXT_INSTALLATION',
                  'PASS_PREVIOUS_FRAME_CONTEXT_SNAPSHOT_AND_RESTORATION',
                  'PASS_REAL_DISTANT_HORIZON_GC_REBUILD_CYCLES=6 GLYPHS=',
                  'PASS_EXTENSION_FONTS_RANGE_CONFIG_SIZE_AND_CUSTOM_GLYPHS',
                  'PASS_FONT_CONFIG_PREPARED_BEFORE_VIEWPOINT_CONTEXT',
                  'PASS_FONT_ATLAS_REPLACEMENT_AND_CLEAR_REBUILD',
                  'PASS_FONT_WARM_FRAMES_NO_REBUILD_OR_ALLOCATION',
                  'PASS_FONT_CONTEXT_RECREATION_AND_FOREIGN_SCOPE']:
        assert token in compat_log,token
    compat_meta=json.loads((ROOT/'build/viewpoint'/(variant+'.json')).read_text(encoding='utf-8'))
    assert compat_meta['package_sha256']==hashlib.sha256(package.read_bytes()).hexdigest()
    assert 'failed' not in compat_log.lower() and '[PVDH]' not in compat_log
snapshot=json.loads(((ROOT/manifest['upstreamAudit']['report']).parent/'3809306528/files.json').read_text(encoding='utf-8'))
for item in snapshot:
    assert hashlib.sha256((jar.parents[6]/item['file']).read_bytes()).hexdigest()==item['sha256']
report.update(font_glyphs_native_verified=True,jvm_verification_display_classes=classes,lua_behavior_verified=True,
              native_translation_keys=native_total,target_files_unchanged=True,keybind_behavior_verified=True)
report.update(lua_unchanged_frame_work_eliminated=True,font_context_reuse_verified=True,
              obsolete_translation_cleanup_verified=True,
              distant_horizon_native_font_gc_rebuild_verified=True,
              extension_font_inputs_and_atlas_replacement_verified=True,
              unchanged_font_frames_do_not_rebuild=True,font_foreign_context_scope_verified=True)
if '--stage' in sys.argv:
    stage=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余汉化JAVA版')
    assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    a=(ROOT/'workshop.txt').read_text(encoding='utf-8-sig');b=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
    assert a==re.sub(r'^id=.*\n','',b,flags=re.M)
    assert re.findall(r'^id=(\d+)$',b,re.M)==['3810637496'],'preserve the existing Java workshop ID'
    report['stage_identical']=True
out=ROOT/'reports/viewpoint-20261001';out.mkdir(exist_ok=True)
(out/'verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(report,ensure_ascii=False,indent=2))

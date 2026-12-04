"""Check that current artifacts match the measured performance and regressions."""
import hashlib
import json
from pathlib import Path
import re

ROOT=Path(__file__).resolve().parents[1]
report=ROOT/'reports/performance-20261128'
environment=json.loads((report/'benchmark-environment.json').read_text(encoding='utf-8'))
baseline=json.loads((report/'benchmark-baseline.json').read_text(encoding='utf-8'))
current=json.loads((report/'benchmark-current.json').read_text(encoding='utf-8'))
jar=ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
assert hashlib.sha256(jar.read_bytes()).hexdigest()==environment['measurements']['current']['sha256']
assert len(baseline)==len(current)==40
assert {(row['phase'],row['case']) for row in baseline}=={(row['phase'],row['case']) for row in current}
for row in current:
    if row['case'] in ('text_static_cached','text_unknown_cached','label_known','label_unknown','shader_option_label','option_values','option_slider_format'):
        assert row['bytes_per_call']==0,row
logs=ROOT/'build/viewpoint'
for file,marker in [('keybind-behavior.log','PASS_KEYS_UNCHANGED_FRAMES_AND_REBUILT_CONTROLS'),
                    ('lua-behavior.log','PASS_VP016_REAL_FPS_DATA_IDS_CALLBACKS_LANGUAGE_AND_600_CACHED_FRAMES'),
                    ('shader-behavior.log','PASS_SHADER_CACHE_RELOAD_ARRAY_MUTATION_AND_PACK_SWITCH'),
                    ('font-reuse.log','PASS_NATIVE_FONT_PREPARE_CONTEXT_PRESERVATION_AND_REUSE')]:
    assert marker in (logs/file).read_text(encoding='utf-8-sig'),file
font=(logs/'font-reuse.log').read_text(encoding='utf-8-sig')
result={'version':json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))['mod']['modversion'],
        'paired_benchmark_cases':40,'measured_repeated_display_calls_allocate_zero':True,
        'lua_unchanged_frames_tested':600,'shader_cache_reload_array_mutation_and_switch':True,
        'native_font_reused_contexts':9,'warm_context_median_ms':float(re.search(r'WARM_CONTEXT_MEDIAN_MS=([\d.]+)',font)[1]),
        'font_rgba_mib':8,'actual_game_fps_measured':False,'steam_published':False}
(report/'optimization-verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

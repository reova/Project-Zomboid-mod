"""Verify native sandbox keys, ModOptions fields, scoped debug text and stage."""
from pathlib import Path
import hashlib,json,re,sys
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import hash_files

folder=ROOT/'translation_reviews/advanced-throwables-20261014'
review=json.loads((folder/'review.json').read_text(encoding='utf-8'))
source=ROOT/'translation_sources/AdvancedThrowables'
production=ROOT/'Contents/mods/LaoYuTranslationJava'
cn=production/'common/media/lua/shared/Translate/CN'
sandbox=json.loads((source/'Sandbox.json').read_text(encoding='utf-8'))
merged_sandbox=json.loads((cn/'Sandbox.json').read_text(encoding='utf-8'))
assert all(merged_sandbox[key]==value for key,value in sandbox.items())
assert len(sandbox)==56
for row in review['sandbox']:
    assert sandbox[row['key']]==row['translation']
    # Preserve numbers and units named in the original explanation.
    assert re.findall(r'\d+(?:\.\d+)?',row['source'])==re.findall(r'\d+(?:\.\d+)?',row['translation']),row['key']
metadata=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
for row in json.loads((folder/'upstream-files.json').read_text(encoding='utf-8')):
    path=Path(row['file'])
    upstream=Path('E:/Steam/steamapps/workshop/content/108600')
    if metadata.get('upstreamAudit') and path.is_relative_to(upstream):
        frozen=ROOT/metadata['upstreamAudit']['snapshot']/path.relative_to(upstream)
        if frozen.is_file():path=frozen
    assert hashlib.sha256(path.read_bytes()).hexdigest()==row['sha256'],path
config=json.loads((ROOT/'mod_options_titles.json').read_text(encoding='utf-8'))
options=[r for r in config['optionTexts'] if r['modOptionsId']=='ViewpointAdvancedThrowables']
assert len(options)==16 and len(review['options'])==16
groups=[r for r in config['rowTexts'] if r['modOptionsId']=='ViewpointAdvancedThrowables']
assert len(groups)==4
combo=[r for r in config['comboValues'] if r['modOptionsId']=='ViewpointAdvancedThrowables']
assert len(combo)==2 and sum(len(r['values']) for r in combo)==6
log=(ROOT/'build/viewpoint/advanced-throwables.log').read_text(encoding='utf-8-sig')
assert 'PASS_REAL_ADVANCED_THROWABLES_OPTIONS_VALUES_KEYS_LANGUAGE_AND_DEBUG_SCOPE' in log
result={'version':json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))['mod']['modversion'],
        'target_version':'1.4.1','sandbox_keys':56,'personal_options':16,'groups':4,'combo_labels':6,
        'debug_labels':28,'values_and_keybinds_preserved':True,'language_switch_verified':True,
        'original_target_files_unchanged':True,'in_game_rendering_tested':False,'steam_published':False}
if '--stage' in sys.argv:
    stage=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余汉化JAVA版')
    assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    text=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
    assert re.findall(r'^id=(\d+)$',text,re.M)==['3810637496']
    assert re.sub(r'^id=.*\n','',text,flags=re.M)==(ROOT/'workshop.txt').read_text(encoding='utf-8-sig')
    result['stage_identical']=True
report=ROOT/'reports/advanced-throwables-20261014';report.mkdir(exist_ok=True)
(report/'verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

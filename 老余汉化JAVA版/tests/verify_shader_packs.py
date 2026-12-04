from pathlib import Path
import collections,hashlib,json,re,sys,zipfile

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import hash_files
from java_payload import runtime_zip
manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
review=json.loads((ROOT/manifest['shaderPacks']['reviewFile']).read_text(encoding='utf-8'))
packs=[p for p in review['packs'] if p['supported']]
assert len(packs)==manifest['shaderPacks']['supported']==23 and len(review['packs'])==24
translations=json.loads((ROOT/'translation_work/shader-options/translation.json').read_text(encoding='utf-8'))
assert len(translations)==2467 and len({r['id'] for r in translations})==2467
for row in translations:
    tokens=lambda s:collections.Counter(re.findall(r'§.|\d+(?:\.\d+)?|%\d*\$?[-+0 #]*\d*(?:\.\d+)?[sdf]',s))
    assert tokens(row['source'])==tokens(row['translation']),row['id']
additions=json.loads((ROOT.parent/review['additionReview']).read_text(encoding='utf-8'))
assert len(additions)==245 and sum(r['translation'] is not None for r in additions)==81
for row in additions:
    assert row['status']=='reviewed'
    if row['translation'] is not None:assert tokens(row['source'])==tokens(row['translation']),row['id']
jar=ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
with runtime_zip(jar) as z:
    for pack in packs:
        path='shader-i18n/'+pack['id']+'.properties'
        assert z.read(path)==(ROOT/'translation_sources/ShaderPacks/catalogs'/(pack['id']+'.properties')).read_bytes()
    assert not any(n.endswith(('.fsh','.vsh','.glsl','.zip')) for n in z.namelist())
    assert 'laoyu/viewpoint/ShaderPackText.class' in z.namelist()
log=(ROOT/'build/viewpoint/shader-behavior.log').read_text(encoding='utf-8-sig')
for marker in ['PASS_SHADER_PACKS=23','PASS_SHADER_ORIGINAL_IDS_VALUES_EN_MAP_AND_LANGUAGE_SWITCH','PASS_SHADER_CN_FONT',
               'PASS_SHADER_CACHE_RELOAD_ARRAY_MUTATION_AND_PACK_SWITCH']:
    assert marker in log,marker
source=Path('D:/Download/3D僵毁-MC光影包（丢进存档文件夹）.zip')
pack_archives=ROOT.parent/review['packDirectory']
for pack in packs:
    assert hashlib.sha256((pack_archives/pack['file']).read_bytes()).hexdigest()==pack['sha256'],pack['file']
previous=ROOT/'reports/shader-bundle-20261002/verification.json'
archive_hash=hashlib.sha256(source.read_bytes()).hexdigest() if source.is_file() else (
    json.loads(previous.read_text(encoding='utf-8')).get('source_archive_sha256') if previous.is_file() else None)
out={'version':manifest['mod']['modversion'],
     'supported_packs':len(packs),'added_packs':len(review['added_files']),'excluded_packs':['FakeShades_iterationT'],
     'supplemental_entries':sum(p['supplemental_entries'] for p in packs),
     'visible_options':sum(p['visible_options'] for p in packs),
     'reviewed_texts':len(translations),'per_pack_scope_verified':True,
     'added_reviewed_display_texts':81,'original_source_folder_rechecked':all((Path('D:/Download/viewpoint-shaderpacks')/name).exists() for name in review['added_files']),
     'original_values_and_ids_verified':True,'language_switch_verified':True,
     'cache_reload_array_mutation_pack_switch_verified':True,
     'source_archive_sha256':archive_hash,'source_archive_rechecked':source.is_file(),
     'extracted_pack_archives_verified':True,
     'package_sha256':hashlib.sha256(jar.read_bytes()).hexdigest(),
     'in_game_rendering_tested':False,'steam_update_published':False}
if '--stage' in sys.argv:
    stage=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余汉化JAVA版')
    assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    text=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
    assert re.findall(r'^id=(\d+)$',text,re.M)==['3810637496']
    assert re.sub(r'^id=.*\n','',text,flags=re.M)==(ROOT/'workshop.txt').read_text(encoding='utf-8')
    out['stage_identical']=True
for name in review['added_files']:
    original=Path('D:/Download/viewpoint-shaderpacks')/name
    if original.exists():assert hashlib.sha256(original.read_bytes()).hexdigest()==next(p['sha256'] for p in packs if p['file']==name)
report=ROOT/'reports/shader-bundle-20261006';report.mkdir(exist_ok=True)
(report/'verification.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(out,ensure_ascii=False,indent=2))

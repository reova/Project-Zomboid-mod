"""Assert the ordinary package has no Java registration or Viewpoint payload."""
from pathlib import Path
import importlib.util,json,re,sys

JAVA=Path(__file__).resolve().parents[1]
OLD=JAVA.parent/'老余自用汉化'
sys.path.insert(0,str(JAVA/'tools'))
from translation_common import hash_files

def keys(root):
    result={}
    for path in root.glob('*.json'):
        data=json.loads(path.read_text(encoding='utf-8'))
        assert not set(result)&set(data)
        result.update(data)
    return result

ordinary=OLD/'Contents/mods/老余自用汉化'
standalone=JAVA/'Contents/mods/LaoYuTranslationJava'
oldkeys=keys(ordinary/'common/media/lua/shared/Translate/CN')
newkeys=keys(standalone/'common/media/lua/shared/Translate/CN')
old_manifest=json.loads((OLD/'mod_manifest.json').read_text(encoding='utf-8'))
spec=importlib.util.spec_from_file_location('ordinary_translation_common',OLD/'tools/translation_common.py')
old_common=importlib.util.module_from_spec(spec);spec.loader.exec_module(old_common)
generated=old_common.mod_options_generated_translations(old_common.load_mod_options_titles(OLD),
    old_common.load_mod_options_combo_values(OLD),old_common.load_mod_options_option_texts(OLD),old_common.load_mod_options_row_texts(OLD))
expected_ordinary=sum(target['expectedTotal'] for target in old_manifest['targets'].values())+len(generated)
java_manifest=json.loads((JAVA/'mod_manifest.json').read_text(encoding='utf-8'))
from translation_common import load_mod_options_titles,load_mod_options_combo_values,load_mod_options_option_texts,load_mod_options_row_texts,mod_options_generated_translations
java_generated=mod_options_generated_translations(load_mod_options_titles(JAVA),load_mod_options_combo_values(JAVA),load_mod_options_option_texts(JAVA),load_mod_options_row_texts(JAVA))
expected_java=sum(target['expectedTotal'] for target in java_manifest['targets'].values())+len(java_generated)
assert len(oldkeys)==expected_ordinary and len(newkeys)==expected_java
assert not set(oldkeys)&set(newkeys),'duplicate translations between packages'
assert not list(ordinary.rglob('*.jar')) and not list(ordinary.rglob('*.zbs'))
assert not (ordinary/'common/media/lua/client/LaoYu_ViewpointLocalization.lua').exists()
for file in ordinary.rglob('mod.info'):
    info=file.read_text(encoding='utf-8')
    assert not re.search(r'^(java\w*|ZBVersion\w*)=',info,re.M)
    assert 'Viewpoint' not in info
assert 'Viewpoint' not in json.loads((OLD/'mod_manifest.json').read_text(encoding='utf-8'))['targets']
assert 'optionalJava' not in json.loads((OLD/'mod_manifest.json').read_text(encoding='utf-8'))['mod']
info=(standalone/'42/mod.info').read_text(encoding='utf-8')
assert 'id=LaoYuTranslationJava' in info and 'javaPkgName=laoyu.javacn' in info
assert 'require=\\ZombieBuddy' in info and 'javaPreload=' not in info
assert 'LaoYuJavaModOptionsPatchV1' in (standalone/'common/media/lua/client/LaoYu_JavaModOptionsTitles.lua').read_text(encoding='utf-8')
description=(JAVA/'workshop.txt').read_text(encoding='utf-8')
assert '需要 Java 批准' in description and '当前支持' in description
assert not re.search(r'^id=\d+',description,re.M)
result={'ordinary_version':old_manifest['mod']['modversion'],'ordinary_keys':len(oldkeys),'ordinary_java_payloads':0,
        'java_version':json.loads((JAVA/'mod_manifest.json').read_text(encoding='utf-8'))['mod']['modversion'],
        'java_keys':len(newkeys),'translation_overlap':0,
        'java_mod_id':'LaoYuTranslationJava','java_package':'laoyu.javacn'}
if '--stage' in sys.argv:
    stages=[(JAVA,'老余汉化JAVA版')]
    if '--ordinary-stage' in sys.argv:stages.append((OLD,'老余自用汉化'))
    for root,name in stages:
        stage=Path('C:/Users/WINDOWS/Zomboid/Workshop')/name
        assert hash_files(root/'Contents')==hash_files(stage/'Contents')
    olddesc=(Path('C:/Users/WINDOWS/Zomboid/Workshop/老余自用汉化/workshop.txt')).read_text(encoding='utf-8-sig')
    assert len(re.findall(r'^id=3782030282$',olddesc,re.M))==1
    newdesc=(Path('C:/Users/WINDOWS/Zomboid/Workshop/老余汉化JAVA版/workshop.txt')).read_text(encoding='utf-8-sig')
    assert re.sub(r'^id=.*\n','',newdesc,flags=re.M)==description
    assert re.findall(r'^id=(\d+)$',newdesc,re.M)==['3810637496']
    result['java_stage_contents_identical']=True
    result['ordinary_stage_checked']='--ordinary-stage' in sys.argv
report=JAVA/'reports/split-20261001';report.mkdir(parents=True,exist_ok=True)
(report/'verification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))

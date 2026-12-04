"""Verify the current incremental update, actual sources and optional upload stage."""
from pathlib import Path
import collections,hashlib,re,sys
sys.dont_write_bytecode=True
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/upstream-20261009'
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import load_json,dump_json,hash_files,DEFAULT_WORKSHOP_ROOT
from update_snapshots import gen_en_snapshot

def flatten(path):
    data={}
    for p in path.glob('*.json'):
        values=load_json(p);assert not set(values)&set(data);data.update(values)
    return data

prodroot=ROOT/'Contents/mods/老余自用汉化';prod=flatten(prodroot/'common/media/lua/shared/Translate/CN')
prior=flatten(ROOT/'backups/before-upstream-1.7.2-20261009/Contents/mods/老余自用汉化/common/media/lua/shared/Translate/CN')
assert len(prod)==5493 and len(prior)==5333
assert all(prod.get(k)==v for k,v in prior.items()),'prior translations must be unchanged'
origins=load_json(D/'integrated-origins.json');skipped=load_json(D/'integration-skipped.json');runtime=load_json(D/'runtime-mapping.json')
fmt=lambda value:collections.Counter(re.findall(r'%[1-9]\d*(?!\$)|(?<!%)%(?!%)[-+ #0]*\d*(?:\.\d+)?[sdfiugxX]',value))
for group in ('settings','items','interface'):
    rows=load_json(D/(group+'-source.json'));result=load_json(D/(group+'-result.json'))
    assert {r['key'] for r in rows}==set(result['translations'])|set(result['excluded'])
    assert not set(result['translations'])&set(result['excluded'])
    for r in rows:
        key=r['key']
        if key not in result['translations']:continue
        zh=result['translations'][key]
        assert fmt(r['value'])==fmt(zh),(key,'format')
        assert collections.Counter(re.findall('<[^>]+>',r['value']))==collections.Counter(re.findall('<[^>]+>',zh)),(key,'tags')
        assert key in skipped or prod.get(key)==zh,(key,'production')
maps=load_json(D/'maps.json');uni=maps['B42ModTrans_CN']['CN'];gar=maps['GardeniaTranslate_CN']['CN']
assert not set(prod)&set(uni)
assert set(prod)&set(gar)=={'Base.Chipote','LGUBeer.BeerDispenserBottle'}
assert all(not re.search('[\u3400-\u9fff]',gar[k]['value']) for k in set(prod)&set(gar))
recovered=load_json(D/'recovered-legacy.json')
assert all(prod.get(k)==r['translation'] for k,r in recovered.items())
assert all(row['key'] in prod for row in runtime.values())
java=set(load_json(D/'java-excluded-mods.json'))
assert not {r['modId'] for r in origins.values()}&java
assert not {mid for row in runtime.values() for mid in row['mods']}&java
assert not list(prodroot.rglob('*.jar')) and not list(prodroot.rglob('*.class'))
manifest=load_json(ROOT/'mod_manifest.json');assert manifest['mod']['modversion']=='1.7.2'
assert not manifest['mod']['enforceLoadOrder'] and not manifest['mod']['loadModBefore'] and not manifest['mod']['loadModAfter']
for path in prodroot.rglob('mod.info'):
    assert not re.search(r'^(loadModBefore|loadModAfter|java\w*|ZBVersion\w*)=',path.read_text(encoding='utf-8'),re.M)
refreshed=0
for name,t in manifest['targets'].items():
    if not t.get('enSources'):continue
    assert gen_en_snapshot(DEFAULT_WORKSHOP_ROOT,name,t)['keys']==load_json(ROOT/t['enSnapshot'])['keys'],name
    for key,reason in t.get('excludedEnKeys',{}).items():
        if reason.startswith('本地其它有效中文已覆盖：'):
            mid=reason.split('：',1)[1];assert re.search('[\u3400-\u9fff]',maps[mid]['CN'][key]['value'])
    refreshed+=1
source_hashes={r['file']:hashlib.sha256(Path(r['file']).read_bytes()).hexdigest() for r in origins.values()}
for path in (prodroot/'common/media/lua/client').glob('*.lua'):assert path.read_text(encoding='utf-8').isascii()
description=(ROOT/'workshop.txt').read_text(encoding='utf-8-sig');body='\n'.join(s[12:] for s in description.splitlines() if s.startswith('description='))
assert len(body.encode('utf-8'))<7500
for tag in ('h1','h2','list'):assert body.count('['+tag+']')==body.count('[/'+tag+']')
report={'version':'1.7.2','mods_scanned':len(load_json(D/'inventory.json')),'keys_before':len(prior),'keys_after':len(prod),
    'added':len(set(prod)-set(prior)),'new_standard':len(origins),'new_display_keys':len(set(prod)-set(prior))-len(origins),
    'runtime_mappings':len(runtime),'legacy_recovered':len(recovered),'live_EN_targets':refreshed,'external_overlap':2,
    'previous_translations_unchanged':True,'forced_order':False,'java_payloads':0,'source_hashes':source_hashes}
native=(D/'native.log').read_text(encoding='utf-8')
behavior=(D/'runtime.log').read_text(encoding='utf-8')
structural=(D/'structural.log').read_text(encoding='utf-8')
assert 'PASS_NATIVE_TRANSLATIONS=5493' in native and 'NATIVE_RECIPE_KEYS=618' in native
assert 'PASS_UPSTREAM_RUNTIME=11 PASS_PRODUCTION_LUA_SYNTAX=14' in behavior
assert '共 17 项检查，失败 0 项，全部通过' in structural
report.update(native_translation_keys=5493,native_recipe_queries=618,lua_syntax_files=14,runtime_verified=11,structural_checks=17)
if '--stage' in sys.argv:
    stage=Path('C:/Users/WINDOWS/Zomboid/Workshop/老余自用汉化')
    assert hash_files(ROOT/'Contents')==hash_files(stage/'Contents')
    text=(stage/'workshop.txt').read_text(encoding='utf-8-sig')
    assert description==re.sub(r'^id=.*\n','',text,flags=re.M)
    assert re.findall(r'^id=(\d+)$',text,re.M)==['3782030282']
    assert hashlib.sha256((stage/'preview.png').read_bytes()).hexdigest()=='1dcfc9cf89a88daf821d60364322885a4dc2bb765d5bd6564e752de02bff0817'
    report['stage_identical']=True
dump_json(D/'verification.json',report)
print({k:v for k,v in report.items() if k!='source_hashes'})

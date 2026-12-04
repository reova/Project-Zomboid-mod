"""Normalize upstream additions and detect changed English behind existing translations."""
from pathlib import Path
import collections, json, re, sys
sys.dont_write_bytecode = True
from translation_common import load_json, dump_json
from scan_20261009 import readlang
from scan_local_20260912 import GAME

ROOT = Path(__file__).resolve().parents[1]
D = ROOT/'reports/upstream-20261009'
OLD = ROOT/'reports/review-20261002'
JAVA_IDS = {'PZ_Optimization','Viewpoint','LaoYuTranslationJava'}

def main():
    mods = {r['id']:r for r in load_json(D/'inventory.json')}
    maps = load_json(D/'maps.json')
    previous = load_json(OLD/'maps.json')
    manifest = load_json(ROOT/'mod_manifest.json')
    for mid,mod in mods.items():
        if 'Viewpoint' in mid: JAVA_IDS.add(mid)
        for layer in dict.fromkeys([mod['commonDir'],mod['versionDir']]):
            p = Path(layer)/'mod.info' if layer else None
            if p and p.exists() and re.search(r'^java(?:JarFile|PkgName)=',p.read_text(encoding='utf-8-sig',errors='replace'),re.M):
                JAVA_IDS.add(mid)
    dump_json(D/'java-excluded-mods.json',sorted(JAVA_IDS))
    own, owners = {}, {}
    for name, target in manifest['targets'].items():
        for p in (ROOT/target['sourceDir']).glob('*.json'):
            for k,v in load_json(p).items(): own[k]=v; owners[k]=target['modId']
    cn = {k for mid,langs in maps.items() if mid not in {'老余自用汉化','LaoYuTranslationJava'}
          for k,r in langs['CN'].items() if re.search('[\u3400-\u9fff]',r['value'])}
    cn.update(k for k,r in readlang(GAME,'CN').items() if re.search('[\u3400-\u9fff]',r['value']))
    historical = {}
    for folder in ('full-20260912','new-20260921','review-20261002'):
        for p in (ROOT/'reports'/folder).glob('*-result.json'):
            source = p.with_name(p.name.replace('-result','-source'))
            if not source.exists(): continue
            rows, result = load_json(source), load_json(p)
            if not isinstance(rows,list) or not isinstance(result,dict): continue
            for row in rows:
                reason = result.get('excluded',{}).get(row.get('key'))
                if reason and not re.search('中文|覆盖|已翻译',reason):
                    historical[(row['key'],row['value'])] = reason
    recipes, items = {}, {}
    for mid,mod in mods.items():
        if mid in JAVA_IDS: continue
        for layer in dict.fromkeys([mod['commonDir'],mod['versionDir']]):
            if not layer: continue
            for p in (Path(layer)/'media/scripts').rglob('*.txt'):
                text = p.read_text(encoding='utf-8-sig',errors='replace')
                text = re.sub(r'/\*.*?\*/|//[^\n]*','',text,flags=re.S)
                for match in re.finditer(r'\b(?:craftRecipe|recipe)\s+([^\n{]+)\s*\{',text):
                    name=match.group(1).strip(); recipes[(mid,name.replace(' ','_'))]=name
                module='Base'
                for match in re.finditer(r'\b(module|item)\s+([\w.]+)\s*\{',text):
                    if match.group(1)=='module': module=match.group(2)
                    else:
                        name=match.group(2);items[(mid,module+'_'+name)]=module+'.'+name;items[(mid,name)]=module+'.'+name
    def canonical(mid,key,cat):
        if mid=='PzkVanillaPlusCarPack' and key=='Recipe_ATA_PZK_Models_TuningMag':
            return 'ATAPZKTuningMag','Recipes'
        if cat=='Recipes':
            short=re.sub('^Recipes?_','',key)
            return recipes.get((mid,short),short.replace('_',' ') if key.startswith(('Recipe_','Recipes_')) else key),'Recipes'
        if cat.lower() in ('itemname','items'):
            short=re.sub('^(ItemName_|DisplayName_?)','',key)
            return items.get((mid,short),short if '.' in short else key),'ItemName'
        return key,'IG_UI' if cat=='IGUI' else 'UI' if cat.lower()=='ui' else cat
    unique,excluded,changed = {},[],[]
    for row in load_json(D/'missing.json'):
        mid,old,cat=row['modId'],row['key'],row['category']
        key,cat=canonical(mid,old,cat);value=row['value'];reason=None
        if mid in JAVA_IDS: reason='独立JAVA版范围'
        elif key in cn: reason='当前有效中文覆盖（规范化键）'
        elif key in own: reason='当前普通包已覆盖'
        elif cat.lower() in ('mod','language'): reason='元数据'
        elif re.search(r'(^_|comment)',key,re.I): reason='内部注释'
        elif cat=='Recorded_Media' or re.search(r'New.?Music|^NM_|^NEWMUSIC|Music|Album|Mixtape',mid+' '+row.get('modName',''),re.I): reason='音乐/专名保留'
        elif value.startswith('zDoNotPickMe'): reason='内部隐藏值'
        elif value == 'Not Used': reason='未使用的状态占位符'
        elif re.search(r'_Song_\d+$',key): reason='歌曲原名保留'
        elif (old,value) in historical: reason='历史审阅原文未变化：'+historical[(old,value)]
        if reason: excluded.append({**row,'canonicalKey':key,'reason':reason});continue
        unique.setdefault(key,{**row,'key':key,'originalKey':old,'category':cat,'change':'added'})
    for mid,langs in maps.items():
        if mid in JAVA_IDS or mid in ('老余自用汉化','B42ModTrans_CN','GardeniaTranslate_CN'): continue
        for raw,row in langs['EN'].items():
            key,cat=canonical(mid,raw,row['category'])
            before=previous.get(mid,{}).get('EN',{}).get(raw)
            if key not in own or key in cn or not before or before['value']==row['value']: continue
            record={**row,'key':key,'originalKey':raw,'category':cat,'modId':mid,'modName':mods[mid]['name'],
                    'change':'changed','previousSource':before['value'],'previousTranslation':own[key]}
            changed.append(record);unique[key]=record
    groups={'settings':[],'items':[],'interface':[]}
    for r in unique.values():
        group='settings' if r['category'] in ('Sandbox','Tooltip','Moodles') else 'items' if r['category'] in ('ItemName','Recipes','Moveables','Entity','Farming') else 'interface'
        groups[group].append(r)
    for group,rows in groups.items(): dump_json(D/(group+'-source.json'),rows)
    dump_json(D/'excluded.json',excluded);dump_json(D/'changed-source.json',changed)
    oldrows={(r['modId'],r['code']) for r in load_json(OLD/'hardcoded.json')}
    dump_json(D/'hardcoded-delta.json',[r for r in load_json(D/'hardcoded.json') if r['modId'] not in JAVA_IDS and (r['modId'],r['code']) not in oldrows])
    print(json.dumps({'groups':{g:{'keys':len(rows),'words':sum(len(r['value'].split()) for r in rows)} for g,rows in groups.items()},
        'mods':dict(collections.Counter(r['modId'] for r in unique.values())), 'changed':len(changed)},ensure_ascii=False))

if __name__=='__main__': main()

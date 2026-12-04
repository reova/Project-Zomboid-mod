"""Refresh Interface 0.13.5 through its existing display/table adapters."""
import json,re,shutil,hashlib
from pathlib import Path
from apply_upstream_20261013 import options_of
from prepare_pzopt import TOKEN,decode
ROOT=Path(__file__).resolve().parents[1]
REV=ROOT/'translation_reviews/upstream-20261024'
SNAP=ROOT/'build/workshop-snapshot-1.20.0'
def read(p):return json.loads(p.read_text('utf-8-sig'))
def dump(p,v):p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def main():
    m=read(ROOT/'mod_manifest.json');target=m['targets']['ViewpointUI'];old_dir=(ROOT/target['reviewFile']).parent;new=ROOT/'translation_reviews/viewpoint-interface-20261024';new.mkdir(exist_ok=True)
    old=read(ROOT/target['reviewFile']);added=read(REV/'interface-reviewed.json');all_source=read(REV/'interface-all-source.json');by={r['source']:r for r in old+added}
    for r in added:
        if r['translation']:r['translation']=r['translation'].replace('视点界面','视角界面')
    # Keep technical records for audit, but retire translated literals absent from the new sources.
    retired=[r for r in old if r['translation'] is not None and r['source'] not in all_source]
    rows=[r for r in old if r not in retired]+added
    dump(new/'literal-reviewed.json',rows);dump(new/'literal-source.json',[{k:v for k,v in r.items() if k not in ['translation','reason','status']} for r in rows]);dump(new/'cleanup.json',{'removed_records':retired})
    for name in ['01-analysis.md','02-prompt.md','translation.md','gear-slots-reviewed.json']:
        if (old_dir/name).exists():shutil.copyfile(old_dir/name,new/name)
    mod=SNAP/'3812616893/mods/ViewpointUI/42';text=(mod/'media/lua/client/ViewpointUI/Text.lua').read_text('utf-8-sig');fields=read(old_dir/'text-fields-reviewed.json')
    prefix=text.split('local GAME_KEYS',1)[0]
    for match in re.finditer(r'\b([A-Za-z_]\w*)\s*=\s*("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')',prefix):
        name=match.group(1);source=decode(match.group(2))
        if name in ['inc','incLot','dec']:continue
        if source in by and by[source]['translation'] is not None:
            existing=fields.get(name,{})
            fields[name]=dict(source=source,key=by[source]['key'],gameKey=existing.get('gameKey'))
    dump(new/'text-fields-reviewed.json',fields);dump(new/'text-fields-source.json',fields)
    data=ROOT/'Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_InterfaceData.lua';ss=data.read_text('ascii');a=ss.index('LaoYuInterfaceTextFields = {');b=ss.index('\n}',a)+2
    lines=['LaoYuInterfaceTextFields = {']
    for name,row in fields.items():
        if row.get('table'):
            parts=', '.join('['+json.dumps(k)+']={source='+json.dumps(v['source'])+',key='+json.dumps(v['key'])+'}' for k,v in row['table'].items())
            lines.append('    ['+json.dumps(name)+']={table={'+parts+'}},')
        else:lines.append('    ['+json.dumps(name)+']={source='+json.dumps(row['source'])+',key='+json.dumps(row['key'])+(',gameKey='+json.dumps(row['gameKey']) if row.get('gameKey') else '')+'},')
    lines.append('}');data.write_text(ss[:a]+'\n'.join(lines)+ss[b:],encoding='ascii')
    mappings=read(ROOT/'mod_options_titles.json');base=next(r for r in mappings['optionTexts'] if r['modOptionsId']=='VPInterface');base={k:v for k,v in base.items() if k not in ['fields','optionId']}
    for section in ['optionTexts','rowTexts','comboValues']:mappings[section]=[r for r in mappings[section] if r['modOptionsId']!='VPInterface']
    settings=read(old_dir/'options-source.json');src=(mod/'media/lua/client/ViewpointUI/Settings.lua').read_text('utf-8-sig');options=options_of(src,'TickBox|KeyBind|Slider|ComboBox|TextEntry|Button');titles=[decode(t.group(1)) for t in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)',src)]
    for o in options:
        fs={k:{'sourceValue':o[k],'zhCN':by[o[k]]['translation']} for k in ['name','tooltip'] if o.get(k)}
        assert all(v['zhCN'] for v in fs.values()),o['id'];mappings['optionTexts'].append(dict(base,optionId=o['id'],fields=fs))
    for i,title in enumerate(titles):mappings['rowTexts'].append(dict(base,rowType='title',sourceValue=title,zhCN=by[title]['translation'],translationKey=f'UI_LaoYu_Interface_Title_{i+1}'))
    # Existing three combobox value sets are unchanged by this release.
    import zipfile
    with zipfile.ZipFile(ROOT/'backups/before-1.20.0-upstream-20261024/project.zip') as archive:prior=json.loads(archive.read('mod_options_titles.json'))
    mappings['comboValues'] += [r for r in prior['comboValues'] if r['modOptionsId']=='VPInterface']
    dump(ROOT/'mod_options_titles.json',mappings);settings.update(options=options,titles=titles);dump(new/'options-source.json',settings)
    ui=read(ROOT/target['sourceDir']/'UI.json')
    for r in retired:ui.pop(r['key'],None)
    for r in added:
        if r['translation'] is not None:ui[r['key']]=r['translation']
    for f in mod.glob('**/Translate/EN/*.json'):
        for key,source in read(f).items():
            if source in by and by[source]['translation']:ui[key]=by[source]['translation']
    dump(ROOT/target['sourceDir']/'UI.json',ui);target.update(upstreamVersion='0.13.5',reviewFile='translation_reviews/viewpoint-interface-20261024/literal-reviewed.json',upstreamJar=str(mod/'media/java/client/ViewpointUI.jar'),expectedTotal=len(ui),enKeys=sorted(ui),expectedCategoryCounts={'UI':len(ui)})
    files=[dict(file=str(f),sha256=hashlib.sha256(f.read_bytes()).hexdigest()) for f in (SNAP/'3812616893').rglob('*') if f.is_file()];dump(new/'upstream-files.json',files);dump(ROOT/'mod_manifest.json',m)
    print('Interface 0.13.5 fields',len(fields),'options',len(options),'removed',len(retired),'catalog',len(ui))
if __name__=='__main__':main()

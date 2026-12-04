"""Collect and connect the Interface's display tables and personal options."""
import json,re
from pathlib import Path
from prepare_pzopt import TOKEN,decode

ROOT=Path(__file__).resolve().parents[1]
REVIEW=ROOT/'translation_reviews/viewpoint-interface-20261011'
SNAP=ROOT/'build/workshop-snapshot-1.12.0'
MOD=SNAP/'3812616893/mods/ViewpointUI/42'

def read(path):return json.loads(path.read_text(encoding='utf-8-sig'))
def dump(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def settings():
    text=(MOD/'media/lua/client/ViewpointUI/Settings.lua').read_text('utf-8-sig')
    masked=TOKEN.sub(lambda m:' '*len(m.group()),text);options=[];choices={};titles=[]
    for match in re.finditer(r'page:add(TickBox|KeyBind|Slider|ComboBox)\(',text):
        depth=1
        for end in range(match.end(),len(masked)):
            if masked[end]=='(':depth+=1
            if masked[end]==')':depth-=1
            if depth==0:break
        assert depth==0
        ss=[decode(m.group()) for m in TOKEN.finditer(text[match.end():end]) if not m.group().startswith('--')]
        option={'id':ss[0],'kind':match.group(1),'name':ss[1],'tooltip':ss[2] if len(ss)>2 else None}
        options.append(option)
        if option['kind']=='ComboBox':
            prefix=text[text.rfind('\n',0,match.start()):match.start()]
            var=re.search(r'local\s+(\w+)\s*=\s*$',prefix).group(1)
            choices[option['id']]=[decode(m.group(1)) for m in re.finditer(re.escape(var)+r':addItem\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')',text)]
    titles=[decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("[^"\n]*")\)',text)]
    result={'options':options,'choices':choices,'titles':titles,'pageId':'VPInterface'}
    dump(REVIEW/'options-source.json',result)
    return result

def apply():
    rows=read(REVIEW/'literal-reviewed.json');source=read(REVIEW/'literal-source.json')
    assert len(rows)==len(source)==1244
    assert {(r['id'],r['key'],r['source']) for r in rows}=={(r['id'],r['key'],r['source']) for r in source}
    assert all(r['status']=='reviewed' and r['reason'] for r in rows)
    fmt=lambda s:re.findall(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]',s)
    for row in rows:
        if row['translation'] is not None:assert fmt(row['source'])==fmt(row['translation']),row['id']
    by_source={r['source']:r for r in rows};ui={r['key']:r['translation'] for r in rows if r['translation'] is not None}
    manifest=read(ROOT/'mod_manifest.json');assert manifest['mod']['modversion']=='1.11.0'
    options=settings();mappings=read(ROOT/'mod_options_titles.json')
    page='VPInterface';title=by_source['Viewpoint Interface']['translation']
    mappings['titles'].append({'modOptionsIds':[page],'sourceNames':['Viewpoint Interface'],'zhCN':title,
                               'source':'Workshop 3812616893 / Viewpoint Interface 0.9.6'})
    base={'modOptionsId':page,'workshopId':'3812616893','source':'Workshop 3812616893 / Viewpoint Interface 0.9.6',
          'sourceFile':'mods/ViewpointUI/42/media/lua/client/ViewpointUI/Settings.lua'}
    for option in options['options']:
        fields={field:{'sourceValue':option[field],'zhCN':by_source[option[field]]['translation']} for field in ['name','tooltip'] if option.get(field)}
        assert all(f['zhCN'] is not None for f in fields.values()),option['id']
        mappings['optionTexts'].append(dict(base,optionId=option['id'],fields=fields))
    for i,title in enumerate(options['titles']):
        mappings['rowTexts'].append(dict(base,rowType='title',sourceValue=title,zhCN=by_source[title]['translation'],
                                        translationKey=f'UI_LaoYu_Interface_Title_{i+1}'))
    for id,values in options['choices'].items():
        mappings['comboValues'].append(dict(base,optionId=id,values=[{'sourceValue':s,'zhCN':by_source[s]['translation'],
            'translationKey':f'UI_LaoYu_Interface_Combo_{id}_{i+1}'} for i,s in enumerate(values)]))
    dump(ROOT/'mod_options_titles.json',mappings)
    dump(ROOT/'translation_sources/ViewpointInterface/UI.json',ui)
    manifest['targets']['ViewpointUI']={'displayName':'Viewpoint界面','modId':'ViewpointUI','workshopId':'3812616893','upstreamVersion':'0.9.6',
        'sourceDir':'translation_sources/ViewpointInterface','reviewFile':str((REVIEW/'literal-reviewed.json').relative_to(ROOT)).replace('\\','/'),
        'categories':['UI'],'expectedTotal':len(ui),'expectedCategoryCounts':{'UI':len(ui)},'enKeys':sorted(ui),
        'upstreamJar':str((MOD/'media/java/client/ViewpointUI.jar').resolve())}
    manifest['mod']['modversion']='1.12.0';manifest['mod']['loadModAfter'].append('ViewpointUI')
    manifest['upstreamAudit']={'date':'2026-10-11','snapshot':'build/workshop-snapshot-1.12.0','report':'reports/interface-20261011/inventory.json',
        'baselineBackup':'backups/before-1.12.0-viewpoint-interface-20261011/project.zip'}
    dump(ROOT/'mod_manifest.json',manifest)
    text_fields=read(REVIEW/'text-fields-source.json');game={
        'invTakeAll':'IGUI_invpage_Loot_all','invUnequip':'ContextMenu_Unequip','invUnfavorite':'ContextMenu_Unfavorite',
        'craft':'IGUI_CraftingWindow_Craft','destroyTitle':'ContextMenu_Destroy','destroyDismantle':'ContextMenu_Dismantle'}
    fields={name:dict(r,gameKey=game.get(name)) for name,r in text_fields.items()}
    dump(REVIEW/'text-fields-reviewed.json',fields)
    slots=[]
    gear=(MOD/'media/lua/client/ViewpointUI/Inventory/Gear.lua').read_text('utf-8-sig')
    for match in re.finditer(r'id\s*=\s*"([^"]+)",\s*label\s*=\s*"([^"]+)"',gear):
        id,label=match.groups();slots.append(dict(id=id,source=label,key=by_source[label]['key']))
    dump(REVIEW/'gear-slots-reviewed.json',slots)
    lines=['LaoYuInterfaceTextFields = {']
    for name,row in fields.items():
        lines.append('    ['+json.dumps(name)+'] = { source = '+json.dumps(row['source'])+', key = '+json.dumps(row['key'])+
                     (', gameKey = '+json.dumps(row['gameKey']) if row['gameKey'] else '')+' },')
    lines+=['}','LaoYuInterfaceGearSlots = {']
    for row in slots:lines.append('    ['+json.dumps(row['id'])+'] = { source = '+json.dumps(row['source'])+', key = '+json.dumps(row['key'])+' },')
    lines+=['}','LaoYuInterfaceConstantKeys = {']
    for source in ['MAX','   %s / %s xp','Exercise','E','H']:
        lines.append('    ['+json.dumps(source)+'] = '+json.dumps(by_source[source]['key'])+',')
    lines+=['}','LaoYuInterfaceWeaponModes = {']
    modes={'SINGLE':'Single','SINGLE SHOT':'Single','SEMI':'Semi','SEMI-AUTO':'Semi','SEMI AUTO':'Semi','SEMIAUTO':'Semi',
           'AUTO':'Auto','FULL AUTO':'Auto','FULL-AUTO':'Auto','FULLAUTO':'Auto','BURST':'Burst',
           'JAMMED':by_source['JAMMED']['key'],'NO MAGAZINE':by_source['NO MAGAZINE']['key']}
    for source,name in modes.items():
        key=name if name.startswith('UI_') else 'UI_LaoYu_Interface_FireMode_'+name
        lines.append('    ['+json.dumps(source)+'] = { key = '+json.dumps(key)+' },')
    lines+=['}']
    modes_ui={ 'UI_LaoYu_Interface_FireMode_Single':'单发','UI_LaoYu_Interface_FireMode_Semi':'半自动',
              'UI_LaoYu_Interface_FireMode_Auto':'全自动','UI_LaoYu_Interface_FireMode_Burst':'点射'}
    ui.update(modes_ui)
    dump(ROOT/'translation_sources/ViewpointInterface/UI.json',ui)
    manifest['targets']['ViewpointUI'].update(expectedTotal=len(ui),expectedCategoryCounts={'UI':len(ui)},enKeys=sorted(ui))
    dump(ROOT/'mod_manifest.json',manifest)
    (ROOT/'Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_InterfaceData.lua').write_text('\n'.join(lines)+'\n',encoding='ascii')
    print('Interface catalog',len(ui),'fields',len(fields),'options',len(options['options']),'gear',len(slots))

if __name__=='__main__':
    import sys
    if '--apply' in sys.argv:apply()
    else:print(json.dumps(settings(),ensure_ascii=False,indent=2))

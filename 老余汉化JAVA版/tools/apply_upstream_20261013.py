"""Connect the 2026-10-13 upstream changes after 1.13.0: PZO 29a9d56c, QOL, Construction 0.1.7, ADS 1.8.0, Interface 0.9.10."""
import re,sys
from pathlib import Path
from apply_upstream_20261012 import ROOT,read,dump,files,update_keys,rel,hashlib,shutil
from prepare_pzopt import TOKEN,decode
from prepare_ads import key as ads_key

SNAP=ROOT/'build/workshop-snapshot-1.14.0'
SHOWN='当前界面文字，仅转换显示；保留模式、按键和参数。'
TECH='设置键或内部标识，保持原样。'

def options_of(text,kinds):
    masked=TOKEN.sub(lambda m:' '*len(m.group()),text);result=[]
    for m in re.finditer(r'page:add('+kinds+r')\(',text):
        depth=1
        for end in range(m.end(),len(masked)):
            if masked[end]=='(':depth+=1
            elif masked[end]==')':
                depth-=1
                if depth==0:break
        strings=[decode(t.group()) for t in TOKEN.finditer(text[m.end():end]) if not t.group().startswith('--')]
        result.append({'id':strings[0],'kind':m.group(1),'name':strings[1],'tooltip':strings[-1] if len(strings)>2 else None})
    return result

def pzo(manifest):
    # 29a9d56c only changed the mirror renderer: no new Lua literals, so the reviewed text carries over unchanged.
    target=manifest['targets']['PZ_Optimization'];old=read(ROOT/target['reviewFile'])
    folder=ROOT/'translation_reviews/pzopt-20261013-zh-CN';previous=ROOT/target['reviewDirectory']
    assert previous.name=='pzopt-20261012-zh-CN' and not read(folder/'new-source.json') and not read(folder/'removed-source.json')
    known={r['source']:r for r in old['records']};rows=[]
    for r in read(folder/'source.json'):
        prev=known[r['source']]
        rows.append({k:v for k,v in dict(r,translation=prev['translation'],reason=prev['reason'],status='reviewed').items() if k not in ('known','previous_translation')})
    dump(folder/'records-reviewed.json',rows)
    for name in ['overlay-reviewed.json','dynamic-reviewed.json']:shutil.copyfile(previous/name,folder/name)
    dump(folder/'cleanup.json',{'removed_records':[],'retired_records':[],'removed_overlay':[],'retired_overlay':[]})
    target.update(upstreamVersion=read(folder/'inventory.json')['version'],reviewDirectory=rel(folder),reviewFile='translation_reviews/pzopt-20261013.json')
    dump(ROOT/'mod_manifest.json',manifest)
    from build_pzopt import prepare
    ui,_=prepare();update_keys(target,{'UI':ui});dump(ROOT/'tests/test_data/pzopt_en_keys.json',sorted(ui))
    print('PZO',len(rows),'literals; UI keys',len(ui))

CONSTRUCTION_NEW={
 'UI_C1PV_ForageHUD':'屏幕底部居中显示采集发现',
 'UI_C1PV_ForagePickup':'右键：拾取',
 'UI_C1PV_ForageScroll':'鼠标滚轮：查看更多发现',
}
def construction(manifest):
    t=manifest['targets']['Construction1PViewpoint'];wid='3812312558'
    english=read(SNAP/wid/'mods/Construction1PViewpoint/42/media/lua/shared/Translate/EN/UI.json')
    ui=read(ROOT/t['sourceDir']/'UI.json');assert set(english)-set(ui)==set(CONSTRUCTION_NEW),set(english)-set(ui)
    ui.update(CONSTRUCTION_NEW);assert set(ui)==set(english)
    dump(ROOT/t['sourceDir']/'UI.json',ui);update_keys(t,{'UI':ui})
    review=read(ROOT/t['reviewFile']);review['version']='0.1.7';review['upstream']=str(SNAP/wid/'mods/Construction1PViewpoint');review['english']=english
    review['files']=files(SNAP/wid);folder=ROOT/'translation_reviews/construction1p-20261013'
    dump(folder/'review.json',review);t.update(reviewFile=rel(folder/'review.json'),upstreamVersion='0.1.7')
    print('Construction keys',len(ui))

QOL_STRAFE_NAME='Third-person strafing'
QOL_STRAFE_TIP="Honor Viewpoint's Strafe movement setting in third person. Viewpoint forces turn-to-move there by design; enable to strafe and backpedal in 3rd person like in 1st."
QOL_PIN='Project Viewpoint QOL disabled: needs Viewpoint %s (found %s)'
QOL_PIN_KEY='UI_LaoYu_QOL_VersionPinned'
def qol(manifest):
    target=manifest['targets']['ProjectViewpointQOL'];old=(ROOT/target['reviewFile']).parent;new=ROOT/'translation_reviews/viewpoint-qol-20261013'
    assert old.name=='viewpoint-qol-20261012'
    rows=read(old/'records-reviewed.json');ui=read(ROOT/target['sourceDir']/'UI.json');native=read(old/'native-reviewed.json')
    state={'next':max(r['id'] for r in rows)+1}
    def add(source,translation,reason,native_flag=False,name=None):
        row=dict(id=state['next'],source=source,locations=[],translation=translation,status='reviewed',reason=reason,native=native_flag)
        rows.append(row)
        if translation is not None:
            name=name or 'UI_LaoYu_QOL_'+f"{row['id']:04d}";ui[name]=translation
            if native_flag:native[source]=name
        state['next']+=1
    add('thirdPersonStrafe',None,TECH)
    add(QOL_STRAFE_NAME,'第三人称横向移动',SHOWN,True)
    add(QOL_STRAFE_TIP,'在第三人称下也遵循 Viewpoint 的“横向移动”设置。Viewpoint 在第三人称下按设计强制“转向移动”；开启后，可像第一人称一样横向移动和后退。',SHOWN,True)
    add(QOL_PIN,'Project Viewpoint QOL 已停用：需要 Viewpoint %s（当前为 %s）','当前界面提示；Viewpoint 版本号为动态内容，保持原样代入。',name=QOL_PIN_KEY)
    dump(new/'records-reviewed.json',rows);dump(new/'native-reviewed.json',native)
    text=(SNAP/'3811256204/mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua').read_text(encoding='utf-8-sig')
    options=options_of(text,'TickBox|KeyBind|Slider')
    titles=[decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)',text)]
    assert titles==read(old/'options-reviewed.json')['titles']
    dump(new/'options-reviewed.json',{'options':options,'titles':titles})
    bysrc={r['source']:r['translation'] for r in rows if r['translation'] is not None}
    mappings=read(ROOT/'mod_options_titles.json')
    mappings['optionTexts']=[r for r in mappings['optionTexts'] if r['modOptionsId']!='ProjectViewpointQOL']
    base={'modOptionsId':'ProjectViewpointQOL','workshopId':'3811256204','source':'Workshop 3811256204 / Project Viewpoint QOL',
          'sourceFile':'mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua'}
    for option in options:
        fields={k:{'sourceValue':option[k],'zhCN':bysrc[option[k]]} for k in ('name','tooltip') if option[k]}
        mappings['optionTexts'].append(dict(base,optionId=option['id'],fields=fields))
    dump(ROOT/'mod_options_titles.json',mappings)
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    dump(new/'upstream-files.json',files(SNAP/'3811256204'))
    target.update(reviewFile=rel(new/'records-reviewed.json'),upstreamVersion='workshop-20261013')
    print('QOL options',len(options),'UI keys',len(ui),'native',len(native))

ADS_ID='3812612054'
ADS_KEY_OPTIONS=['key','zoomInKey','zoomOutKey','zeroUpKey','zeroDownKey','calibKey']
ADS_KEY_WINDOW=['ADS key (hold / toggle modes)',"Used by the 'Hold the ADS key' and 'ADS key toggles sights' modes.",'Scope zoom in','Scope zoom out',
 'Optional key, as well as the mouse wheel.','Open the ADS calibrator (developer mode)','Opens the calibration window while developer / calibration mode is on.']
ADS_STALE='Saved to Zomboid/Lua/%s'
ADS_NEW={
 'PiP corner (dots)':'画中画圆角（点瞄）','PiP height (dots)':'画中画高度（点瞄）','Reticle roll':'分划旋转','Undo':'撤销',
 'Reset %s (Undo brings it back; Save to keep)':'已重置 %s（可点“撤销”找回；点“保存”后才会保留）',
 'Undone: last change to %s (Save to keep)':'已撤销：对 %s 的上一次修改（点“保存”后才会保留）',
 'Nothing to undo':'没有可撤销的修改',
 'Saved: weapons to Zomboid/Lua/%s, optics to %s':'已保存：武器数据写入Zomboid/Lua/%s，瞄具数据写入%s',
 'Save failed (optics)':'保存失败（瞄具数据）','Save failed (weapons)':'保存失败（武器数据）',
 'Calibrating optic: %s (every gun that mounts it)':'正在校准瞄具：%s（所有安装该瞄具的枪械通用）',
 'Calibrating iron sights / weapon: %s':'正在校准机械瞄具／武器：%s',
 'optic values from: %s':'瞄具数值来源：%s','unsaved changes - press Save':'有未保存的修改，请点“保存”',
 '%s on mount %s':'%s（挂载位 %s）','%s (gun model %s)':'%s（枪械模型 %s）',
 'measured / weapon values':'实测值／武器数值','your optic calibration':'你的瞄具校准',"this gun's own calibration":'这把枪自己的校准','shipped optic':'随模组提供的瞄具值',
}
ADS_BINDINGS={   # label keys of the game's own Options > Keybinds list (Translate/EN/UI.json of the mod)
 'UI_optionscreen_binding_ProjectViewpointADS':'后坐力与开镜瞄准',
 'UI_optionscreen_binding_ProjectViewpointADS:ADS':'开镜键（按住／切换模式）',
 'UI_optionscreen_binding_ProjectViewpointADS:ZoomIn':'提高瞄准镜倍率',
 'UI_optionscreen_binding_ProjectViewpointADS:ZoomOut':'降低瞄准镜倍率',
 'UI_optionscreen_binding_ProjectViewpointADS:ZeroUp':'提高归零距离',
 'UI_optionscreen_binding_ProjectViewpointADS:ZeroDown':'降低归零距离',
 'UI_optionscreen_binding_ProjectViewpointADS:Calibrator':'开镜校准器（开发者模式）',
}
def ads(manifest):
    target=manifest['targets']['ProjectViewpointADS'];old=read(ROOT/target['reviewFile']);folder=ROOT/'translation_reviews/viewpoint-ads-20261013'
    assert target['reviewFile'].endswith('viewpoint-ads-20261012/records-reviewed.json')
    english=read(SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/lua/shared/Translate/EN/UI.json');assert set(english)==set(ADS_BINDINGS),set(english)^set(ADS_BINDINGS)
    drop_keys={f'UI_LaoYu_ModOptionsText_ProjectViewpointADS_{i}_{f}' for i in ADS_KEY_OPTIONS for f in ('Name','Tooltip')}
    rows=[dict(r) for r in old]
    have={r['key'] for r in rows};drop_keys&=have
    removed=[r for r in rows if r['key'] in drop_keys or (r['delivery']=='catalog' and r['source'] in ADS_KEY_WINDOW+[ADS_STALE])]
    assert len(removed)>=len(ADS_KEY_WINDOW)+1+len(drop_keys)-2,len(removed)
    rows=[r for r in rows if r not in removed]
    seen={r['source'] for r in rows}
    for source,translation in ADS_NEW.items():
        assert source not in seen,source
        rows.append(dict(key=ads_key(source),source=source,delivery='catalog',translation=translation,status='reviewed'))
    assert len({r['key'] for r in rows})==len(rows)
    dump(folder/'records-reviewed.json',rows)
    dump(folder/'cleanup.json',{'removed_records':[{'key':r['key'],'source':r['source']} for r in removed],'added_records':list(ADS_NEW),'keybinding_labels':ADS_BINDINGS})
    settings=read(ROOT/'translation_reviews/viewpoint-ads-20261011/options-source.json')
    settings['options']=[o for o in settings['options'] if o['id'] not in ADS_KEY_OPTIONS]
    fields=settings['calibrationFields']
    for id,label in [('pipCorner','PiP corner (dots)'),('pipAspect','PiP height (dots)'),('reticleRoll','Reticle roll')]:fields.append({'id':id,'label':label})
    dump(folder/'options-source.json',settings)
    ui={r['key']:r['translation'] for r in rows if r['delivery']=='catalog'};ui.update(ADS_BINDINGS)
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    mappings=read(ROOT/'mod_options_titles.json')
    before=len(mappings['optionTexts'])
    mappings['optionTexts']=[r for r in mappings['optionTexts'] if not (r['modOptionsId']=='ProjectViewpointADS' and r['optionId'] in ADS_KEY_OPTIONS)]
    assert before-len(mappings['optionTexts'])==len(ADS_KEY_OPTIONS)
    dump(ROOT/'mod_options_titles.json',mappings)
    jar=SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/java/client/ProjectViewpointADS.jar'
    target.update(upstreamVersion='1.8.0',reviewFile=rel(folder/'records-reviewed.json'),upstreamJar=str(jar))
    dump(folder/'upstream-files.json',files(SNAP/ADS_ID))
    print('ADS rows',len(rows),'catalog keys',len(ui),'removed',len(removed))

UI_ID='3812616893'
UI_BINDINGS=[   # (label key, English label, existing option text or None, Chinese)
 ('UI_optionscreen_binding_Viewpoint Interface','Viewpoint Interface','Viewpoint Interface',None),
 ('UI_optionscreen_binding_VPUI_Interact',"Interact (none = the game's Interact)",None,'互动（未设置则使用游戏的互动键）'),
 ('UI_optionscreen_binding_VPUI_Cancel','Close menu / stop placing',None,'关闭菜单／停止放置'),
 ('UI_optionscreen_binding_VPUI_Build','Build mode','Build mode',None),
 ('UI_optionscreen_binding_VPUI_Admin','Admin tab',None,'管理员标签页'),
 ('UI_optionscreen_binding_VPUI_QuickLootTakeAll','Quick loot: take all','Quick loot: take all',None),
 ('UI_optionscreen_binding_VPUI_QuickDrop','Inventory: quick drop','Inventory: quick drop',None),
]
UI_KEY_OPTIONS=['interactKey','cancelKey','buildKey','adminKey','quickLootTakeAllKey','quickDropKey']
UI_BAGS_NAME='Loot into worn bags first'
UI_BAGS_TIP=("Items you take from containers, bodies and the floor (quick loot, Take all, moving them to your inventory) go into the bags and clothing containers you wear first, "
             "biggest first, while they have room; the rest goes to your main inventory. Dropping onto a particular bag or container still puts them exactly there.")
UI_BAGS_ZH=('优先放入已穿戴的背包','从容器、尸体和地面拿取的物品（快速拾取、全部拿取、移入物品栏）会先放进你穿戴的背包和衣物容器，容量大的优先，放满为止；其余放入主物品栏。直接拖放到指定背包或容器时，仍会放在你指定的位置。')
def interface(manifest):
    target=manifest['targets']['ViewpointUI'];old=ROOT/'translation_reviews/viewpoint-interface-20261011';new=ROOT/'translation_reviews/viewpoint-interface-20261013'
    assert target['reviewFile'].startswith('translation_reviews/viewpoint-interface-20261011/')
    rows=read(old/'literal-reviewed.json');source=read(old/'literal-source.json');by={r['source']:r for r in rows}
    state={'id':max(r['id'] for r in rows)+1}
    def add(text,translation,reason,key=None):
        row=dict(id=state['id'],key=key or f"UI_LaoYu_VPInterface_{state['id']:04d}",source=text,locations=[],translation=translation,status='reviewed',reason=reason)
        rows.append(row);source.append({k:v for k,v in row.items() if k not in('translation','status','reason')});state['id']+=1
    add('lootIntoBags',None,TECH)
    add(UI_BAGS_NAME,UI_BAGS_ZH[0],SHOWN);add(UI_BAGS_TIP,UI_BAGS_ZH[1],SHOWN)
    for key,label,existing,zh in UI_BINDINGS:
        translation=by[existing]['translation'] if existing else zh
        assert translation
        add(label,translation,'游戏“选项→按键”页中的按键名称；仅显示文字，按键标识保持原样。',key)
    dump(new/'literal-reviewed.json',rows);dump(new/'literal-source.json',source)
    for name in ['gear-slots-reviewed.json','text-fields-reviewed.json','text-fields-source.json','translation.md','01-analysis.md','02-prompt.md']:
        shutil.copyfile(old/name,new/name)
    text=(SNAP/UI_ID/'mods/ViewpointUI/42/media/lua/client/ViewpointUI/Settings.lua').read_text('utf-8-sig')
    options=options_of(text,'TickBox|KeyBind|Slider|ComboBox')
    previous=read(old/'options-source.json')
    assert {o['id'] for o in previous['options'] if o['id'] not in UI_KEY_OPTIONS}|{'lootIntoBags'}=={o['id'] for o in options}
    settings=dict(previous,options=[{k:o[k] for k in('id','kind','name','tooltip')} for o in options])
    dump(new/'options-source.json',settings)
    dump(new/'upstream-files.json',files(SNAP/UI_ID))
    mappings=read(ROOT/'mod_options_titles.json');base=None
    kept=[]
    for r in mappings['optionTexts']:
        if r['modOptionsId']=='VPInterface':
            if r['optionId'] in UI_KEY_OPTIONS:continue
            base=base or {k:v for k,v in r.items() if k not in('optionId','fields')}
        kept.append(r)
    mappings['optionTexts']=kept
    base['source']='Workshop 3812616893 / Viewpoint Interface 0.9.10'
    option=[o for o in options if o['id']=='lootIntoBags'][0];assert option['name']==UI_BAGS_NAME and option['tooltip']==UI_BAGS_TIP
    mappings['optionTexts'].append(dict(base,optionId='lootIntoBags',fields={'name':{'sourceValue':UI_BAGS_NAME,'zhCN':UI_BAGS_ZH[0]},'tooltip':{'sourceValue':UI_BAGS_TIP,'zhCN':UI_BAGS_ZH[1]}}))
    for r in mappings['titles']+mappings['rowTexts']:
        if 'VPInterface' in (r.get('modOptionsIds') or [r.get('modOptionsId')]):r['source']='Workshop 3812616893 / Viewpoint Interface 0.9.10'
    dump(ROOT/'mod_options_titles.json',mappings)
    ui=read(ROOT/target['sourceDir']/'UI.json')
    for r in rows[-(len(UI_BINDINGS)+3):]:
        if r['translation'] is not None:ui[r['key']]=r['translation']
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    jar=SNAP/UI_ID/'mods/ViewpointUI/42/media/java/client/ViewpointUI.jar'
    target.update(upstreamVersion='0.9.10',reviewFile=rel(new/'literal-reviewed.json'),upstreamJar=str(jar))
    print('Interface rows',len(rows),'display',sum(r['translation'] is not None for r in rows),'catalog',len(ui),'options',len(options))

def finish(manifest):
    assert manifest['mod']['modversion']=='1.13.0'
    manifest['mod']['modversion']='1.14.0'
    manifest['upstreamAudit']={'date':'2026-10-13','snapshot':'build/workshop-snapshot-1.14.0','report':'reports/upstream-20261013/inventory.json',
                               'baselineBackup':'backups/before-1.14.0-upstream-20261013/project.zip'}
    print('manifest 1.14.0')

def main():
    for step in sys.argv[1:]:
        manifest=read(ROOT/'mod_manifest.json');globals()[step](manifest);dump(ROOT/'mod_manifest.json',manifest)

if __name__=='__main__':main()

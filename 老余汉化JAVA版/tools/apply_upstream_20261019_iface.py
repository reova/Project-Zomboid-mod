"""Viewpoint Interface 0.11.0 (2026-10-19): aim-prompt extras, movable HUD, loot bag, health window, three base-layer gear slots."""
import json,re,shutil
from apply_upstream_20261012 import ROOT,read,dump,files,update_keys,rel
from apply_upstream_20261013 import options_of,SHOWN
from prepare_pzopt import TOKEN,decode

SNAP=ROOT/'build/workshop-snapshot-1.17.0'
UI_ID='3812616893'
UI_BINDINGS={'HUD layout (move / hide the HUD)':'HUD 布局（移动／隐藏 HUD）','Cycle preferred loot bag':'切换优先战利品背包'}
UI_ZH={
 'Search all bodies here (%d)':'搜索此处所有尸体（%d）','Jiggle lock':'晃动门锁',
 'No bag worn':'未穿戴背包','Loot bag: automatic (biggest first)':'战利品背包：自动（最大的优先）','Loot bag: ':'战利品背包：',
 'Stamina & health':'耐力与生命','Hotbar':'快捷栏','PvP / safehouse':'PvP／安全屋','Search mode':'搜索模式','  (hidden)':'  （已隐藏）',
 'HUD LAYOUT':'HUD 布局','Moving is locked  -  press L to unlock':'移动已锁定  -  按 L 解锁',
 'Drag a box to move it  -  right-click a box to hide or show it':'拖动方框即可移动  -  右键单击方框可隐藏或显示',
 'reset all':'全部重置','unlock':'解锁','lock':'锁定','save and leave':'保存并退出','LOCKED':'已锁定',
 'HUD layout reset':'HUD 布局已重置','HUD layout saved':'HUD 布局已保存',
 'Tee':'T 恤','Tank':'吊带背心','Under':'内层',
 'Aim prompt extras':'瞄准提示扩展',
 'Grab corpse on bodies':'在尸体上提供“搬起尸体”',
 "Aiming at a body offers Grab Corpse (and Drop Corpse while you carry one), through the game's own action.":'瞄准尸体时会提供“搬起尸体”（搬着尸体时提供“放下尸体”），使用游戏自带的动作。',
 'Search all bodies on a tile':'搜索同一方格上的所有尸体',
 "When several corpses lie on the same tile, one entry opens every body's inventory at once instead of only the one under the crosshair.":'同一方格上有多具尸体时，一个条目即可一次打开所有尸体的物品栏，而不是只打开准星下的那一具。',
 'Jiggle locked doors':'晃动上锁的门',
 'A locked door offers Jiggle lock: the character tries the handle exactly as in the isometric game.':'上锁的门会提供“晃动门锁”：角色会像等距视角游戏里那样尝试转动把手。',
 'Doors, windows and vehicles win the tap action':'轻点优先执行门、窗和车辆的操作',
 'When Open/Close Door, Open/Close Window, Climb through/over, Remove broken glass or Enter Vehicle is in the list, a tap of Interact does that, never Build, Disassemble or Dismantle. The full list is unchanged.':'当列表中有开关门、开关窗、攀爬穿过／翻越、清除碎玻璃或进入车辆时，轻点“交互”键会执行其中之一，而不会执行建造、拆解或拆除。完整列表不变。',
 'Hide debug entries from other mods':'隐藏其他模组的调试条目',
 'Entries whose label contains one of the words below are left out of the aim list (some mods put debug lines in the right-click menu).':'标签中含有下列任一词语的条目会从瞄准列表中隐去（有些模组会在右键菜单里放调试项）。',
 'Debug words (comma separated)':'调试词语（逗号分隔）',
 'Case-sensitive fragments. An entry is hidden when its label contains any of them.':'区分大小写的片段。条目标签包含其中任意一个时，该条目会被隐藏。',
 'Tap interacts, hold is a lean':'轻点交互，长按为倾斜',
 'For an Interact key that is also a Viewpoint lean key (Q/E). The action fires when you release the key after a short tap; holding it longer (leaning) does nothing when you let go. Best with the Scroll interaction style. Hold-for-menu and hold-for-full-inventory are off while this is on.':'适用于同时也是 Viewpoint 倾斜键（Q/E）的“交互”键。短按后松开按键时才会执行操作；按得更久（倾斜）则在松开时什么都不做。最适合“滚轮选择”交互方式。开启此项时，“长按打开菜单”和“长按打开完整物品栏”会关闭。',
 'Tap time (ms)':'轻点时长（ms）',
 'A press released within this many milliseconds counts as a tap; anything longer is a hold.':'在这么多毫秒内松开的按键算作轻点；更长则算作长按。',
 'HUD layout':'HUD 布局','Movable HUD':'可移动 HUD',
 'Press the HUD layout key (Options > Keybinds > Viewpoint Interface, default Home) in first or third person: the cursor is freed, drag the status readout, stamina/health bars, firearm readout, hotbar, PvP and search readouts where you want them, right-click one to hide or show it, R puts everything back, L locks moving. Esc or the key again saves. Saved per screen resolution.':'在第一或第三人称下按“HUD 布局”键（选项 > 按键绑定 > 视角界面，默认 Home）：光标会被释放，可把状态信息、耐力／生命条、枪械信息、快捷栏、PvP 和搜索信息拖到你想要的位置，右键单击某一项可隐藏或显示，R 键全部还原，L 键锁定移动。按 Esc 或再次按该键即保存。按屏幕分辨率分别保存。',
 'Reset HUD layout':'重置 HUD 布局','Puts every HUD piece back where the interface draws it and shows them all.':'把每个 HUD 部件放回界面原本绘制的位置，并全部显示。',
 'Inventory extras':'物品栏扩展','Preferred loot bag':'优先战利品背包',
 'Press the Cycle loot bag key (Options > Keybinds > Viewpoint Interface) to choose which worn bag quick loot, Take all and moves to your inventory fill first. Press again to cycle; the choice is remembered per character.':'按“切换优先战利品背包”键（选项 > 按键绑定 > 视角界面）来选择快速拾取、全部拿取以及移入物品栏时优先装满哪个已穿戴的背包。再按一次可循环切换；该选择按角色记忆。',
 'Ctrl+A selects everything':'Ctrl+A 全选',
 'In the inventory, Ctrl+A selects every item on the side you last clicked (then the drop key drops, Ctrl+drag moves, right-click acts on all).':'在物品栏中，Ctrl+A 会选中你最后点击的一侧的所有物品（随后丢弃键会丢下它们，Ctrl+拖动可移动，右键对全部生效）。',
 'Refresh the inventory on item changes':'物品变化时刷新物品栏',
 'The lists rebuild when any item changes (washing, repairing, reloading, changing clothes), on clothing changes and every second while open. Also keeps the rows in step after swapping equipped items.':'任何物品发生变化（清洗、修理、装填、换衣服）时、衣物变化时，以及打开期间每秒都会重建列表。交换装备物品后，也会让各行保持同步。',
 "Use the game's health window":'使用游戏自带的健康窗口',
 "The health key and the hub's Health tab open the game's own health window (with the cursor freed) instead of the Viewpoint health tab. Turned on by itself while Wounds Overhaul is active, whose examine, stitch and treat mechanics live in that window.":'健康键和中枢界面的“健康”标签页会打开游戏自带的健康窗口（并释放光标），而不是 Viewpoint 的健康标签页。Wounds Overhaul 启用时会自动开启，它的检查、缝合和治疗机制都在那个窗口里。',
 "Opening the game's health window...":'正在打开游戏的健康窗口……',
}
UI_NEW_OPTIONS=['grabCorpse','searchAllBodies','jiggleDoors','smartPrimary','hideDebug','debugWords','tapInteract','tapMs','hudLayout','hudReset','lootBag','selectAll','refreshFix','vanillaHealth']
UI_NEW_TITLES=['Aim prompt extras','HUD layout','Inventory extras']
GAME_KEY=re.compile(r'^(IGUI|UI|ContextMenu)_\w*$')

def interface(manifest):
    target=manifest['targets']['ViewpointUI'];old=ROOT/'translation_reviews/viewpoint-interface-20261016';new=ROOT/'translation_reviews/viewpoint-interface-20261019'
    assert target['reviewFile'].startswith('translation_reviews/viewpoint-interface-20261016/')
    rows=read(old/'literal-reviewed.json');source=read(old/'literal-source.json');by={r['source']:r for r in rows}
    mod=SNAP/UI_ID/'mods/ViewpointUI/42'
    scan={}
    for path in sorted((mod/'media/lua').rglob('*.lua')):
        text=path.read_text('utf-8-sig');tokens=[m for m in TOKEN.finditer(text) if not m.group().startswith('--')];i=0
        while i<len(tokens):
            token=tokens[i];value=decode(token.group());end=token.end()
            while i+1<len(tokens) and re.fullmatch(r'\s*\.\.\s*',text[end:tokens[i+1].start()]):
                i+=1;value+=decode(tokens[i].group());end=tokens[i].end()
            i+=1
            if not re.search('[A-Za-z]',value):continue
            context=text[text.rfind('\n',0,token.start())+1:text.find('\n',end)].strip()[:300]
            scan.setdefault(value,[]).append({'file':'media/lua/'+path.relative_to(mod/'media/lua').as_posix(),'line':text.count('\n',0,token.start())+1,'context':context})
    bindings=read(mod/'media/lua/shared/Translate/EN/UI.json')
    for b in UI_BINDINGS:
        assert b in bindings.values()
        scan.setdefault(b,[]).append({'file':'media/lua/shared/Translate/EN/UI.json','line':1,'context':'UI_optionscreen_binding_*'})
    translations=dict(UI_ZH);translations.update(UI_BINDINGS)
    state={'id':max(r['id'] for r in rows)+1};added=[]
    for text,locations in scan.items():
        if text in by:continue
        zh=translations.get(text)
        if zh is not None:reason=SHOWN
        elif GAME_KEY.match(text):reason='游戏自带翻译键，保持原样。'
        else:reason='内部标识、日志、代码模式或资源路径，非界面显示文字，保持原样。'
        row=dict(id=state['id'],key=f"UI_LaoYu_VPInterface_{state['id']:04d}",source=text,locations=locations,translation=zh,status='reviewed',reason=reason)
        rows.append(row);source.append({k:v for k,v in row.items() if k not in('translation','status','reason')});by[text]=row;state['id']+=1;added.append(row)
    assert set(translations)<=set(by),set(translations)-set(by)
    unused=[t for t in translations if by[t]['translation'] is None];assert not unused,unused
    fmt=lambda s:sorted(re.findall(r'%(?:[0-9]+\$)?[-+0]*[0-9]*(?:\.[0-9]+)?[sdfi]',s.replace('%%','')))
    assert all(fmt(r['source'])==fmt(r['translation']) for r in added if r['translation'] is not None)
    dump(new/'literal-reviewed.json',rows);dump(new/'literal-source.json',source)
    for name in ['translation.md','01-analysis.md','02-prompt.md']:shutil.copyfile(old/name,new/name)
    # Text.lua field added by 0.11.0
    fields=read(old/'text-fields-reviewed.json');fsource=read(old/'text-fields-source.json')
    text_lua=(mod/'media/lua/client/ViewpointUI/Text.lua').read_text('utf-8-sig')
    opening="Opening the game's health window..."
    assert 'healthOpening = "Opening the game\'s health window..."' in text_lua and 'healthOpening' not in fields
    fields['healthOpening']=dict(source=opening,key=by[opening]['key'],gameKey=None);fsource['healthOpening']=dict(source=opening,key=by[opening]['key'])
    dump(new/'text-fields-reviewed.json',fields);dump(new/'text-fields-source.json',fsource)
    # gear slots: the base layers are now three slots (0.11.0)
    gear=(mod/'media/lua/client/ViewpointUI/Inventory/Gear.lua').read_text('utf-8-sig');slots=[]
    for match in re.finditer(r'id\s*=\s*"([^"]+)",\s*label\s*=\s*"([^"]+)"',gear):
        id,label=match.groups();slots.append(dict(id=id,source=label,key=by[label]['key']))
    assert len(slots)==21,len(slots)
    dump(new/'gear-slots-reviewed.json',slots)
    data=ROOT/'Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_InterfaceData.lua'
    lines=data.read_text('ascii').splitlines()
    t0=lines.index('LaoYuInterfaceTextFields = {');t1=lines.index('}',t0)
    lines[t1:t1]=['    ["healthOpening"] = { source = '+json.dumps(opening)+', key = '+json.dumps(by[opening]['key'])+' },']
    g0=lines.index('LaoYuInterfaceGearSlots = {');g1=lines.index('}',g0)
    lines[g0+1:g1]=['    ['+json.dumps(r['id'])+'] = { source = '+json.dumps(r['source'])+', key = '+json.dumps(r['key'])+' },' for r in slots]
    data.write_text('\n'.join(lines)+'\n',encoding='ascii')
    # personal options
    opt=(mod/'media/lua/client/ViewpointUI/Settings.lua').read_text('utf-8-sig')
    options=options_of(opt,'TickBox|KeyBind|Slider|ComboBox|TextEntry|Button')
    previous=read(old/'options-source.json')
    wanted={o['id'] for o in previous['options']}|set(UI_NEW_OPTIONS)
    assert wanted=={o['id'] for o in options},wanted^{o['id'] for o in options}
    titles=[decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)',opt)]
    assert set(titles)==set(previous['titles'])|set(UI_NEW_TITLES),titles
    settings=dict(previous,options=[{k:o[k] for k in('id','kind','name','tooltip')} for o in options],titles=titles)
    dump(new/'options-source.json',settings);dump(new/'upstream-files.json',files(SNAP/UI_ID))
    mappings=read(ROOT/'mod_options_titles.json')
    version='Workshop 3812616893 / Viewpoint Interface 0.11.0'
    base=[r for r in mappings['optionTexts'] if r['modOptionsId']=='VPInterface'][0];base={k:v for k,v in base.items() if k not in('optionId','fields')}
    for r in mappings['optionTexts']+mappings['titles']+mappings['rowTexts']:
        if 'VPInterface' in (r.get('modOptionsIds') or [r.get('modOptionsId')]):r['source']=version
    base['source']=version
    for option in options:
        if option['id'] not in UI_NEW_OPTIONS:continue
        fields_={k:{'sourceValue':option[k],'zhCN':by[option[k]]['translation']} for k in('name','tooltip') if option[k]}
        assert all(f['zhCN'] for f in fields_.values()),option['id']
        mappings['optionTexts'].append(dict(base,optionId=option['id'],fields=fields_))
    keys=[r['translationKey'] for r in mappings['rowTexts'] if r['modOptionsId']=='VPInterface' and r['rowType']=='title']
    n=len(keys);assert sorted(keys)==sorted(f'UI_LaoYu_Interface_Title_{i+1}' for i in range(n)),keys
    for i,title in enumerate(UI_NEW_TITLES):
        mappings['rowTexts'].append(dict(base,rowType='title',sourceValue=title,zhCN=by[title]['translation'],translationKey=f'UI_LaoYu_Interface_Title_{n+i+1}'))
    dump(ROOT/'mod_options_titles.json',mappings)
    ui=read(ROOT/target['sourceDir']/'UI.json')
    for r in added:
        if r['translation'] is not None:ui[r['key']]=r['translation']
    for k,v in bindings.items():
        if v in UI_BINDINGS:ui[k]=UI_BINDINGS[v]
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    jar=SNAP/UI_ID/'mods/ViewpointUI/42/media/java/client/ViewpointUI.jar'
    target.update(upstreamVersion='0.11.0',reviewFile=rel(new/'literal-reviewed.json'),upstreamJar=str(jar))
    print('Interface rows',len(rows),'added',len(added),'display',sum(r['translation'] is not None for r in rows),'catalog',len(ui),'options',len(options))

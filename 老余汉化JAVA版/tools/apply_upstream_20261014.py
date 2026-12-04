"""Connect the 2026-10-14 upstream changes after 1.14.0: PZO 4be8d4ea, QOL, ADS 1.8.9, Advanced Throwables 1.4.1, Interface 0.10.0."""
import json,re,sys
from pathlib import Path
from apply_upstream_20261012 import ROOT,read,dump,files,update_keys,rel,hashlib,shutil
from apply_upstream_20261013 import options_of,SHOWN,TECH
from prepare_pzopt import TOKEN,decode
from prepare_ads import key as ads_key

SNAP=ROOT/'build/workshop-snapshot-1.15.0'
TECH_CLASS='内部类标识，保持原样。'
TECH_KEY='选项内部 key，不是显示文字，保持原样。'
OPTION='可见选项标签或说明。'

PZO_NEW={
 'pzopt.BakeRecord':(None,TECH_CLASS),'pzopt.BodyModelCache':(None,TECH_CLASS),'pzopt.VehicleNear':(None,TECH_CLASS),
 'pzopt.RagdollGate':(None,TECH_CLASS),'pzopt.BrawlRig':(None,TECH_CLASS),
 'bakeNoSync':(None,TECH_KEY),'entityUpdatePlayerFirst':(None,TECH_KEY),'entityUpdateMoreStates':(None,TECH_KEY),'postupdateParallel':(None,TECH_KEY),
 'nearVehicleGrid':(None,TECH_KEY),'ragdollGate':(None,TECH_KEY),'bodyModelCache':(None,TECH_KEY),'separateMemo':(None,TECH_KEY),
 'Bake passes never wait for the graphics driver':('烘焙流程不再等待显卡驱动',OPTION),
 "The ambient-occlusion and foliage-sway passes that run inside a chunk bake keep their own record of the GL state and take object names from a ready pool, instead of asking the driver (each question made the render thread wait for the driver to finish every bake queued before it). Louisville horde with every Enhancement on: single baked levels of 10-35 ms on the render thread gone, worst frame's bake time 25 -> 9 ms. Same picture.":
  ('区块烘焙中的环境光遮蔽和植被摆动两个绘制流程，现在自己记录 GL 状态，并从现成的对象池中取用对象名，不再向驱动查询（每次查询都会让渲染线程等驱动先跑完排在它前面的所有烘焙任务）。路易斯维尔尸潮、开启全部增强时：渲染线程上单个烘焙层级 10–35 毫秒的卡顿消失，最差一帧的烘焙耗时由 25 毫秒降到 9 毫秒。画面不变。',OPTION),
 'Zombie crowding: each answer once per frame':('僵尸拥挤：每个判断每帧只算一次',OPTION),
 "When zombies push each other apart, every zombie asks of each neighbour whether it counts as solid (its state, sitting, ragdoll) and whether a wall stands between their squares. While that pass runs nothing in the world changes, so each neighbour's answer is now worked out once per frame and each worker thread remembers the wall answers it already found. Same answers, about a third of the pass.":
  ('僵尸互相推开时，每只僵尸都要向每个邻居询问：它是否算作实体障碍（取决于状态、是否坐着、是否为布娃娃），以及两者所在方格之间是否隔着墙。这一步进行期间世界不会变化，所以现在每个邻居的答案每帧只计算一次，每个工作线程也会记住已经查到的墙体判断。答案不变，这一步的耗时降到原来的约三分之一。',OPTION),
 'Find nearby cars from one map per frame':('用每帧一张表查找附近车辆',OPTION),
 'Every zombie asks each update whether a car is within four squares; stock looked up the 16 chunks around it and their car lists one by one. One table of which chunks hold a car, built once per frame, answers "none" for most of them; when a car may be near, the stock search runs. Same answers (2 % of the game thread in a horde).':
  ('每只僵尸每次更新都要判断四格内是否有车；原版会逐个查看它周围的 16 个区块及其车辆列表。现在每帧建一张“哪些区块里有车”的表，对大多数僵尸可直接回答“没有”；只有附近可能有车时，才运行原版的查找。答案不变（在尸潮中约占游戏线程的 2%）。',OPTION),
 'Skip the ragdoll question when nothing is a ragdoll':('没有布娃娃时跳过布娃娃判断',OPTION),
 "The engine asks 'is this character a ragdoll?' about 60,000 times a frame in a big horde (every zombie's push-apart asks it of each neighbour), and each answer looked up the character's body model first. While no character is ragdolling the answer is no without looking at anyone; a character with no ragdoll in its animation player says no from that player. Same answers.":
  ('在大规模尸潮中，引擎每帧约会询问 60,000 次“这个角色是不是布娃娃？”（每只僵尸推开邻居时都会问一遍），而每次回答都要先查找该角色的身体模型。现在只要没有任何角色处于布娃娃状态，就直接回答“不是”，无需查看任何角色；动画播放器里没有布娃娃的角色，也直接由该播放器给出“不是”。答案不变。',OPTION),
 "Remember each character's body model":('记住每个角色的身体模型',OPTION),
 "Every request for a character's animation player first worked out its body model (male, female, skeleton) from its descriptor and compared it with the player's. The answer is kept on the character and dropped exactly when one of its inputs changes (descriptor, gender, skeleton, the body models, the player itself). Same players.":
  ('每次获取角色的动画播放器时，原本都要先根据其描述符算出身体模型（男性、女性、骷髅），再与播放器中的比较。现在答案保存在角色身上，只在其某项输入变化时（描述符、性别、骷髅、身体模型、播放器本身）才丢弃。得到的播放器不变。',OPTION),
 'Zombie updates on other cores':('僵尸更新使用其他核心',OPTION),
 'The update loop itself - the only part of the frame that grows with the whole moving-object population - runs the calm zombies on the worker threads instead of one after another on the game thread, with the stock four-step sequence per zombie kept. Players, animals, vehicles and busy zombies stay on the game thread; Lua events fired from a worker are replayed on the game thread in the stock order; a zombie that fails on a worker turns the batching off for the rest of the session. The batched zombies see each other where they stood at the start of the batch (like the separation pass), and their random rolls come in a different order. In a 2,700-zombie horde: 67 -> 95 fps; the horde behaves the same in the brawl check (2026-10-13). On by default.':
  ('更新循环本身是单帧中唯一会随全部移动物体数量增长的部分。它现在把“平静”的僵尸交给工作线程，不再由游戏线程逐个处理，同时完整保留每只僵尸原版的四步顺序。玩家、动物、车辆和“忙碌”的僵尸仍留在游戏线程更新；工作线程触发的 Lua 事件按原版顺序在游戏线程重放；若某只僵尸在工作线程上处理失败，余下本次游戏会话将关闭批处理。被批处理的僵尸看到的是彼此在批次开始时所处的位置（与推开步骤相同），随机数的出现顺序也会不同。在 2,700 只僵尸的尸潮中：67 → 95 帧；群殴检验中尸潮的行为相同（2026-10-13）。默认开启。',OPTION),
 'Entity updates: overlap with the game thread':('实体更新：与游戏线程同时进行',OPTION),
 "With zombie updates on other cores, the workers run the frame's zombies while the game thread updates the animals, vehicles and busy zombies, instead of the game thread waiting for the batch. The frame-timing multiplier each zombie reads is captured per bucket, so timings stay right. Only active while the setting above is on.":
  ('启用“僵尸更新使用其他核心”后，工作线程运行本帧的僵尸，同时游戏线程更新动物、车辆和“忙碌”的僵尸，不再等待整批完成。各僵尸读取的帧计时倍率会按分组保存，确保计时正确。仅在上方设置开启时生效。',OPTION),
 'Entity updates: players and cars before the batch':('实体更新：玩家和车辆先于批处理',OPTION),
 "With the overlap above, your character and the vehicles update before the zombie batch starts instead of beside it. Your line of sight tells the zombies it sees that they saw you, and a moving car marks the zombies it touches; doing that while those zombies were updating on the workers lost part of it (in the brawl check the horde closed in noticeably slower), and the car's polygons are brought up to date before the workers read them. No measurable cost; on by default.":
  ('配合上方的“同时进行”，你的角色和车辆会在僵尸批处理开始之前更新，而不是与之并行。你的视线会告知被看到的僵尸“它们看到了你”，行驶中的车辆会标记被它碰到的僵尸；如果这些僵尸正在工作线程上更新时处理，就会丢失一部分结果（群殴检验中尸潮明显更晚逼近），而且车辆的碰撞多边形也会在工作线程读取之前更新好。几乎没有可测的开销；默认开启。',OPTION),
 'Entity updates: sitting zombies too':('实体更新：坐着的僵尸也并入',OPTION),
 'With zombie updates on other cores, zombies sitting against a wall or resting in their default state also update on the worker threads; their state does nothing of its own in single player, so their update is the same one the idle zombies already run there. In downtown Louisville that is about 300 zombies a frame.':
  ('启用“僵尸更新使用其他核心”后，靠墙坐着或处于默认休息状态的僵尸也会在工作线程上更新；它们的状态在单人游戏中本身不起作用，因此其更新与空闲僵尸在单人游戏中已经运行的更新相同。在路易斯维尔市中心，这样的僵尸每帧约有 300 只。',OPTION),
 'Zombie movement on other cores':('僵尸移动使用其他核心',OPTION),
 "After the updates, each calm zombie's move for the frame (its push, the walls and fences it slides along, the stairs, the square it lands on) is computed on the worker threads; the game thread only moves it to its new square, in the stock order. A zombie near a car, against a fence or touching a special object moves on the game thread as before. Checked against the stock movement: 0 differences in 692,000 moves.":
  ('更新之后，每只“平静”僵尸本帧的移动（被推开、沿墙和围栏滑行、楼梯、落脚的方格）都在工作线程上计算；游戏线程只负责按原版顺序把它移到新的方格。靠近车辆、贴着围栏或接触特殊物体的僵尸仍像以前一样在游戏线程上移动。与原版移动对照检验：692,000 次移动中 0 处差异。',OPTION),
}
PZO_ALL_CHANGED=len(PZO_NEW)

def pzo(manifest):
    target=manifest['targets']['PZ_Optimization'];old=read(ROOT/target['reviewFile'])
    folder=ROOT/'translation_reviews/pzopt-20261014-zh-CN';previous=ROOT/target['reviewDirectory']
    assert previous.name=='pzopt-20261013-zh-CN'
    known={r['source']:r for r in old['records']};rows=[];used=set()
    for r in read(folder/'source.json'):
        prev=known.get(r['source'])
        if prev:translation,reason=prev['translation'],prev['reason']
        else:
            translation,reason=PZO_NEW[r['source']];used.add(r['source'])
        rows.append({k:v for k,v in dict(r,translation=translation,reason=reason,status='reviewed').items() if k not in ('known','previous_translation')})
    assert used==set(PZO_NEW),set(PZO_NEW)^used
    removed=read(folder/'removed-source.json');assert [r['id'] for r in removed]==[880,881,883,884]
    dump(folder/'records-reviewed.json',rows)
    for name in ['overlay-reviewed.json','dynamic-reviewed.json']:shutil.copyfile(previous/name,folder/name)
    dump(folder/'cleanup.json',{'removed_records':removed,'retired_records':[],'removed_overlay':[],'retired_overlay':[]})
    target.update(upstreamVersion=read(folder/'inventory.json')['version'],reviewDirectory=rel(folder),reviewFile='translation_reviews/pzopt-20261014.json')
    target['sourceStatistics']=dict(luaLiterals=len(rows),luaDisplay=sum(r['translation'] is not None for r in rows),
        luaTechnical=sum(r['translation'] is None for r in rows),overlayMappings=len(old['overlay']),dynamicTemplates=len(old['dynamic']))
    dump(ROOT/'mod_manifest.json',manifest)
    from build_pzopt import prepare
    ui,_=prepare();update_keys(target,{'UI':ui});dump(ROOT/'tests/test_data/pzopt_en_keys.json',sorted(ui))
    print('PZO',len(rows),'literals; UI keys',len(ui))

QOL_TIP_OLD="Honor Viewpoint's Strafe movement setting in third person. Viewpoint forces turn-to-move there by design; enable to strafe and backpedal in 3rd person like in 1st."
QOL_TIP_NEW="Honor Viewpoint's Strafe movement setting in third person. Viewpoint forces turn-to-move there by design; enable to strafe and backpedal in 3rd person with the character turning with the camera, like in 1st."
def qol(manifest):
    target=manifest['targets']['ProjectViewpointQOL'];old=(ROOT/target['reviewFile']).parent;new=ROOT/'translation_reviews/viewpoint-qol-20261014'
    assert old.name=='viewpoint-qol-20261013'
    rows=read(old/'records-reviewed.json');ui=read(ROOT/target['sourceDir']/'UI.json');native=read(old/'native-reviewed.json')
    stale=[r for r in rows if r['source']==QOL_TIP_OLD];assert len(stale)==1
    rows=[r for r in rows if r['source']!=QOL_TIP_OLD]
    ui.pop(native.pop(QOL_TIP_OLD))
    row=dict(id=max(r['id'] for r in rows)+1,source=QOL_TIP_NEW,locations=[],
             translation='在第三人称下也遵循 Viewpoint 的“横向移动”设置。Viewpoint 在第三人称下按设计强制“转向移动”；开启后，可像第一人称一样横向移动和后退，角色会随镜头转向。',
             status='reviewed',reason=SHOWN,native=True)
    rows.append(row);name='UI_LaoYu_QOL_'+f"{row['id']:04d}";ui[name]=row['translation'];native[QOL_TIP_NEW]=name
    dump(new/'records-reviewed.json',rows);dump(new/'native-reviewed.json',native)
    text=(SNAP/'3811256204/mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua').read_text(encoding='utf-8-sig')
    options=options_of(text,'TickBox|KeyBind|Slider')
    titles=[decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)',text)]
    assert titles==read(old/'options-reviewed.json')['titles']
    assert [o['id'] for o in options]==[o['id'] for o in read(old/'options-reviewed.json')['options']]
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
    target.update(reviewFile=rel(new/'records-reviewed.json'),upstreamVersion='workshop-20261014')
    print('QOL options',len(options),'UI keys',len(ui),'native',len(native))

ADS_ID='3812612054'
ADS_STEADY_NAME='Steady aim (hold breath)'
ADS_STEADY_TIP_LUA=("With the sights fully up, hold the Steady aim key (Left Shift by default, in Options > Keybinds) to hold your breath: the sway almost stops for up to 5 seconds. "
    "Magnified scopes are only steadied; iron sights, red dots and holo sights also zoom in a little.")
ADS_STEADY_TIP_WINDOW=("With the sights fully up, hold the Steady aim key (Left Shift by default, in the game's Options > Keybinds) to hold your breath: the sway almost stops for up to 5 seconds, "
    "then you breathe out with a short shake and have to let go of the key before you can steady again. Breath comes back in about 6 seconds. Magnified scopes are only steadied; "
    "iron sights, red dots and holo sights also zoom in a little. The eye and the gun do not move, so nothing clips.")
ADS_ZOOM_NAME='Iron sight / red dot zoom while steadying'
ADS_ZOOM_TIP='Iron sights, red dots, holo sights and other unmagnified sights. 1.0 = no zoom.'
ADS_ZH={
 ADS_STEADY_NAME:'稳定瞄准（屏息）',
 ADS_STEADY_TIP_LUA:'瞄具完全抬起后，按住“稳定瞄准”键（默认左 Shift，在“选项→按键”中设置）屏住呼吸：最多 5 秒内晃动几乎停止。带倍率的瞄准镜只会被稳住；机械瞄具、红点和全息瞄具还会略微放大视野。',
 ADS_STEADY_TIP_WINDOW:'瞄具完全抬起后，按住“稳定瞄准”键（默认左 Shift，在游戏的“选项→按键”中设置）屏住呼吸：最多 5 秒内晃动几乎停止；之后你会呼出一口气并带来一次短暂抖动，必须松开按键才能再次稳住。呼吸约 6 秒后恢复。带倍率的瞄准镜只会被稳住；机械瞄具、红点和全息瞄具还会略微放大视野。视点和枪都不会移动，因此不会穿模。',
 ADS_ZOOM_NAME:'稳住时机械瞄具／红点放大',
 ADS_ZOOM_TIP:'适用于机械瞄具、红点、全息瞄具和其他无倍率瞄具。1.0 表示不放大。',
}
ADS_BINDING_NEW={'UI_optionscreen_binding_ProjectViewpointADS:Steady':'稳定瞄准（按住，瞄具抬起后）'}
def ads(manifest):
    target=manifest['targets']['ProjectViewpointADS'];old=read(ROOT/target['reviewFile']);folder=ROOT/'translation_reviews/viewpoint-ads-20261014'
    assert target['reviewFile'].endswith('viewpoint-ads-20261013/records-reviewed.json')
    english=read(SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/lua/shared/Translate/EN/UI.json');ui=read(ROOT/target['sourceDir']/'UI.json')
    assert set(english)-set(ui)==set(ADS_BINDING_NEW),set(english)-set(ui)
    rows=[dict(r) for r in old]
    def modoption(option,field,source):
        return dict(key=f'UI_LaoYu_ModOptionsText_ProjectViewpointADS_{option}_{field}',source=source,delivery='modoptions',translation=ADS_ZH[source],status='reviewed')
    add=[modoption('steady','Name',ADS_STEADY_NAME),modoption('steady','Tooltip',ADS_STEADY_TIP_LUA),
         modoption('steadyZoom','Name',ADS_ZOOM_NAME),modoption('steadyZoom','Tooltip',ADS_ZOOM_TIP),
         dict(key=ads_key(ADS_STEADY_TIP_WINDOW),source=ADS_STEADY_TIP_WINDOW,delivery='catalog',translation=ADS_ZH[ADS_STEADY_TIP_WINDOW],status='reviewed')]
    have={r['key'] for r in rows};assert not have&{r['key'] for r in add}
    rows+=add;assert len({r['key'] for r in rows})==len(rows)
    dump(folder/'records-reviewed.json',rows)
    dump(folder/'cleanup.json',{'added_records':[r['key'] for r in add],'keybinding_labels':ADS_BINDING_NEW})
    text=(SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/lua/client/PVADS/PVADS_Options.lua').read_text('utf-8-sig')
    settings=read(ROOT/'translation_reviews/viewpoint-ads-20261013/options-source.json')
    pos=[o['id'] for o in settings['options']].index('inertia')+1
    for i,(id,kind,name,tip) in enumerate([('steady','TickBox',ADS_STEADY_NAME,ADS_STEADY_TIP_LUA),('steadyZoom','Slider',ADS_ZOOM_NAME,ADS_ZOOM_TIP)]):
        call=[m.group(0) for m in re.finditer(r'opts:add'+kind+r'\("'+id+r'".*',text)]
        assert len(call)==1 and decode(re.search(r'"'+re.escape(name)+r'"',call[0]).group(0))==name
        settings['options'].insert(pos+i,{'id':id,'kind':kind,'name':name,'tooltip':tip,'call':call[0].rstrip()})
    dump(folder/'options-source.json',settings)
    ui.update({r['key']:r['translation'] for r in rows if r['delivery']=='catalog'});ui.update(ADS_BINDING_NEW)
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    mappings=read(ROOT/'mod_options_titles.json')
    base=[r for r in mappings['optionTexts'] if r['modOptionsId']=='ProjectViewpointADS' and r['optionId']=='inertia'][0]
    base={k:v for k,v in base.items() if k not in('optionId','fields')}
    for id,name,tip in [('steady',ADS_STEADY_NAME,ADS_STEADY_TIP_LUA),('steadyZoom',ADS_ZOOM_NAME,ADS_ZOOM_TIP)]:
        mappings['optionTexts'].append(dict(base,optionId=id,fields={'name':{'sourceValue':name,'zhCN':ADS_ZH[name]},'tooltip':{'sourceValue':tip,'zhCN':ADS_ZH[tip]}}))
    dump(ROOT/'mod_options_titles.json',mappings)
    jar=SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/java/client/ProjectViewpointADS.jar'
    target.update(upstreamVersion='1.8.9',reviewFile=rel(folder/'records-reviewed.json'),upstreamJar=str(jar))
    dump(folder/'upstream-files.json',files(SNAP/ADS_ID))
    print('ADS rows',len(rows),'catalog keys',len(ui))

def throwables(manifest):
    # Advanced Throwables 1.4.1: the overlay element became 0 x 0 and a stale-mirror timeout was added; no display text changed.
    t=manifest['targets']['ViewpointAdvancedThrowables'];folder=ROOT/'translation_reviews/advanced-throwables-20261014'
    review=read(ROOT/t['reviewFile']);review['version']='1.4.1';dump(folder/'review.json',review)
    t.update(reviewFile=rel(folder/'review.json'),upstreamVersion='1.4.1')
    print('Throwables 1.4.1')

UI_ID='3812616893'
UI_TEXT_ZH={   # Text.lua fields new in 0.10.0: field -> Chinese (a source already reviewed keeps its existing translation)
 'invFavouriteKept':'%s 已标为收藏，会留在你身上','invBroken':'%s 已损坏','build_building':'建造中...','confirmYes':'是','confirmNo':'否',
 'cursorTitle':'光标','cursorCannot':'这里无法执行','cursorObjects':'%d / %d',
 'moveRepairAction':'修理 %s','moveScrapAction':'拆解 %s','moveNeedsParts':'需要零件','moveTooBroken':'损坏过重，无法修理',
 'pvpOn':'PvP：开启','pvpOff':'PvP：关闭','pvpSafeZone':'安全区','pvpCountdown':'PvP %s，剩余 %.1f 秒','pvpCooldown':'切换冷却 %d 秒','pvpWar':'战争：%s  %s',
 'charWarManager':'战争管理器','charSafetyOn':'PvP 安全：开启','charSafetyOff':'PvP 安全：关闭','charSafetyWait':'PvP 安全：切换中',
 'tabMap':'地图','mapOpening':'正在打开世界地图...','charZones':'区域','charInsulation':'衣物保暖',
 'hudSearching':'搜索中：%s','hudSpotted':'发现 %s','searchOn':'搜索模式已开启','searchOff':'搜索模式已关闭','searchTurnOn':'开启搜索模式','searchTurnOff':'关闭搜索模式',
 'searchKeyHint':'%s 切换搜索模式','searchFocus':'关注','searchSpotted':'已发现',
 'searchNoneSpotted':'还没有发现任何东西。开启搜索模式后缓慢环顾四周，你注意到的东西会列在这里。','searchOffHint':'开启搜索模式来寻找物品。',
 'searchUnavailable':'搜索模式不可用。','searchDistance':'%.1f 格',
}
UI_TREND_ZH={'(gaining)':'(增重中)','(gaining fast)':'(快速增重)','(losing)':'(减重中)'}
UI_PVP_NAME='PvP safety and war readout'
UI_PVP_TIP=("On servers: your PvP safety state (green off, red on), non-PvP zones, the toggle countdown and cooldown, and the nearest safehouse war, top right under the clock. "
            "The sidebar's safety button is hidden in first or third person; its key still works.")
UI_PVP_ZH=('PvP 安全与战争信息','在服务器上显示：你的 PvP 安全状态（绿色为关闭，红色为开启）、非 PvP 区域、切换倒计时与冷却，以及最近的安全屋战争，位于右上角时钟下方。第一人称和第三人称下会隐藏侧边栏的安全按钮，但其按键仍然有效。')
GAME_KEY=re.compile(r'^(IGUI|UI|ContextMenu)_\w*$')
def interface_fields(path):
    result={}
    for line in path.read_text('utf-8-sig').splitlines():
        m=re.match(r'\s*(\w+)\s*=\s*(.*)$',line)
        if m:
            ts=[decode(t.group()) for t in TOKEN.finditer(m.group(2)) if not t.group().startswith('--')]
            if ts:result[m.group(1)]=ts
    return result
def interface(manifest):
    target=manifest['targets']['ViewpointUI'];old=ROOT/'translation_reviews/viewpoint-interface-20261013';new=ROOT/'translation_reviews/viewpoint-interface-20261014'
    assert target['reviewFile'].startswith('translation_reviews/viewpoint-interface-20261013/')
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
    texts=interface_fields(mod/'media/lua/client/ViewpointUI/Text.lua');before=interface_fields(old.parent.parent/'build/workshop-snapshot-1.14.0'/UI_ID/'mods/ViewpointUI/42/media/lua/client/ViewpointUI/Text.lua')
    fresh={k:v for k,v in texts.items() if k not in before};assert len(fresh)==46 and set(fresh)-{'charWeightTrend'}==set(UI_TEXT_ZH)|{'cursorReady','cursorNothing','cursorHint','forageTitle','tabSearch','searchPickUp'},set(fresh)
    state={'id':max(r['id'] for r in rows)+1}
    translations={}
    for field,values in fresh.items():
        if field=='charWeightTrend':
            for v in values:translations[v]=UI_TREND_ZH[v]
        elif field in UI_TEXT_ZH:translations[values[0]]=UI_TEXT_ZH[field]
    translations[UI_PVP_NAME]=UI_PVP_ZH[0];translations[UI_PVP_TIP]=UI_PVP_ZH[1]
    added=[]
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
    dump(new/'literal-reviewed.json',rows);dump(new/'literal-source.json',source)
    for name in ['gear-slots-reviewed.json','translation.md','01-analysis.md','02-prompt.md']:shutil.copyfile(old/name,new/name)
    fields=read(old/'text-fields-reviewed.json');fsource=read(old/'text-fields-source.json')
    for field,values in fresh.items():
        if field=='charWeightTrend':
            entry={'table':{name:{'source':v,'key':by[v]['key']} for name,v in zip(['incLot' if v=='(gaining fast)' else 'inc' if v=='(gaining)' else 'dec' for v in values],values)}}
            fields[field]=dict(entry,gameKey=None);fsource[field]=dict(entry)
        else:
            fields[field]=dict(source=values[0],key=by[values[0]]['key'],gameKey=None);fsource[field]=dict(source=values[0],key=by[values[0]]['key'])
    dump(new/'text-fields-reviewed.json',fields);dump(new/'text-fields-source.json',fsource)
    data=ROOT/'Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_InterfaceData.lua'
    lines=data.read_text('ascii').splitlines();stop=lines.index('}')
    extra=[]
    for field,values in fresh.items():
        if field=='charWeightTrend':
            parts=', '.join(f"{n} = {{ source = {json.dumps(r['source'])}, key = {json.dumps(r['key'])} }}" for n,r in fields[field]['table'].items())
            extra.append('    ['+json.dumps(field)+'] = { table = { '+parts+' } },')
        else:
            extra.append('    ['+json.dumps(field)+'] = { source = '+json.dumps(values[0])+', key = '+json.dumps(by[values[0]]['key'])+' },')
    data.write_text('\n'.join(lines[:stop]+extra+lines[stop:])+'\n',encoding='ascii')
    text=(mod/'media/lua/client/ViewpointUI/Settings.lua').read_text('utf-8-sig')
    options=options_of(text,'TickBox|KeyBind|Slider|ComboBox')
    previous=read(old/'options-source.json')
    assert {o['id'] for o in previous['options']}|{'pvpHud'}=={o['id'] for o in options}
    settings=dict(previous,options=[{k:o[k] for k in('id','kind','name','tooltip')} for o in options])
    dump(new/'options-source.json',settings);dump(new/'upstream-files.json',files(SNAP/UI_ID))
    mappings=read(ROOT/'mod_options_titles.json')
    option=[o for o in options if o['id']=='pvpHud'][0];assert option['name']==UI_PVP_NAME and option['tooltip']==UI_PVP_TIP
    base=[r for r in mappings['optionTexts'] if r['modOptionsId']=='VPInterface'][0];base={k:v for k,v in base.items() if k not in('optionId','fields')}
    base['source']='Workshop 3812616893 / Viewpoint Interface 0.10.0'
    for r in mappings['optionTexts']+mappings['titles']+mappings['rowTexts']:
        if 'VPInterface' in (r.get('modOptionsIds') or [r.get('modOptionsId')]):r['source']='Workshop 3812616893 / Viewpoint Interface 0.10.0'
    mappings['optionTexts'].append(dict(base,optionId='pvpHud',fields={'name':{'sourceValue':UI_PVP_NAME,'zhCN':UI_PVP_ZH[0]},'tooltip':{'sourceValue':UI_PVP_TIP,'zhCN':UI_PVP_ZH[1]}}))
    dump(ROOT/'mod_options_titles.json',mappings)
    ui=read(ROOT/target['sourceDir']/'UI.json')
    for r in added:
        if r['translation'] is not None:ui[r['key']]=r['translation']
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    jar=SNAP/UI_ID/'mods/ViewpointUI/42/media/java/client/ViewpointUI.jar'
    target.update(upstreamVersion='0.10.0',reviewFile=rel(new/'literal-reviewed.json'),upstreamJar=str(jar))
    print('Interface rows',len(rows),'added',len(added),'display',sum(r['translation'] is not None for r in rows),'catalog',len(ui),'options',len(options),'fields',len(fields))

def finish(manifest):
    assert manifest['mod']['modversion']=='1.14.0'
    manifest['mod']['modversion']='1.15.0'
    manifest['upstreamAudit']={'date':'2026-10-14','snapshot':'build/workshop-snapshot-1.15.0','report':'reports/upstream-20261014/inventory.json',
                               'baselineBackup':'backups/before-1.15.0-upstream-20261014/project.zip'}
    print('manifest 1.15.0')

def main():
    for step in sys.argv[1:]:
        manifest=read(ROOT/'mod_manifest.json');globals()[step](manifest);dump(ROOT/'mod_manifest.json',manifest)

if __name__=='__main__':main()

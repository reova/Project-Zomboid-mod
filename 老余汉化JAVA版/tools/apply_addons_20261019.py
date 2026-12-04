"""Add Viewpoint Fishing, Viewpoint - Right Click Fix, Viewpoint Rolling Hills and Project Viewpoint - Isometric No More (2026-10-19)."""
import json,re,sys
from pathlib import Path
from prepare_pzopt import TOKEN,decode
from prepare_driving_weather import calls,literal
from apply_upstream_20261012 import ROOT,read,dump,update_keys,rel,files

UP=Path('E:/Steam/steamapps/workshop/content/108600')
OUT=ROOT/'translation_reviews/viewpoint-addons-20261019'
cjk=lambda s:re.search(r'[\u3400-\u9fff]',s) is not None
fmt=lambda s:sorted(re.findall(r'%(?:[0-9]+\$)?[-+0]*[0-9]*(?:\.[0-9]+)?[sdfi]|%%',s))
digits=lambda s:sorted(re.findall(r'\d+(?:[.,]\d+)*',s))

RIGHTCLICK={
 'IGUI_VPRC_Title':'视角：右键修复',
 'IGUI_VPRC_Enabled':'修复 3D 视角中的右键',
 'IGUI_VPRC_Enabled_tt':'在显示鼠标光标的第一人称和第三人称下：单击一次右键即可打开光标下事物的菜单，包括动物。用鼠标环顾四周时，以及在等距视角中，右键保持原有行为。',
 'IGUI_VPRC_Reach':'右键范围（格）',
 'IGUI_VPRC_Reach_tt':'在 3D 视角中，右键最远能在距离你的角色多少格处打开菜单。更远的事物不会打开菜单（单独使用 Viewpoint 时可跨街触及）。所选动作仍会照常带你走过去。',
}
INM_UI={
 'UI_INM_enabled':'启用模组','UI_INM_enabledHelp':'开启或关闭全部功能。',
 'UI_INM_rmb':'快速单击右键打开右键菜单',
 'UI_INM_rmbHelp':'轻点右键即可打开世界菜单，无需按中键。按住超过“菜单点击时长”则为瞄准。关闭此项可保留其他 3D 功能而不使用该快捷方式。',
 'UI_INM_closePreviewOnStart':'一次只执行一个动作',
 'UI_INM_closePreviewOnStartHelp':'游戏接受动作后关闭目标选择；角色继续工作。例如：确认一面要摧毁的墙或一把要拾取的椅子后，镜头控制随即恢复。关闭此项则可继续选择目标。尝试失败时选择保持打开。',
 'UI_INM_Compatibility':'兼容性','UI_INM_CompatibilityHelp':'可单独关闭某项功能，以避免与已提供同类功能的其他模组重叠。',
 'UI_INM_actions':'动作','UI_INM_actionsHelp':'在 3D 视角中使用封堵、摧毁、挖掘、割草、清理、砍树及其他受支持的世界动作。',
 'UI_INM_furniture':'家具','UI_INM_furnitureHelp':'在 3D 视角中拾取、放置和旋转家具，包括原版的堆叠。拆解和修理使用“动作”。',
 'UI_INM_construction':'建造','UI_INM_constructionHelp':'在保持 3D 视角的同时使用常规建造菜单和游戏的放置检查。',
 'UI_INM_placement':'放置物品','UI_INM_placementHelp':'在 3D 视角中把物品栏物品放到地面和表面上。',
 'UI_INM_livestock':'牲畜区域','UI_INM_livestockHelp':'在牲畜窗口中选择“添加区域”，然后在 3D 视角中确认两个对角。创建区域前游戏会先询问。',
 'UI_INM_ContextMenu':'右键菜单',
 'UI_INM_blockFirearm':'持枪时禁用菜单','UI_INM_blockFirearmHelp':'持枪时保留右键用于瞄准和开镜。物品栏右键菜单仍可使用。',
 'UI_INM_blockThrowable':'持投掷物时禁用菜单','UI_INM_blockThrowableHelp':'持投掷物时保留右键用于瞄准投掷。与枪械设置相互独立。',
 'UI_INM_rightClickTime':'菜单点击时长（ms）','UI_INM_rightClickTimeHelp':'在此时间之前松开右键则打开菜单；按得更久则为瞄准。默认：250 ms。',
 'UI_INM_interactionDistance':'交互范围（格；0 = 不额外限制）',
 'UI_INM_interactionDistanceHelp':'菜单和动作确认的最大距离。0 表示取消本模组额外添加的限制；游戏自身的检查仍然生效。默认：4.5 格。',
 'UI_INM_KeyboardMouse':'键盘和鼠标按键','UI_INM_confirm':'确认','UI_INM_rotate':'旋转／选择','UI_INM_cancel':'取消',
 'UI_INM_BindingHelp':'点击该按键绑定，然后按一个键盘按键或鼠标按键。选择动作后使用；选择菜单条目本身不会确认目标。',
 'UI_INM_wheel':'使用鼠标滚轮','UI_INM_wheelHelp':'在支持的位置旋转、选择物体或更改动作区域。鼠标位于窗口上方时，滚轮滚动该窗口。',
 'UI_INM_itemRotateStep':'物品旋转角度（度）','UI_INM_itemRotateStepHelp':'放置物品栏物品时，每次按键或滚轮一格转动的角度。建筑保持其原生方向。',
 'UI_INM_Hints':'提示',
 'UI_INM_hintStyle':'提示样式','UI_INM_hintStyleHelp':'Project Zomboid、Project Viewpoint 或 NeatUI。NeatUI 在可用时使用其已安装的贴图；无需额外模组。',
 'UI_INM_HintPositionHelp':'提示位置：0%%, 0%% 为屏幕中心。水平正值向右移动；垂直正值向上移动。默认：0%%, -30%%。',
 'UI_INM_hintX':'提示位置：水平（%%）','UI_INM_hintXHelp':'相对屏幕中心的偏移，按屏幕宽度的百分比计。负值向左，正值向右。',
 'UI_INM_hintY':'提示位置：垂直（%%）','UI_INM_hintYHelp':'相对屏幕中心的偏移，按屏幕高度的百分比计。负值向下，正值向上。',
 'UI_INM_showKeys':'显示按键提示','UI_INM_showKeysHelp':'在动作名称下方显示当前按键绑定。被拒绝的确认会显示原因三秒，之后不留空行。',
 'UI_INM_Outlines':'轮廓',
 'UI_INM_showOutlines':'显示地块和墙体轮廓','UI_INM_showOutlinesHelp':'绿色 = 当前检查通过；红色 = 被阻挡。轮廓没有填充。',
 'UI_INM_outlineWidth':'轮廓粗细（像素）','UI_INM_outlineWidthHelp':'地块和墙体边框的粗细。默认：2 像素。',
 'UI_INM_objectOutline':'高亮选中的物体','UI_INM_objectOutlineHelp':'高亮当前动作所选中的物体。',
 'UI_INM_Controller':'手柄（开发中）',
 'UI_INM_padEnabled':'启用手柄支持','UI_INM_padEnabledHelp':'用手柄使用动作和预览。移动、镜头和瞄准由 Viewpoint 处理。图标遵循游戏的手柄样式。',
 'UI_INM_padMenu':'启用手柄世界菜单','UI_INM_padMenuHelp':'在准星处打开世界右键菜单。使用与右键相同的距离和武器过滤。',
 'UI_INM_pad_menu':'打开世界菜单','UI_INM_pad_confirm':'确认','UI_INM_pad_cancel':'取消','UI_INM_pad_rotate':'旋转／更改区域',
 'UI_INM_pad_reverse':'反向旋转','UI_INM_pad_previous':'上一个物体','UI_INM_pad_next':'下一个物体','UI_INM_pad_surface':'更改表面',
 'UI_INM_pad_adjust':'精细放置（按住）','UI_INM_pad_stack':'放置整叠／单个',
 'UI_INM_PadBindingHelp':'按下手柄按键或组合键，然后松开即可保存。Start 键取消录入。更改立即保存。',
 'UI_INM_padReset':'重置手柄按键','UI_INM_padResetHelp':'把全部手柄按键恢复为默认值。',
 'UI_INM_PadCapture':'请按下手柄按键或组合键','UI_INM_PadConnect':'请连接手柄，或选择“默认”。','UI_INM_PadRelease':'松开以保存。Start 键取消。',
 'UI_INM_Default':'默认','UI_INM_Clear':'清除','UI_INM_Cancel':'取消','UI_INM_Unbound':'未绑定',
 'UI_INM_Mouse1':'鼠标左键','UI_INM_Mouse2':'鼠标右键','UI_INM_Mouse3':'鼠标中键','UI_INM_Mouse':'鼠标',
}
INM_IG={
 'IGUI_INM_Barricade':'封堵','IGUI_INM_Destroy':'摧毁','IGUI_INM_Dismantle':'拆解','IGUI_INM_Build':'建造','IGUI_INM_Place':'放置物品',
 'IGUI_INM_Furniture':'移动家具','IGUI_INM_RotateFurniture':'旋转家具','IGUI_INM_Pickup':'拾取家具','IGUI_INM_Repair':'修理家具',
 'IGUI_INM_ChopTree':'砍树','IGUI_INM_Mow':'割草','IGUI_INM_Grave':'挖坟','IGUI_INM_Clean':'清理','IGUI_INM_Farm':'耕种','IGUI_INM_Action':'世界动作',
 'IGUI_INM_Confirm':'确认','IGUI_INM_Extinguish':'灭火','IGUI_INM_CollectDung':'收集粪便','IGUI_INM_RemovePlant':'移除植物',
 'IGUI_INM_CollectGround':'收集地面物品','IGUI_INM_Rotate':'旋转','IGUI_INM_Next':'更改物体','IGUI_INM_Area':'更改区域','IGUI_INM_Cancel':'取消',
 'IGUI_INM_Surface':'表面','IGUI_INM_Adjust':'精细位置（按住）','IGUI_INM_Stack':'整叠／单个',
 'IGUI_INM_Unavailable':'该动作不可用','IGUI_INM_PreviewError':'无法准备预览','IGUI_INM_TooFar':'目标超出交互距离',
 'IGUI_INM_Busy':'请等待当前动作完成','IGUI_INM_Dark':'光线不足','IGUI_INM_Requirements':'未满足动作要求','IGUI_INM_NoTarget':'请指向有效目标',
 'IGUI_INM_NotLoaded':'该区域尚未加载','IGUI_INM_AimPending':'请等待目标更新，然后再次确认','IGUI_INM_GraveFloor':'两个墓穴格都需要有地板',
 'IGUI_INM_NoObject':'此位置没有合适的物体','IGUI_INM_WrongObject':'该动作不能用于所选物体','IGUI_INM_Opening':'请选择关闭的门或可封堵的窗户',
 'IGUI_INM_Gone':'所选物体已不可用','IGUI_INM_NotStarted':'动作无法开始','IGUI_INM_Bindings':'确认、旋转和取消需要使用不同的按键',
 'IGUI_INM_NoGrass':'所选区域没有草','IGUI_INM_NotVisible':'所选区域的一部分不可见','IGUI_INM_ProtectedWall':'这面地下室墙无法摧毁',
 'IGUI_INM_WalkFloor':'请选择可行走的地面','IGUI_INM_Footprint':'动作预览过大或不可用','IGUI_INM_SameOrientation':'请选择不同的家具朝向',
 'IGUI_INM_ZoneStart':'牲畜区域——选择第一个角','IGUI_INM_ZoneEnd':'牲畜区域——选择对角','IGUI_INM_ZoneSize':'每条边必须在 2 到 40 格之间',
 'IGUI_INM_ZoneLevel':'请回到你开始创建区域的楼层',
}
# Mod Options pages whose English text is written into the Lua file: (page id, workshop id, mod folder, lua file, page title) -> zh
PAGES={
 'FishingView':('3814560827','FishingView','FishingViewHooks.lua','Viewpoint Fishing','视角钓鱼'),
 'ViewpointRollingHills':('3815630947','ViewpointRollingHills','ViewpointRollingHills.lua','Viewpoint Rolling Hills','视角：起伏丘陵'),
}
ZH={
 'Viewpoint Fishing animated water':'视角钓鱼：动画水面',
 "Set by the mod each time you switch shader packs: on for Viewpoint's own looks and True Weathers, off for Minecraft packs that draw their own water. Change it if your pack's water is missing or looks wrong (tick it), or if you'd rather see your pack's own water (untick it).":
  '每次切换光影包时由模组自动设置：Viewpoint 自带效果和 True Weathers 开启，自行绘制水面的 Minecraft 光影包则关闭。如果你的光影包的水面缺失或显示异常，请勾选；如果你更想看到光影包自己的水面，请取消勾选。',
 'Viewpoint Fishing animated fishing spots':'视角钓鱼：动画钓点',
 'Untick to hide the fishing spot rings and spray in 3D. Fishing itself keeps working.':'取消勾选可隐藏 3D 中的钓点水圈和水花。钓鱼本身照常进行。',
 'Viewpoint Fishing fast-forward when a fish bites':'视角钓鱼：鱼咬钩时的快进',
 'Single player only. If time is fast-forwarded while your line is out, this is what happens the moment a fish bites: pause the game, drop back to normal speed, or keep going.':
  '仅限单人游戏。如果在鱼线放出期间时间处于快进状态，鱼咬钩的那一刻会发生什么：暂停游戏、回到正常速度，或继续快进。',
 'Pause':'暂停','Normal speed':'正常速度','Keep fast-forward':'保持快进',
 'Rolling hills and wild countryside':'起伏丘陵与野外乡村',
 'Enable rolling hills':'启用起伏丘陵',
 "Adds smooth visual elevation in the countryside. Rolling Hills mode keeps towns flat; combined mode uses Viewpoint's city relief. Rural buildings sit on level hill-height pads.":
  '为乡村添加平滑的视觉起伏。“起伏丘陵”模式保持城镇平坦；组合模式使用 Viewpoint 的城市地形起伏。乡村建筑位于与丘陵同高的平整地基上。',
 'Terrain source':'地形来源',
 'Choose Rolling Hills, Viewpoint, or Viewpoint cities with Rolling Hills countryside. Switching preserves both sets of terrain settings.':
  '选择起伏丘陵、Viewpoint 地形，或 Viewpoint 城市加起伏丘陵乡村。切换时两套地形设置都会保留。',
 'Rolling Hills':'起伏丘陵','Viewpoint terrain':'视角地形','Viewpoint cities + Rolling Hills countryside':'视角城市与起伏丘陵乡村',
 "Also in Viewpoint settings: World > Rolling Hills > Terrain source. Combined terrain uses Viewpoint's city relief with gradual edges, and Rolling Hills outside cities. Small rural housing groups still follow Rolling Hills.":
  '也可在 Viewpoint 设置中更改：世界 > 起伏丘陵 > 地形来源。组合地形在城市使用 Viewpoint 的地形起伏并逐渐过渡，城市之外使用起伏丘陵。小型乡村住宅群仍沿用起伏丘陵。',
 'Rendered terrain and camera elevation. Rolling Hills Physics is a separate optional addon for slope forces and jumps.':
  '仅影响渲染的地形和镜头高度。“Rolling Hills Physics”是另一个可选附加模组，提供坡度作用力和跳跃。',
 "Supports Viewpoint's Vanilla, Default, Vivid and True Weathers & Lighting packs, plus the Minecraft shader bridge. Bliss and Photon are tested.":
  '支持 Viewpoint 的 Vanilla、Default、Vivid 和 True Weathers & Lighting 光影包，以及 Minecraft 着色器桥接。Bliss 和 Photon 已测试。',
 'Existing rural fields keep their current hills. Remote wilderness has more rolling terrain with occasional taller, steeper hills.':
  '现有乡村田野保持当前的丘陵。偏远荒野有更多起伏地形，偶尔出现更高更陡的山丘。',
 'Roads follow the hills with limited sideways banking. Major highways remain gentle; occasional rural paved climbs can reach 25 degrees, dirt 29 degrees (20 in the Appalachians).':
  '道路沿丘陵起伏，侧向倾斜有限。主要公路保持平缓；偶尔的乡村铺装爬坡可达 25 度，土路可达 29 度（阿巴拉契亚地区为 20 度）。',
 'Selected smaller waterways have wooded bluffs and valleys; water remains flat.':'部分较小的水道两侧有林木覆盖的悬崖和山谷；水面保持平坦。',
 'Terrain intensity':'地形强度',
 'Adjusts overall terrain strength. This is not a maximum hill height. Changing this regenerates the terrain.':
  '调整整体地形强度。这不是最大山丘高度。更改后会重新生成地形。',
 'Mild':'柔和','Balanced':'均衡','More dramatic':'更显著',
}
# the same setting drawn in Viewpoint's own settings window by the Rolling Hills JAR (ViewpointTerrain: label, section, choices, tooltip)
WINDOW_TIP=("Rolling Hills keeps its established landscape. Viewpoint terrain uses the original relief everywhere. The combined option keeps Viewpoint relief in major urban areas and Rolling Hills elsewhere, with gradual outskirts transitions and flat water guards. Viewpoint's height setting controls the city relief. The previous surface remains visible while a replacement prepares.")
WINDOW={
 'Terrain source':'地形来源','World/Rolling Hills':'世界/起伏丘陵','Rolling Hills':'起伏丘陵','Viewpoint terrain':'视角地形',
 'Viewpoint cities + Rolling Hills countryside':'视角城市与起伏丘陵乡村',
 WINDOW_TIP:'“起伏丘陵”保持其既有景观。“视角地形”处处使用原始地形起伏。组合选项在主要城区保留 Viewpoint 的地形起伏，其他地方使用起伏丘陵，并带有逐渐过渡的城郊和平坦的水面保护。Viewpoint 的高度设置控制城市地形起伏。替换地形准备期间，原有表面仍可见。',
}

def extract(page_id):
    wid,folder,lua,title,_=PAGES[page_id]
    path=UP/wid/'mods'/folder/'42/media/lua/client'/lua
    text=path.read_text('utf-8-sig')
    options=[];rows=[];combos={};variables={}
    for name,args in calls(text,['addTitle','addDescription','addTickBox','addComboBox']):
        if name=='addTitle':rows.append(('title',literal(args[0])))
        elif name=='addDescription':rows.append(('description',literal(args[0])))
        elif name=='addTickBox':options.append({'id':literal(args[0]),'name':literal(args[1]),'tooltip':literal(args[3])})
        else:options.append({'id':literal(args[0]),'name':literal(args[1]),'tooltip':literal(args[2])})
    for m in re.finditer(r'(\w+)\s*=\s*\w+:addComboBox\("(\w+)"',text):variables[m.group(1)]=m.group(2)
    for m in re.finditer(r'(\w+):addItem\(("(?:\\.|[^"\\])*")',text):
        combos.setdefault(variables[m.group(1)],[]).append(decode(m.group(2)))
    assert re.search(r'create\("'+page_id+r'",\s*"'+re.escape(title)+r'"\)',text)
    return dict(path=path,options=options,rows=rows,combos=combos)

def main():
    manifest=read(ROOT/'mod_manifest.json');mappings=read(ROOT/'mod_options_titles.json')
    OUT.mkdir(parents=True,exist_ok=True)
    # --- catalogs
    def catalog(workshop,mod,lang,table,name):
        en=read(UP/workshop/'mods'/mod/'42/media/lua/shared/Translate/EN'/(name+'.json'))
        assert set(en)==set(table),(set(en)^set(table))
        for key,value in table.items():
            assert cjk(value),key
            assert fmt(en[key])==fmt(value) and digits(en[key])==digits(value),(key,en[key],value)
        return en
    en_rc=catalog('3819018807','ViewpointRightClick','CN',RIGHTCLICK,'IG_UI')
    en_ui=catalog('3819166046','isometricnomore','CN',INM_UI,'UI');en_ig=catalog('3819166046','isometricnomore','CN',INM_IG,'IG_UI')
    dump(ROOT/'translation_sources/ViewpointRightClick/IG_UI.json',RIGHTCLICK)
    dump(ROOT/'translation_sources/IsometricNoMore/UI.json',INM_UI);dump(ROOT/'translation_sources/IsometricNoMore/IG_UI.json',INM_IG)
    dump(OUT/'rightclick-reviewed.json',[dict(key=k,source=en_rc[k],translation=v,status='reviewed') for k,v in RIGHTCLICK.items()])
    dump(OUT/'inm-reviewed.json',[dict(category=c,key=k,source=en[k],translation=v,status='reviewed') for c,en,t in (('UI',en_ui,INM_UI),('IG_UI',en_ig,INM_IG)) for k,v in t.items()])
    targets=manifest['targets']
    targets['ViewpointRightClick']={'displayName':'Viewpoint 右键修复','sourceDir':'translation_sources/ViewpointRightClick','reviewFile':rel(OUT/'rightclick-reviewed.json'),
        'workshopId':'3819018807','upstreamVersion':'1.1','categories':['IG_UI'],'expectedTotal':len(RIGHTCLICK),'expectedCategoryCounts':{'IG_UI':len(RIGHTCLICK)},'enKeys':sorted(RIGHTCLICK)}
    both=sorted(set(INM_UI)|set(INM_IG));assert len(both)==len(INM_UI)+len(INM_IG)
    targets['IsometricNoMore']={'displayName':'Project Viewpoint - Isometric No More','sourceDir':'translation_sources/IsometricNoMore','reviewFile':rel(OUT/'inm-reviewed.json'),
        'workshopId':'3819166046','upstreamVersion':'0.1.18','categories':['UI','IG_UI'],'expectedTotal':len(both),
        'expectedCategoryCounts':{'UI':len(INM_UI),'IG_UI':len(INM_IG)},'enKeys':both}
    # --- Mod Options pages
    owned={'FishingView','ViewpointRollingHills','isometricnomore'}
    mappings['titles']=[t for t in mappings['titles'] if not owned&set(t['modOptionsIds'])]
    for section in ('optionTexts','rowTexts','comboValues'):
        mappings[section]=[r for r in mappings[section] if r['modOptionsId'] not in owned]
    mappings['titles'].append({'modOptionsIds':['isometricnomore'],'sourceNames':['Project Viewpoint - Isometric No More'],'zhCN':'视角：不再等距',
        'source':'Workshop 3819166046 / Project Viewpoint - Isometric No More 0.1.18'})
    records=[]
    for page_id,(wid,folder,lua,title,zh_title) in PAGES.items():
        page=extract(page_id);slug={'FishingView':'Fishing','ViewpointRollingHills':'RollingHills'}[page_id]
        base={'modOptionsId':page_id,'workshopId':wid,'source':'Workshop '+wid+' / '+title,
              'sourceFile':str(page['path'].relative_to(UP/wid)).replace('\\','/')}
        mappings['titles'].append({'modOptionsIds':[page_id],'sourceNames':[title],'zhCN':zh_title,'source':base['source']})
        records.append(dict(page=page_id,kind='page-title',source=title,translation=zh_title,status='reviewed'))
        counters={'title':0,'description':0}
        for kind,source in page['rows']:
            counters[kind]+=1;zh=ZH[source]
            key='UI_LaoYu_%s_%s_%d'%(slug,'Group' if kind=='title' else 'Description',counters[kind])
            mappings['rowTexts'].append(dict(base,rowType=kind,sourceValue=source,translationKey=key,zhCN=zh))
            records.append(dict(page=page_id,kind='row-'+kind,source=source,translation=zh,status='reviewed'))
        for option in page['options']:
            fields={}
            for field in ('name','tooltip'):
                if option[field]:
                    fields[field]={'sourceValue':option[field],'zhCN':ZH[option[field]]}
                    records.append(dict(page=page_id,kind='option-'+field,option=option['id'],source=option[field],translation=ZH[option[field]],status='reviewed'))
            mappings['optionTexts'].append(dict(base,optionId=option['id'],fields=fields))
        for option,items in page['combos'].items():
            mappings['comboValues'].append(dict(base,optionId=option,values=[{'sourceValue':s,'zhCN':ZH[s],'translationKey':'UI_LaoYu_%s_Combo_%s_%d'%(slug,option,i+1)} for i,s in enumerate(items)]))
            records+=[dict(page=page_id,kind='combo-value',option=option,source=s,translation=ZH[s],status='reviewed') for s in items]
    used={r['source'] for r in records if r['kind']!='page-title'}
    assert used==set(ZH),set(ZH)^used
    for r in records:
        assert cjk(r['translation']) and digits(r['source'])==digits(r['translation']),r['source']
        if r['kind']=='combo-value' or r['kind']=='page-title':assert not re.search('[A-Za-z]',r['translation']),r['translation']
    dump(OUT/'mod-options-reviewed.json',records)
    # --- Viewpoint settings window text drawn by the Rolling Hills JAR
    jar=UP/'3815630947/mods/ViewpointRollingHills/42/media/java/client/ViewpointRollingHills.jar'
    import zipfile
    blob=zipfile.ZipFile(jar).read('wt/rollinghills/ViewpointTerrain.class')
    for source in WINDOW:
        assert source.replace('/','/').encode() in blob or source.replace("'","\\'").encode() in blob or source.encode() in blob,source
    dump(OUT/'window-texts.json',WINDOW)
    for name in ('FishingView','ViewpointRightClick','ViewpointRollingHills','isometricnomore'):
        if name not in manifest['mod']['loadModAfter']:manifest['mod']['loadModAfter'].append(name)
    dump(ROOT/'mod_options_titles.json',mappings)
    dump(ROOT/'mod_manifest.json',manifest)
    print('addons: rightclick',len(RIGHTCLICK),'inm',len(INM_UI)+len(INM_IG),'options records',len(records),'window',len(WINDOW))

def freeze():
    """Freeze the four new targets into the existing 1.17.0 snapshot and its audit inventory (the audit script never overwrites evidence)."""
    import hashlib
    from audit_upstream_update import selected
    snapshot=ROOT/'build/workshop-snapshot-1.17.0';report=ROOT/'reports/upstream-20261019'
    inventory=read(report/'inventory.json')
    for wid in ('3814560827','3819018807','3815630947','3819166046'):
        if any(t['workshopId']==wid for t in inventory['targets']):continue
        rows=[]
        for file in sorted((UP/wid).rglob('*')):
            rel=file.relative_to(UP/wid)
            if file.is_file() and selected(rel):
                data=file.read_bytes();target=snapshot/wid/rel;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(data)
                rows.append({'file':rel.as_posix(),'sha256':hashlib.sha256(data).hexdigest()})
        dump(report/wid/'files.json',rows)
        inventory['targets'].append({'workshopId':wid,'files':len(rows),'changed':[r['file'] for r in rows],'removed':[]})
        print(wid,len(rows))
    dump(report/'inventory.json',inventory)

if __name__=='__main__':
    if sys.argv[1:]==['freeze']:freeze()
    else:main()

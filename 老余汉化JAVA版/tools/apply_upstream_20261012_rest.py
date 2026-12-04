"""Second half of the 2026-10-12 update: QOL, ADS 1.7.5, Parkour, Advanced Throwables 1.4.0, Tile Fix 1.3 and the version bump."""
import re,sys
from pathlib import Path
from apply_upstream_20261012 import ROOT,SNAP,read,dump,files,update_keys,rel
from prepare_pzopt import TOKEN,decode
from prepare_ads import key as ads_key

QOL_UP=Path('E:/Steam/steamapps/workshop/content/108600/3811256204/mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua')
QOL_CLASSIC="Removes the new follow-camera float, sets Viewpoint's Camera motion to Off (default Medium) and disables automatic shoulder swap. Your previous values are restored when turned off."
QOL_CONTAINERS_NATIVE='Tap to toggle between the aimed container and every container within reach; hold to store your inventory into the open or aimed container (default [).'
QOL_CONTAINERS_FALLBACK='Tap to toggle between the aimed container and every container within reach; hold to store all (default [).'
QOL_OLD_NATIVE=QOL_CONTAINERS_NATIVE.replace('[)',';)')
QOL_OLD_FALLBACK=QOL_CONTAINERS_FALLBACK.replace('[)',';)')
QOL_LOG_OLD="[ProjectViewpointQOL] Viewpoint Advanced Movement detected: Auto-Walk shortcut moved to Right Alt (Left Alt is free look)."
QOL_LOG_NEW=["[ProjectViewpointQOL] Viewpoint Advanced Movement detected: Auto-Walk shortcut moved to Right Alt (Left Alt is the game's Sprint again in VPAM 1.3.3).",
  '[ProjectViewpointQOL] Classic camera: Camera motion set to Off.','[ProjectViewpointQOL] Classic camera: automatic shoulder swap turned off.',
  '[ProjectViewpointQOL] Classic camera off: previous camera motion and shoulder swap restored.',
  '[ProjectViewpointQOL] All Containers key moved from ; to [ (Viewpoint 0.1.6 uses ; for the shoulder swap).']
QOL_KEYS=['classicCamera','keys.cursor','keys.shoulderSwap','keys.cameraBehind','keys.freeLook']

def qol(manifest):
    target=manifest['targets']['ProjectViewpointQOL'];old=(ROOT/target['reviewFile']).parent;new=ROOT/'translation_reviews/viewpoint-qol-20261012'
    assert old.name=='viewpoint-qol-20261011'
    rows=read(old/'records-reviewed.json');ui=read(ROOT/target['sourceDir']/'UI.json');native=read(old/'native-reviewed.json')
    gone={QOL_OLD_NATIVE,QOL_OLD_FALLBACK,QOL_LOG_OLD,'freeLook'}
    assert sum(r['source'] in gone for r in rows)==4
    for r in rows:
        if r['source'] in gone:
            ui.pop('UI_LaoYu_QOL_'+f"{r['id']:04d}",None);native.pop(r['source'],None)
    rows=[r for r in rows if r['source'] not in gone];state={'next':max(r['id'] for r in rows)+1}
    def add(source,translation,reason,native_flag=False):
        row=dict(id=state['next'],source=source,locations=[],translation=translation,status='reviewed',reason=reason,native=native_flag)
        rows.append(row)
        if translation is not None:
            name='UI_LaoYu_QOL_'+f"{row['id']:04d}";ui[name]=translation
            if native_flag:native[source]=name
        state['next']+=1
    shown='当前界面文字，仅转换显示；保留模式、按键和参数。'
    add('Classic camera (less sway)','经典镜头（减少晃动）',shown,True)
    add(QOL_CLASSIC,'移除新版跟随镜头的漂浮感，将 Viewpoint 的“镜头运动”设为关闭（默认为中），并禁用自动切换肩侧。关闭本选项后，会恢复你之前的设置。',shown,True)
    add(QOL_CONTAINERS_NATIVE,'短按可在瞄准容器与互动范围内所有容器之间切换；长按可将背包物品存入已打开或瞄准的容器，默认[键。',shown,True)
    add(QOL_CONTAINERS_FALLBACK,'短按切换瞄准容器与互动范围内所有容器；长按全部存入，默认[键。',shown)
    for s in QOL_LOG_NEW:add(s,None,'诊断日志保持原样。')
    for s in QOL_KEYS:add(s,None,'设置键或 Viewpoint 按键标识，保持原样。')
    dump(new/'records-reviewed.json',rows);dump(new/'native-reviewed.json',native)
    text=QOL_UP.read_text(encoding='utf-8-sig');masked=TOKEN.sub(lambda m:' '*len(m.group()),text);options=[]
    for m in re.finditer(r'page:add(TickBox|KeyBind|Slider)\(',text):
        depth=1
        for end in range(m.end(),len(masked)):
            if masked[end]=='(':depth+=1
            elif masked[end]==')':
                depth-=1
                if depth==0:break
        strings=[decode(t.group()) for t in TOKEN.finditer(text[m.end():end]) if not t.group().startswith('--')]
        options.append({'id':strings[0],'kind':m.group(1),'name':strings[1],'tooltip':strings[-1] if len(strings)>2 else None})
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
    target.update(reviewFile=rel(new/'records-reviewed.json'),upstreamVersion='workshop-20261012')
    print('QOL options',len(options),'UI keys',len(ui),'native',len(native))

ADS_ID='3812612054'
ADS_HIP_OLD="Shots from the hip go somewhere inside a cone that depends on the weapon (wide for snipers and machine guns, tight for pistols), grows while moving or running and shrinks with Aiming skill. Aim down the sights to hit at range. Works with Viewpoint True Ballistics."
ADS_HIP_NEW=ADS_HIP_OLD+" Not added while Viewpoint's own 'Gunplay Rework (0.1.6)' setting is on: its aim ring already spreads hip fire."
ADS_HIP_ZH='腰射的子弹会散布在由武器决定的锥形范围内（狙击枪和机枪较宽，手枪较窄）。移动或奔跑时范围变大，瞄准技能越高则越小。射击远处目标时应开镜瞄准。可与Viewpoint True Ballistics配合使用。启用Viewpoint自带的“枪械操作重制（0.1.6）”设置时不再叠加：其瞄准环已经会让腰射散布。'
# Texts shown on the "Recoil & ADS" page of Viewpoint's own settings window (Options.java); the older Settings > Mods text stays for the fallback page.
ADS_WINDOW={
 'Recoil & ADS':'后坐力与开镜瞄准','Keys/Recoil & ADS':'按键/后坐力与开镜瞄准',
 'Aiming':'瞄准','Handling':'操控手感','Weapon presence':'武器实体碰撞',
 'Hip fire; ADS key toggles sights':'腰射；开镜键切换瞄具',
 "Scales the view climb and the visible gun kick. Above 0, Viewpoint's own camera recoil and weapon recoil are replaced by this mod's.":'调整视野上抬和枪械后坐动作的幅度。大于 0 时，Viewpoint 自带的镜头后坐力和武器后坐力会被本模组的后坐力取代。',
 "Scopes show their magnified view inside the scope's glass, and red dots / holo sights show the world clearly through their window with the lit reticle, while the rest of the screen, the gun and your hands stay normal. Renders the world a second time while aiming through an optic, so it costs some frame rate. Off: magnified scopes magnify the whole first-person view behind a lens mask. If it ever fails it switches itself off and the classic view is used.":
  '瞄准镜在镜片内显示放大后的视野，红点／全息瞄具则在窗口内清晰显示场景与发光分划，而画面其余部分、枪械和双手保持正常。通过光学瞄具瞄准时，会再次渲染场景，因此会损失一些帧率。关闭后，高倍瞄准镜会在镜片遮罩后放大整个第一人称画面。若画中画出现故障，会自动关闭并改用传统视野。',
 'ADS key (hold / toggle modes)':'开镜键（按住／切换模式）',
 "Used by the 'Hold the ADS key' and 'ADS key toggles sights' modes.":'用于“瞄准时按住开镜键”和“腰射；开镜键切换瞄具”两种模式。',
 'Scope zoom in':'提高瞄准镜倍率','Scope zoom out':'降低瞄准镜倍率',
 'Optional key, as well as the mouse wheel.':'可选按键，与鼠标滚轮并用。',
 'Open the ADS calibrator (developer mode)':'打开开镜校准器（开发者模式）',
 'Opens the calibration window while developer / calibration mode is on.':'开发者／校准模式开启时，打开校准窗口。',
}

def ads(manifest):
    target=manifest['targets']['ProjectViewpointADS'];old=read(ROOT/target['reviewFile']);folder=ROOT/'translation_reviews/viewpoint-ads-20261012'
    assert target['reviewFile'].endswith('viewpoint-ads-20261011/records-reviewed.json')
    rows=[dict(r) for r in old];hip=[r for r in rows if r['source']==ADS_HIP_OLD];assert len(hip)==1
    hip[0].update(source=ADS_HIP_NEW,translation=ADS_HIP_ZH)
    have={r['source'] for r in rows}
    for source,translation in ADS_WINDOW.items():
        assert source not in have,source
        rows.append(dict(key=ads_key(source),source=source,delivery='catalog',translation=translation,status='reviewed'))
    assert len({r['key'] for r in rows})==len(rows)
    dump(folder/'records-reviewed.json',rows)
    dump(folder/'cleanup.json',{'removed_records':[],'changed_records':[{'old':ADS_HIP_OLD,'new':ADS_HIP_NEW}]})
    settings=read(ROOT/'translation_reviews/viewpoint-ads-20261011/options-source.json')
    for option in settings['options']:
        if option['id']=='hipSpread':
            option['tooltip']=ADS_HIP_NEW;option['call']=option['call'].replace(ADS_HIP_OLD,ADS_HIP_NEW);assert ADS_HIP_NEW in option['call']
    dump(folder/'options-source.json',settings)
    ui={r['key']:r['translation'] for r in rows if r['delivery']=='catalog'}
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    mappings=read(ROOT/'mod_options_titles.json')
    hit=[r for r in mappings['optionTexts'] if r['modOptionsId']=='ProjectViewpointADS' and r['optionId']=='hipSpread'];assert len(hit)==1
    hit[0]['fields']['tooltip']={'sourceValue':ADS_HIP_NEW,'zhCN':ADS_HIP_ZH}
    dump(ROOT/'mod_options_titles.json',mappings)
    jar=SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/java/client/ProjectViewpointADS.jar'
    target.update(upstreamVersion='1.7.5',reviewFile=rel(folder/'records-reviewed.json'),upstreamJar=str(jar))
    dump(folder/'upstream-files.json',files(SNAP/ADS_ID))
    print('ADS rows',len(rows),'catalog keys',len(ui))

PARKOUR_TITLE_OLD='Keys and view (the moves, falls, slips, roofs, FPS mode and the Parkour skill are in the Sandbox options)'
PARKOUR_TITLE_NEW='Keys (the moves, falls, slips, roofs, FPS mode and the Parkour skill are in the Sandbox options)'
PARKOUR_TITLE_ZH='按键（动作、跌落、失手、屋顶、FPS模式和跑酷技能设置位于沙盒选项中）'
PARKOUR_SHAKE_ZH=('第一人称下，滑铲射击时视野会抖动，且从滑铲中开枪时每发后坐更强（两者都随瞄准技能提高而减弱），踢击或拳击命中时也会震动。关闭后不再出现这些效果。'
                  '每发子弹自身的后坐由 Project Viewpoint 提供（控制／冲击：镜头后坐力）。本模组不会让第三人称视野晃动')

def parkour(manifest):
    old=ROOT/'translation_reviews/viewpoint-movement-20261011';new=ROOT/'translation_reviews/viewpoint-movement-20261012'
    assert manifest['targets']['ProjectViewpointParkour']['reviewFile'].startswith('translation_reviews/viewpoint-movement-20261011/')
    rows=read(old/'records-reviewed.json');wid='3811645644'
    drop={'UI_LaoYu_ModOptionsText_ProjectViewpointParkour_crosshair_Name','UI_LaoYu_ModOptionsText_ProjectViewpointParkour_crosshair_Tooltip'}|{f'UI_LaoYu_Parkour_Crosshair_{i}' for i in range(1,7)}
    assert sum(r['key'] in drop for r in rows)==len(drop)
    rows=[r for r in rows if r['key'] not in drop]
    english=read(SNAP/wid/'mods/ProjectViewpointParkour/42/media/lua/shared/Translate/EN/Sandbox.json')
    for r in rows:
        if r['key']=='UI_LaoYu_Parkour_Group_1':
            assert r['source']==PARKOUR_TITLE_OLD
            r.update(source=PARKOUR_TITLE_NEW,translation=PARKOUR_TITLE_ZH)
        if r['key']=='Sandbox_PVParkour_cameraShake_tooltip':
            r.update(source=english[r['key']],translation=PARKOUR_SHAKE_ZH)
    dump(new/'records-reviewed.json',rows)
    settings=read(old/'options-source.json');p=settings['ProjectViewpointParkour']
    p['options']=[o for o in p['options'] if o['id']!='crosshair'];p['groups']=[PARKOUR_TITLE_NEW];p['choices']=[]
    dump(new/'options-source.json',settings)
    dump(new/'cleanup.json',{'removed_records':sorted(drop),'changed_records':['UI_LaoYu_Parkour_Group_1','Sandbox_PVParkour_cameraShake_tooltip']})
    sandbox=read(ROOT/'translation_sources/Parkour/Sandbox.json');sandbox['Sandbox_PVParkour_cameraShake_tooltip']=PARKOUR_SHAKE_ZH
    dump(ROOT/'translation_sources/Parkour/Sandbox.json',sandbox)
    mappings=read(ROOT/'mod_options_titles.json');owner='ProjectViewpointParkour'
    mappings['optionTexts']=[r for r in mappings['optionTexts'] if not (r['modOptionsId']==owner and r['optionId']=='crosshair')]
    mappings['comboValues']=[r for r in mappings['comboValues'] if r['modOptionsId']!=owner]
    hits=[r for r in mappings['rowTexts'] if r['modOptionsId']==owner and r['sourceValue']==PARKOUR_TITLE_OLD];assert len(hits)==1
    hits[0].update(sourceValue=PARKOUR_TITLE_NEW,zhCN=PARKOUR_TITLE_ZH)
    dump(ROOT/'mod_options_titles.json',mappings)
    all_files=[]
    for name,id in [('ViewpointThirdPerson','3811587776'),('ViewpointSourceMovement','3811141563'),('ProjectViewpointParkour',wid)]:
        data=manifest['targets'][name];data['reviewFile']=rel(new/'records-reviewed.json');all_files+=files(SNAP/id)
        jars=sorted((SNAP/id).rglob('*.jar'))
        if jars:data['upstreamJar']=str(jars[0])        # Third Person 0.4.0 ships no JAR any more: keep the one it was verified with
        if name=='ProjectViewpointParkour':data['upstreamVersion']='workshop-20261012'
    dump(new/'upstream-files.json',all_files)
    print('Parkour rows',len(rows))

def misc(manifest):
    # Advanced Throwables 1.4.0 only changed Java code and log text; Tile Fix 1.3 only changed tile data.
    t=manifest['targets']['ViewpointAdvancedThrowables'];folder=ROOT/'translation_reviews/advanced-throwables-20261012'
    review=read(ROOT/t['reviewFile']);review['version']='1.4.0';dump(folder/'review.json',review);t['reviewFile']=rel(folder/'review.json');t['upstreamVersion']='1.4.0'
    t=manifest['targets']['ViewpointTileFix'];folder=ROOT/'translation_reviews/viewpoint-tilefix-20261012'
    review=read(ROOT/t['reviewFile']);review['version']='1.3'
    review['files']=[{'file':f['file'],'sha256':f['sha256']} for f in files(SNAP/'3814178814')];dump(folder/'review.json',review)
    t['reviewFile']=rel(folder/'review.json');t['upstreamVersion']='1.3'
    print('misc ok')

def finish(manifest):
    manifest['mod']['modversion']='1.13.0'
    manifest['upstreamAudit']={'date':'2026-10-12','snapshot':'build/workshop-snapshot-1.13.0','report':'reports/upstream-20261012/inventory.json',
                               'baselineBackup':'backups/before-1.13.0-upstream-20261012/project.zip'}
    print('manifest 1.13.0')

def main():
    manifest=read(ROOT/'mod_manifest.json')
    assert manifest['mod']['modversion']=='1.12.0'
    for step in sys.argv[1:]:
        manifest=read(ROOT/'mod_manifest.json');globals()[step](manifest);dump(ROOT/'mod_manifest.json',manifest)

if __name__=='__main__':main()

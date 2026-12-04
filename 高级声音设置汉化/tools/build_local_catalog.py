"""Incremental, fail-closed translation builder for all installed mod packages.

Existing hand-reviewed translations are retained; unknown sounds require an
explicit mapping or the source mod's music metadata, never an English fallback.
"""
from __future__ import annotations
import json
import re
import audit_local_sounds as audit
import build_gamesound_translations as g
import supplement_20260921 as supplement

EXACT = {
    'shenyin': '角色呻吟声',
    'SaddleEquip': '装备马鞍',
    'HorseGallopConcrete': '马蹄声：水泥地疾驰',
    'HorseWalkConcrete': '马蹄声：水泥地慢步',
    'HorseTrotConcrete': '马蹄声：水泥地小跑',
    'HorseGallopDirt': '马蹄声：泥地疾驰',
    'HorseWalkDirt': '马蹄声：泥地慢步',
    'HorseTrotDirt': '马蹄声：泥地小跑',
    'HorseDeath': '马叫声：死亡',
    'HorseEatingGrass': '马吃草',
    'HorseGallopTired': '马叫声：疾驰疲惫',
    'HorseIdleSnort': '马叫声：闲时打响鼻',
    'HorseMountSnort': '马叫声：上马时打响鼻',
    'HorsePain': '马叫声：疼痛',
    'HorseStressed': '马叫声：受惊',
    'LauncherFire': '榴弹发射器：发射',
    'LauncherReload': '榴弹发射器：装填',
    'AW_LOCKWOOD300_Fire_Core': 'AW LOCKWOOD300：主要枪声',
    'AW_LOCKWOOD300_Fire_Sup': 'AW LOCKWOOD300：消音枪声',
    'AW_LOCKWOOD300_Fire_NPC_Med': 'AW LOCKWOOD300：非玩家角色中距离枪声',
    'MaoMaoDianLanZhuZuiSilent': '靛蓝逐罪：静音占位音效',
    'NM_CD_Lid_Open': '光盘播放器：开盖',
    'NM_CD_Lid_Close': '光盘播放器：合盖',
    'NM_CD_In': '光盘播放器：放入光盘',
    'NM_CD_Out': '光盘播放器：取出光盘',
    'NM_CD_Play': '光盘播放器：开始播放',
    'NM_Boombox_Button_In': '便携音响：按下按钮',
    'NM_Boombox_Button_Out': '便携音响：松开按钮',
    'NM_Boombox_Button_Pop': '便携音响：按钮弹起',
    'NM_Boombox_Button_Mode': '便携音响：切换模式',
    'NM_Boombox_Play': '便携音响：开始播放',
    'NM_Boombox_Oddbolt': 'Oddbolt 便携音响：操作音效',
    'RollingRefuge_Horn': '流动避难所房车：喇叭',
    'RollingRefuge_ReversingBeeper': '流动避难所房车：倒车提示音',
    'RollingRefuge_DoorClose': '流动避难所房车：关门',
    'RollingRefuge_RoofLanding': '流动避难所房车：落到车顶',
    'RollingRefuge_LadderClimb': '流动避难所房车：攀爬梯子',
    'RollingRefuge_Horn_VehicleSilent': '流动避难所房车：喇叭静音占位音效',
    'RollingRefuge_ReversingBeeper_VehicleSilent': '流动避难所房车：倒车静音占位音效',
    'gongdeHit': '功德+1棍：击中',
    'PencilWriteSounds': '铅笔书写',
    'PenWriteSounds': '钢笔书写',
    'BatBallHit': '球棒击球',
    'VehicleJinitaimei': '车辆音效：鸡你太美',
}
CATEGORIES = {"Meiya'sCity": '美雅之城音效', **supplement.CATEGORIES}
UI = {
    'UI_P4AddictedToWeight_Options_SoundVolume_ListItem1': '关闭',
    'UI_AdvancedSoundCN_RollingRefuge_Volumes': '音量设置',
    'UI_AdvancedSoundCN_RollingRefuge_Horn': '喇叭音量',
    'UI_AdvancedSoundCN_RollingRefuge_Reversing': '倒车提示音音量',
    'UI_AdvancedSoundCN_RollingRefuge_Ladder': '爬梯音量',
    'UI_AdvancedSoundCN_RollingRefuge_RoofLanding': '车顶落地音量',
}

def source_music_names(selected, catalogs):
    names = {}
    for mod_id, directory in selected:
        if mod_id == g.SELF_ID: continue
        for path in (directory/'media/scripts').rglob('*.txt'):
            text = path.read_text(encoding='utf-8-sig',errors='replace')
            for name, body in re.findall(r'\bitem\s+(\S+)\s*\{([^{}]*)}', text):
                match = re.search(r'(?m)^\s*DisplayName\s*=\s*(.*?)\s*,?\s*$', body)
                if match:
                    names[name] = match[1].rstrip(',').strip().strip('"')
        for path in (directory/'media/lua').rglob('*.lua'):
            if 'Translate' in path.parts: continue
            text = path.read_text(encoding='utf-8-sig',errors='replace')
            # Older album builders use a sequential labels list, not explicit
            # sound/label pairs. The registered sounds use two-digit indices.
            sequence = re.search(r'trackSource\s*=\s*\{\s*soundPrefix\s*=\s*"([^"]+)"\s*,\s*labels\s*=\s*\{([^{}]*)}', text)
            if sequence:
                labels = re.findall(r'"((?:\\.|[^"\\])*)"', sequence[2])
                for index, label in enumerate(labels, 1):
                    title = catalogs['CN'].get(label) or catalogs['EN'].get(label)
                    if not title and not label.startswith(('UI_', 'IGUI_')):
                        title = re.sub(r'^\d+\s+', '', label)
                    if title:
                        names[sequence[1]+f'{index:02d}'] = f'曲目 {index:02d}：{title}'
            for label, name, number in re.findall(r'\{\s*label\s*=\s*"([^"]+)"\s*,\s*sound\s*=\s*"([^"]+)"\s*,\s*trackNumber\s*=\s*(\d+)',text):
                title = catalogs['CN'].get(label) or catalogs['EN'].get(label)
                if title: names[name] = f'曲目 {int(number):02d}：{title}'
    return names

def translate(name, categories, music):
    if name in EXACT: return EXACT[name]
    extra = supplement.translate(name)
    if extra: return extra
    match = re.fullmatch(r'CPDVoice(Male|Female)(AttackDefault|AttackHeavy|LowEffort|HighEffort)',name)
    if match:
        gender = {'Male':'男性','Female':'女性'}[match[1]]
        action = {'AttackDefault':'普通攻击','AttackHeavy':'重击','LowEffort':'轻度用力','HighEffort':'重度用力'}[match[2]]
        return f'推门模组语音：{gender}{action}'
    match = re.fullmatch(r'MDAD_Voice_(\w+)_(zh|en|ja)(?:_(yui|stacy|classic|stacy_brief|yui_brief))?', name)
    if match:
        actions = {'start':'启动','stop':'停止','blocked':'道路受阻','unstick':'脱困','handback':'交还驾驶控制','arrive':'到达目的地','detour':'绕行','nodetour':'无可用绕行路线','yield':'让行','resume':'恢复行驶','manual':'手动驾驶'}
        actions.update({'leg_next':'前往下一段路线','stopover':'中途停靠','priority':'优先前往新目标'})
        if match[1] in actions:
            actor = {None:'', 'yui':'Yui（温柔）', 'stacy':'Stacy（甜美）', 'classic':'经典（旧版语音）', 'stacy_brief':'Stacy（简洁）', 'yui_brief':'Yui（简洁）'}[match[3]]
            label = f'自动驾驶语音：{actions[match[1]]}（'+{'zh':'中文','en':'英语','ja':'日语'}[match[2]]+'）'
            return label + (' - '+actor if actor else '')
    if 'Music' in categories and name in music:
        title = music[name]
        for en, cn in {'Cassette':'盒式磁带','Vinyl':'黑胶唱片','CD':'光盘'}.items():
            title = re.sub(r'\('+en+r'\)$','（'+cn+'）',title)
        return '音乐：'+title
    raise ValueError('Needs reviewed translation: ' + name)

def main():
    packages = audit.inventory()
    selected = g.active_directories(sorted(packages),packages,g.current_game_version())
    sounds,categories,origins = audit.collect_sounds(selected)
    catalogs, _ = audit.language_catalogs(selected)
    existing = g.read_json_relaxed(g.OUTPUT)
    baseline = catalogs['CN']
    music = source_music_names(selected,catalogs)
    additions, unresolved = {}, []
    for name, cats in sorted(sounds.items()):
        key = 'GameSound_'+name
        if g.contains_han(existing.get(key,'')) or g.contains_han(baseline.get(key,'')): continue
        try: additions[key] = translate(name,cats,music)
        except ValueError: unresolved.append(name)
    for category in categories:
        key = 'GameSound_Category_'+category
        if g.contains_han(existing.get(key,'')) or g.contains_han(baseline.get(key,'')): continue
        value = CATEGORIES.get(category) or g.CATEGORY_TRANSLATIONS.get(category)
        if value: additions[key] = value
        else: unresolved.append(key)
    if unresolved:
        raise ValueError('Untranslated: '+', '.join(unresolved))
    for key,value in additions.items():
        assert g.contains_han(value) and '\ufffd' not in value and '\x00' not in value
        assert key not in existing
        assert not g.contains_han(baseline.get(key,''))
    merged = dict(existing)
    merged.update(additions)
    # The dated report remains a reviewable list even on a second build.
    if additions:
        evidence = {k: {'translation':v, 'sources': sorted(origins.get(k.removeprefix('GameSound_'),set()))} for k,v in additions.items()}
        (audit.REPORT/'本次新增译文.json').write_text(json.dumps(evidence,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    g.OUTPUT.write_text(json.dumps(dict(sorted(merged.items())),ensure_ascii=False,indent=4)+'\n',encoding='utf-8',newline='\n')
    ui_path = g.OUTPUT.with_name('UI.json')
    ui = g.read_json_relaxed(ui_path) if ui_path.exists() else {}
    for key,value in UI.items():
        if key not in ui and not g.contains_han(baseline.get(key,'')):
            ui[key] = value
    ui_path.write_text(json.dumps(ui,ensure_ascii=False,indent=4)+'\n',encoding='utf-8',newline='\n')
    for filename, prefix in [('UI.json','UI_'),('Sandbox.json','Sandbox_')]:
        path = g.OUTPUT.with_name(filename)
        values = g.read_json_relaxed(path) if path.exists() else {}
        for key,value in supplement.SETTINGS.items():
            if key.startswith(prefix) and key not in values and not g.contains_han(baseline.get(key,'')):
                values[key] = value
        path.write_text(json.dumps(values,ensure_ascii=False,indent=4)+'\n',encoding='utf-8',newline='\n')
    print(f'local_mod_ids={len(packages)} sounds={len(sounds)} categories={len(categories)} added={len(additions)} total={len(merged)} unresolved=0')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())

"""Connect the 2026-11-10 upstream changes (mod version 1.22.1): DeadWorks 1.0.4 / Nomad 0.9.2 / Dale 0.2.2, QOL family, Viewpoint 0.1.7-rc4."""
import json
import re
import sys
from pathlib import Path

from apply_upstream_20261012 import ROOT, read, dump, rel, files, update_keys
from apply_upstream_20261013 import options_of, SHOWN
from apply_upstream_20261016 import literals
from prepare_pzopt import TOKEN, decode
import rv_texts_20261110 as rv

SNAP = ROOT / 'build/workshop-snapshot-1.22.1'
cjk = lambda s: re.search(r'[㐀-鿿]', s) is not None
digits = lambda s: sorted(re.findall(r'\d+(?:[.,]\d+)*', s))
FORMAT = re.compile(r'%\d')

# ---------------------------------------------------------------- DeadWorks Vehicle Framework 1.0.4 + Nomad RV 0.9.2 + Dale RV 0.2.2
EN_DIRS = {
    'ContextMenu': ['3825724093/mods/DeadWorksVehicleFramework'],
    'IG_UI': ['3825724093/mods/DeadWorksVehicleFramework', '3820158673/mods/DeadWorksNomadRV'],
    'ItemName': ['3820158673/mods/DeadWorksNomadRV'],
    'Recipes': ['3820158673/mods/DeadWorksNomadRV'],
    'Sandbox': ['3825724093/mods/DeadWorksVehicleFramework', '3820158673/mods/DeadWorksNomadRV', '3820158673/mods/DeadWorksDaleRV'],
}


def english(category):
    result = {}
    for base in EN_DIRS[category]:
        result.update(read(SNAP / base / '42/media/lua/shared/Translate/EN' / (category + '.json')))
    return result


def rvs(manifest):
    target = manifest['targets']['ViewpointRVs']
    rows = read(ROOT / target['reviewFile'])
    review = []
    for category, table in rv.TABLES.items():
        path = ROOT / target['sourceDir'] / (category + '.json')
        catalog = read(path)
        en = english(category)
        for key, zh in table.items():
            assert key in en and key not in catalog, key
            assert cjk(zh) and digits(en[key]) == digits(zh) and FORMAT.findall(en[key]) == FORMAT.findall(zh), (key, zh)
            record = dict(category=category, key=key, source=en[key], translation=zh, status='reviewed')
            rows.append(record)
            review.append(record)
            catalog[key] = zh
        if category == 'ContextMenu':
            for key in rv.CONTEXT_MENU_GONE:
                assert key not in en and key in catalog, key
                del catalog[key]
                rows = [r for r in rows if r.get('key') != key]
        dump(path, catalog)
    # every English key of the three mods must now have a translation
    for category in rv.TABLES:
        catalog = read(ROOT / target['sourceDir'] / (category + '.json'))
        absent = sorted(set(english(category)) - set(catalog))
        assert not absent, (category, absent)
    folder = ROOT / 'translation_reviews/upstream-20261110'
    dump(folder / 'rvs-new-reviewed.json', review)
    dump(folder / 'rvs-reviewed.json', rows)
    target.update(reviewFile=rel(folder / 'rvs-reviewed.json'), frameworkVersion='1.0.4', nomadVersion='0.9.2', daleVersion='0.2.2')
    cats = {c: read(ROOT / target['sourceDir'] / (c + '.json')) for c in target['categories']}
    target.update(expectedCategoryCounts={c: len(v) for c, v in cats.items()}, expectedTotal=sum(map(len, cats.values())),
                  enKeys=sorted(k for v in cats.values() for k in v))
    print('RV keys added', len(review), 'total', target['expectedTotal'])


# ---------------------------------------------------------------- Project Viewpoint QOL family (core 0.1.7 build, Controller Support, Legacy 0.1.6)
QOL_ID = '3811256204'
MODS = SNAP / QOL_ID / 'mods'
QOL_ZH = {
    # core page
    'General': '常规',
    'Mouse Control': '鼠标控制',
    'Lock mouse when menus & windows close': '菜单与窗口关闭时锁定鼠标',
    'Locks the mouse cursor back to camera look when the last QOL-managed window, device, radial or context menu closes. Applies to keyboard/mouse input; controller mode keeps native Viewpoint cursor handling.':
        '最后一个由 QOL 管理的窗口、设备、轮盘或右键菜单关闭时，把鼠标光标锁回镜头环视。仅适用于键鼠输入；手柄模式沿用 Viewpoint 原生的光标处理。',
    'Locks the mouse back to camera look when the last QOL-managed window, device, radial or context menu closes.':
        '最后一个由 QOL 管理的窗口、设备、轮盘或右键菜单关闭时，把鼠标锁回镜头环视。',
    # Legacy 0.1.6 page (the QOL page of Viewpoint 0.1.6.1)
    'Normal walking speed while strafing': '横向移动时保持正常步速',
    'When Third-person strafing is on, walk at normal pace instead of the slower strafe animation.':
        '开启“第三人称横向移动”后，以正常步速行走，而不是较慢的横移动画。',
}
# Legacy 0.1.6 keeps the old default letter G on the shared item key (the 0.1.7 build uses Z): value is the reviewed Z wording
QOL_LEGACY_KEY = {
    'Key to apply first aid (bandage, disinfect, suture) directly from containers or inventory. Shares the Item Action key (G) by default.':
        'Key to apply first aid (bandage, disinfect, suture) directly from containers or inventory. Shares the Item Action key (Z) by default.',
    'Key to unpack ammo boxes/cartons or load magazines directly from containers. Shares the Item Action key (G) by default.':
        'Key to unpack ammo boxes/cartons or load magazines directly from containers. Shares the Item Action key (Z) by default.',
}
CONTROLLER_ZH = {
    'General,View,Hotkeys,Hotbar & Wheels,Zoom,Movement': '常规,视角,快捷键,快捷栏与轮盘,缩放,移动',
    'Controller QOL/Viewpoint 0.1.6': '手柄便捷功能/Viewpoint 0.1.6',
    'General,View,Look,Loot,Hotkeys,Hotbar & Wheels,Combat,Zoom,Movement,Viewpoint 0.1.6': '常规,视角,环视,拾取,快捷键,快捷栏与轮盘,战斗,缩放,移动,Viewpoint 0.1.6',
    "Bandage, disinfect or suture (sends QOL's first aid key, default U). Default: Left Bumper.": '包扎、消毒或缝合（发送 QOL 的急救键，默认 U）。默认：左肩键。',
    "Equips, eats, drinks or reads the targeted container item (sends QOL's contextual key, default G). Default: X.":
        '装备、食用、饮用或阅读所瞄准的容器物品（发送 QOL 的情境键，默认 G）。默认：X。',
    "Hides or shows Viewpoint's crosshair loot menu (sends QOL's loot menu toggle key, default K). Default: modifier + B.":
        '隐藏或显示 Viewpoint 的准星拾取菜单（发送 QOL 的拾取菜单开关键，默认 K）。默认：修饰键 + B。',
    "Opens or closes all nearby loot containers (sends QOL's all-containers key, default ;). Default: modifier + Right Stick click.":
        '打开或关闭附近的全部拾取容器（发送 QOL 的全部容器键，默认 ;）。默认：修饰键 + 右摇杆按下。',
    "Toggles hands-free auto-walk (sends QOL's auto-walk key, default apostrophe). Default: modifier + A.":
        "开关免手动自动行走（发送 QOL 的自动行走键，默认单引号 '）。默认：修饰键 + A。",
    "Unpacks ammo and loads magazines (sends QOL's ammo key, default R). Default: modifier + Start.":
        '拆开弹药并装填弹匣（发送 QOL 的弹药键，默认 R）。默认：修饰键 + Start。',
    "Rebinds the game's floor attack (stomp) while Viewpoint is active, so it no longer clashes with First Aid. None keeps the game's own binding (Left Bumper).":
        '在 Viewpoint 启用期间重新绑定游戏的踩踏攻击，避免与急救冲突。选“无”则保留游戏自带的绑定（左肩键）。',
}
TITLE_RE = re.compile(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)')


def qol_page(name):
    text = (MODS / name / '42/media/lua/client/ProjectViewpointQOL_Options.lua').read_text('utf-8-sig')
    options = {}
    for option in options_of(text, 'TickBox|KeyBind|Slider'):
        options.setdefault(option['id'], option)
    table = {decode(m.group()) for line in text.splitlines() if re.match(r'\s*\{\s*"[A-Za-z]+",\s*"QOL/', line) for m in TOKEN.finditer(line)}
    return options, [decode(m.group(1)) for m in TITLE_RE.finditer(text)], table


def qol(manifest):
    target = manifest['targets']['ProjectViewpointQOL']
    old = ROOT / 'translation_reviews/viewpoint-qol-20261103b'
    new = ROOT / 'translation_reviews/viewpoint-qol-20261110'
    assert (ROOT / target['reviewFile']).parent == old
    rows = read(old / 'records-reviewed.json')
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    native = read(old / 'native-reviewed.json')
    extra = read(old / 'extra-reviewed.json')
    core, core_titles, core_table = qol_page('ProjectViewpointQOL')
    legacy, legacy_titles, legacy_table = qol_page('ProjectViewpointQOLLegacy0.1.6')
    table = core_table | legacy_table
    by_source = {r['source']: r for r in rows}
    scan = literals(MODS / 'ProjectViewpointQOL')
    scan.update(literals(MODS / 'ProjectViewpointQOLLegacy0.1.6'))
    # --- sentences of the QOL pages
    zh_by = dict(QOL_ZH)
    for source, same_as in QOL_LEGACY_KEY.items():
        zh_by[source] = by_source[same_as]['translation'].replace('Z键', 'G键')
    next_id = max(r['id'] for r in rows) + 1
    added = []
    for source, zh in zh_by.items():
        assert source not in by_source and source in scan, source
        assert cjk(zh) and digits(source) == digits(zh), (source, zh)
        locations = [{'file': str(p.relative_to(MODS)), 'line': n, 'context': ''} for p, n in scan[source][:2]]
        row = dict(id=next_id, source=source, locations=locations, translation=zh, status='reviewed', reason=SHOWN, native=False)
        key = 'UI_LaoYu_QOL_%04d' % next_id
        ui[key] = zh
        if source in table:
            row['native'] = True
            native[source] = key
        rows.append(row)
        by_source[source] = row
        added.append(source)
        next_id += 1
    # every option name and tooltip of both pages must now have a sentence
    for page in (core, legacy):
        for option in page.values():
            for field in ('name', 'tooltip'):
                assert not option[field] or by_source.get(option[field], {}).get('translation'), option[field]
    # --- Mod Options page: the 0.1.7 build is the main wording; Legacy 0.1.6 differs in a few sentences (variant entries)
    mappings = read(ROOT / 'mod_options_titles.json')
    page_id = 'ProjectViewpointQOL'
    mappings['optionTexts'] = [r for r in mappings['optionTexts'] if r['modOptionsId'] != page_id or r['optionId'].startswith('additionalFeatures')]
    base = {'modOptionsId': page_id, 'workshopId': QOL_ID, 'source': 'Workshop 3811256204 / Project Viewpoint QOL',
            'sourceFile': 'mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua'}
    for option in core.values():
        fields = {k: {'sourceValue': option[k], 'zhCN': by_source[option[k]]['translation']} for k in ('name', 'tooltip') if option[k]}
        mappings['optionTexts'].append(dict(base, optionId=option['id'], fields=fields))
    variants = []
    legacy_base = dict(base, source='Workshop 3811256204 / Project Viewpoint QOL Legacy 0.1.6',
                       sourceFile='mods/ProjectViewpointQOLLegacy0.1.6/42/media/lua/client/ProjectViewpointQOL_Options.lua', variant='legacy')
    for option in legacy.values():
        # options only Legacy has get a plain entry; shared ids with another wording get a variant entry
        shared = option['id'] in core
        fields = {k: {'sourceValue': option[k], 'zhCN': by_source[option[k]]['translation']}
                  for k in ('name', 'tooltip') if option[k] and (not shared or option[k] != core[option['id']][k])}
        if fields:
            entry = dict(legacy_base, optionId=option['id'], fields=fields)
            if not shared:
                del entry['variant']
            mappings['optionTexts'].append(entry)
            variants.append(option['id'])
    # title rows (a title stays while one of the two pages still draws it)
    shown_titles = set(core_titles) | set(legacy_titles)
    kept = [r for r in mappings['rowTexts'] if not (r['modOptionsId'] == page_id and r['rowType'] == 'title'
                                                   and r['sourceValue'] not in shown_titles and r['sourceValue'] != 'Additional Features')]
    have = {r['sourceValue'] for r in kept if r['modOptionsId'] == page_id and r['rowType'] == 'title'}
    numbers = [int(r['translationKey'].rsplit('_', 1)[1]) for r in mappings['rowTexts'] if r['modOptionsId'] == page_id and r['rowType'] == 'title']
    for title in sorted(shown_titles - have):
        numbers.append(max(numbers) + 1)
        kept.append(dict(base, rowType='title', sourceValue=title, zhCN=by_source[title]['translation'], translationKey='UI_LaoYu_QOL_Title_%d' % numbers[-1]))
    mappings['rowTexts'] = kept
    assert shown_titles <= {r['sourceValue'] for r in kept if r['modOptionsId'] == page_id and r['rowType'] == 'title'}
    dump(ROOT / 'mod_options_titles.json', mappings)
    # --- Controller Support (current build and the Legacy page): Viewpoint's settings window draws these through its display bank
    index = max(int(r['key'].rsplit('_', 1)[1]) for r in extra)
    viewpoint_known = {r['source'] for r in read(ROOT / manifest['targets']['Viewpoint']['reviewFile'])['records']}
    new_extra = []
    for source, zh in CONTROLLER_ZH.items():
        assert source not in native and source not in viewpoint_known, source
        assert cjk(zh) and digits(source) == digits(zh), (source, zh)
        index += 1
        key = 'UI_LaoYu_QOLExtra_%04d' % index
        ui[key] = zh
        native[source] = key
        record = dict(mod='Controller Support', key=key, source=source, translation=zh, status='reviewed')
        extra.append(record)
        new_extra.append(record)
    dump(new / 'records-reviewed.json', rows)
    dump(new / 'native-reviewed.json', native)
    dump(new / 'extra-reviewed.json', extra)
    dump(new / 'options-reviewed.json', {'options': list(core.values()), 'titles': core_titles,
                                         'legacyVariants': {i: legacy[i] for i in variants}})
    dump(new / 'upstream-files.json', sum((files(MODS / name) for name in
                                          ('ProjectViewpointQOL', 'ProjectViewpointQOLControllerSupport', 'ProjectViewpointQOLLegacy0.1.6')), []))
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    update_keys(target, {'UI': ui})
    target.update(reviewFile=rel(new / 'records-reviewed.json'), upstreamVersion='workshop-20261110', controllerSupportVersion='workshop-20261110',
                  legacyVersion='workshop-20261110')
    print('QOL: sentences', len(added), 'legacy variants', variants, 'controller texts', len(new_extra), 'catalog', len(ui), 'native', len(native))


# ---------------------------------------------------------------- Viewpoint 0.1.7-rc4 (preview) on top of the rc2 catalog
PREVIEW = 'build/upstream-vp-0.1.7-rc4'
FORMAT_SPEC = re.compile(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]')


def jar_texts(jar):
    import zipfile
    from viewpoint_classfile import references
    found = set()
    with zipfile.ZipFile(jar) as archive:
        for name in archive.namelist():
            if name.endswith('.class'):
                found.update(value.replace('\x01', '%s') for value in references(archive.read(name))[1])
    return found


def viewpoint(manifest):
    import vp_rc4_texts as vp4
    target = manifest['targets']['Viewpoint']
    old = ROOT / target['reviewFile']
    new = ROOT / 'translation_reviews/viewpoint-0.1.7-rc4-20261110'
    review = read(old)
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    known = {r['source'] for r in review['records']}
    in_jar = jar_texts(ROOT / PREVIEW / 'Viewpoint.jar')
    numbers = [int(m.group(1)) for r in review['records'] for m in [re.fullmatch(r'UI_LaoYu_Viewpoint_(\d{4})', r['key'])] if m]
    next_id = max(numbers) + 1
    added = []
    for source, zh in vp4.JAVA.items():
        assert source in in_jar, source
        assert source not in known, source
        assert cjk(zh) and digits(source) == digits(zh) and FORMAT_SPEC.findall(source) == FORMAT_SPEC.findall(zh), (source, zh)
        key = 'UI_LaoYu_Viewpoint_%04d' % next_id
        next_id += 1
        origin = 'Viewpoint 0.1.7-rc4 jar concat' if '%s' in source else 'Viewpoint 0.1.7-rc4 jar display/settings'
        added.append(dict(key=key, source=source, translation=zh, status='reviewed', origin=origin))
        ui[key] = zh
    review['records'] += added
    by_source = {r['source']: r['key'] for r in review['records']}
    # keybinds shown in Options > Keybinds
    bindings = read(ROOT / 'mod_options_titles.json')
    existing = {b['id'] for b in review['keybinds']}
    keybinds = [dict(id=i, source=s, key=by_source[s]) for i, s in vp4.KEYBINDS if i not in existing]
    review['keybinds'] += keybinds
    bindings['displayOnlyKeybinds'] += keybinds
    dump(ROOT / 'mod_options_titles.json', bindings)
    # Lua-drawn texts: appended to the data file that LaoYu_VpHandsLocalization.lua reads
    lua_path = ROOT / 'Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_VpHandsData.lua'
    lua = lua_path.read_text('ascii').splitlines()
    split = lua.index('LaoYuVpHandsPatterns = {')
    texts, patterns = lua[:split - 1], lua[split:-1]
    assert texts[0] == 'LaoYuVpHandsText = {' and lua[split - 1] == '}' and lua[-1] == '}'
    have_text = {line.split('] = ')[0].strip()[1:] for line in texts[1:]}
    number = len(texts) - 1
    pattern_number = len(patterns)
    for source, zh in vp4.LUA.items():
        assert json.dumps(source) not in have_text, source
        number += 1
        key = 'UI_LaoYu_VpHands_%04d' % number
        ui[key] = zh
        texts.append('    [%s] = %s,' % (json.dumps(source), json.dumps(key)))
        review['luaDisplay'].append(dict(key=key, source=source, translation=zh, status='reviewed'))
    for prefix, pattern, zh in vp4.LUA_PATTERNS:
        assert len(re.findall(r'(?<!%)\(', pattern)) == len(re.findall(r'%s', zh)), pattern
        pattern_number += 1
        key = 'UI_LaoYu_VpHands_P%02d' % pattern_number
        ui[key] = zh
        patterns.append('    { %s, %s, %s },' % (json.dumps(prefix), json.dumps(pattern), json.dumps(key)))
        review['luaDisplay'].append(dict(key=key, source=pattern, translation=zh, status='reviewed'))
    lua_path.write_text('\n'.join(texts + ['}'] + patterns + ['}']) + '\n', encoding='ascii', newline='\n')
    review.update(previewVersion='0.1.7-rc4')
    review['compatibleVersions'] = sorted(set(review['compatibleVersions']) | {'0.1.7-rc4', '0.1.6.2'})
    dump(new / 'review.json', review)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    update_keys(target, {'UI': ui})
    dump(ROOT / 'tests/test_data/viewpoint_en_keys.json', sorted(ui))
    target.update(reviewFile=rel(new / 'review.json'), previewVersion='0.1.7-rc4', previewJar=PREVIEW + '/Viewpoint.jar')
    print('Viewpoint rc4: records added', len(added), 'total', len(review['records']), 'UI keys', len(ui), 'lua texts', len(vp4.LUA), 'patterns', len(vp4.LUA_PATTERNS))


def viewpoint_line(manifest):
    """The pad-binding hint sentence on its own line (the tooltip is translated line by line)."""
    import vp_rc4_texts as vp4
    target = manifest['targets']['Viewpoint']
    path = ROOT / target['reviewFile']
    review = read(path)
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    source = [s for s in vp4.JAVA if s.startswith('Click its button') and '%s' not in s][0]
    assert source not in {r['source'] for r in review['records']}
    next_id = max(int(m.group(1)) for r in review['records'] for m in [re.fullmatch(r'UI_LaoYu_Viewpoint_(\d{4})', r['key'])] if m) + 1
    key = 'UI_LaoYu_Viewpoint_%04d' % next_id
    review['records'].append(dict(key=key, source=source, translation=vp4.JAVA[source], status='reviewed', origin='Viewpoint 0.1.7-rc4 jar display/settings'))
    ui[key] = vp4.JAVA[source]
    dump(path, review)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    update_keys(target, {'UI': ui})
    dump(ROOT / 'tests/test_data/viewpoint_en_keys.json', sorted(ui))
    print('line record', key, 'UI keys', len(ui))


def main():
    for step in sys.argv[1:]:
        manifest = read(ROOT / 'mod_manifest.json')
        globals()[step](manifest)
        dump(ROOT / 'mod_manifest.json', manifest)


if __name__ == '__main__':
    main()

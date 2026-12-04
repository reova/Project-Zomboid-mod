"""Connect the 2026-11-03 upstream changes (the mod version stays 1.21.1): QOL, True Weathers & Lighting 3.21.4, Interface 0.14.0, DeadWorks framework 1.0.3."""
import json
import re
import shutil
import sys
from pathlib import Path

import prepare_driving_weather as prep
from apply_upstream_20261012 import ROOT, read, dump, files, update_keys, rel, hashlib
from apply_upstream_20261013 import options_of, SHOWN
from apply_upstream_20261014 import TECH_CLASS
from apply_upstream_20261016 import literals, TECH_ANY
from apply_driving_weather_20261014 import OWNED, WIPER_KEYS, placeholders, digits
from prepare_pzopt import TOKEN, decode
from tw_texts_20261103 import FRESH as TW_FRESH

SNAP = ROOT / 'build/workshop-snapshot-1.21.1'
PREV = ROOT / 'build/workshop-snapshot-1.21.0'
cjk = lambda s: re.search(r'[\u3400-\u9fff]', s) is not None

# ---------------------------------------------------------------- Project Viewpoint QOL (Hands detection, two options)
QOL_ZH = {
    'Camera': '镜头',
    'Normal walking speed while strafing': '横向移动时保持正常步速',
    'When Third-person strafing is on, walk at normal pace instead of the slower strafe animation.':
        '开启“第三人称横向移动”后，以正常步速行走，而不是较慢的横移动画。',
    'Panini projection in first person only': '仅在第一人称使用 Panini 投影',
    "Turns Viewpoint's Panini projection off in third person; first person keeps your Panini setting and strength.":
        '在第三人称下关闭 Viewpoint 的 Panini 投影；第一人称保留你设置的 Panini 开关和强度。',
    'Viewpoint Hands detected: loot, container, cursor, first-aid and wheel-camera features are handled by Viewpoint Hands. Camera extras, auto-walk and speed control remain here.':
        '检测到 Viewpoint Hands：拾取、容器、光标、急救和滚轮镜头功能改由 Viewpoint Hands 处理。镜头附加项、自动行走和速度控制仍保留在这里。',
}
QOL_DESCRIPTION = 'Viewpoint Hands detected: loot, container, cursor, first-aid and wheel-camera features are handled by Viewpoint Hands. Camera extras, auto-walk and speed control remain here.'


def qol(manifest):
    target = manifest['targets']['ProjectViewpointQOL']
    old = (ROOT / target['reviewFile']).parent
    new = ROOT / 'translation_reviews/viewpoint-qol-20261103'
    rows = read(old / 'records-reviewed.json')
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    native = read(old / 'native-reviewed.json')
    mod = 'mods/ProjectViewpointQOL'
    scan, was = literals(SNAP / '3811256204' / mod), literals(PREV / '3811256204' / mod)
    before = {r['source'] for r in rows}
    fresh = sorted(set(scan) - set(was))
    assert not set(was) - set(scan) and len(fresh) == 20 and not set(fresh) & before, fresh
    opt = (SNAP / '3811256204' / mod / '42/media/lua/client/ProjectViewpointQOL_Options.lua').read_text('utf-8-sig')
    table = {decode(m.group()) for line in opt.splitlines() if re.match(r'\s*\{\s*"[A-Za-z]+",\s*"QOL/', line) for m in TOKEN.finditer(line)}
    next_id = max(r['id'] for r in rows) + 1
    for source in fresh:
        zh = QOL_ZH.get(source)
        locations = [{'file': str(p.relative_to(SNAP / '3811256204' / mod)), 'line': n, 'context': ''} for p, n in scan[source][:2]]
        row = dict(id=next_id, source=source, locations=locations, translation=zh, status='reviewed', reason=SHOWN if zh else TECH_ANY, native=False)
        if zh:
            name = 'UI_LaoYu_QOL_%04d' % next_id
            ui[name] = zh
            if source in table:
                row['native'] = True
                native[source] = name
        rows.append(row)
        next_id += 1
    assert set(QOL_ZH) <= {r['source'] for r in rows}
    dump(new / 'records-reviewed.json', rows)
    dump(new / 'native-reviewed.json', native)
    options = options_of(opt, 'TickBox|KeyBind|Slider')
    titles = [decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)', opt)]
    prev = read(old / 'options-reviewed.json')
    assert titles == prev['titles'][:3] + ['Camera'] + prev['titles'][3:] or titles == prev['titles'] + ['Camera'] or set(titles) == set(prev['titles']) | {'Camera'}, titles
    assert sorted(o['id'] for o in options) == sorted([o['id'] for o in prev['options']] + ['paniniFirstPersonOnly', 'strafeNormalPace'])
    dump(new / 'options-reviewed.json', {'options': options, 'titles': titles})
    by_source = {r['source']: r['translation'] for r in rows if r['translation'] is not None}
    mappings = read(ROOT / 'mod_options_titles.json')
    mappings['optionTexts'] = [r for r in mappings['optionTexts'] if r['modOptionsId'] != 'ProjectViewpointQOL']
    base = {'modOptionsId': 'ProjectViewpointQOL', 'workshopId': '3811256204', 'source': 'Workshop 3811256204 / Project Viewpoint QOL',
            'sourceFile': 'mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua'}
    for option in options:
        fields = {k: {'sourceValue': option[k], 'zhCN': by_source[option[k]]} for k in ('name', 'tooltip') if option[k]}
        mappings['optionTexts'].append(dict(base, optionId=option['id'], fields=fields))
    qol_rows = [r for r in mappings['rowTexts'] if r['modOptionsId'] == 'ProjectViewpointQOL']
    titles_n = sum(r['rowType'] == 'title' for r in qol_rows)
    descriptions_n = sum(r['rowType'] == 'description' for r in qol_rows)
    mappings['rowTexts'].append(dict(base, rowType='title', sourceValue='Camera', zhCN=QOL_ZH['Camera'], translationKey='UI_LaoYu_QOL_Title_%d' % (titles_n + 1)))
    mappings['rowTexts'].append(dict(base, rowType='description', sourceValue=QOL_DESCRIPTION, zhCN=QOL_ZH[QOL_DESCRIPTION],
                                     translationKey='UI_LaoYu_QOL_Description_%d' % (descriptions_n + 1)))
    dump(ROOT / 'mod_options_titles.json', mappings)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    update_keys(target, {'UI': ui})
    dump(new / 'upstream-files.json', files(SNAP / '3811256204'))
    target.update(reviewFile=rel(new / 'records-reviewed.json'), upstreamVersion='workshop-20261103')
    print('QOL options', len(options), 'UI keys', len(ui), 'native', len(native), 'rows', len(rows))


# ---------------------------------------------------------------- True Weathers & Lighting 3.21.4
VERSIONS = {'ImmersiveDrivingCamera': '0.19.0', 'ViewpointTrueWeathers': '3.21.4', 'ViewpointTrueLighting': '3.21.4'}


def weather(manifest):
    old_dir = ROOT / 'translation_reviews/driving-weather-20261019'
    new_dir = ROOT / 'translation_reviews/driving-weather-20261103'
    prep.REVIEW = new_dir
    prep.UP = SNAP
    prep.PAGES = [(a, b, c, d, e, f, VERSIONS[a]) for a, b, c, d, e, f, _ in prep.PAGES]
    prep.extract()
    old = read(old_dir / 'records-reviewed.json')
    source = read(new_dir / 'records-source.json')
    pages = read(new_dir / 'pages-source.json')
    assert len(old) == 182 and len(source) == 225
    by_text = {(r['page'], r['kind'], r['source']): r for r in old}
    records, reused, fresh = [], 0, 0
    for r in source:
        prev = by_text.get((r['page'], r['kind'], r['source']))
        if prev is not None:
            translation, reused = prev['translation'], reused + 1
        else:
            translation, fresh = TW_FRESH[r['source']], fresh + 1
        records.append(dict(r, translation=translation, status='reviewed'))
    assert fresh == len(TW_FRESH) == 44 and reused == 181
    for row in records:
        assert cjk(row['translation']), row['source']
        assert placeholders.findall(row['source']) == placeholders.findall(row['translation']), row['source']
        assert digits(row['source']) == digits(row['translation']), (row['source'], row['translation'])
    dump(new_dir / 'records-reviewed.json', records)
    by = {}
    for r in records:
        by.setdefault(r['page'], []).append(r)
    mappings = read(ROOT / 'mod_options_titles.json')
    mappings['titles'] = [r for r in mappings['titles'] if not OWNED.intersection(r['modOptionsIds'])]
    for section in ['optionTexts', 'rowTexts', 'comboValues']:
        mappings[section] = [r for r in mappings[section] if r['modOptionsId'] not in OWNED]
    for mod_id, page in pages.items():
        rows, slug = by[mod_id], page['slug']
        base = {k: page[k] for k in ['modOptionsId', 'workshopId', 'sourceFile']}
        base['source'] = 'Workshop ' + page['workshopId'] + ' / ' + page['title'] + ' ' + page['version']
        title = next(r for r in rows if r['kind'] == 'page-title')
        mappings['titles'].append({'modOptionsIds': [mod_id], 'sourceNames': [page['title']], 'zhCN': title['translation'], 'source': base['source']})
        counters = {'title': 0, 'description': 0}
        for r in rows:
            if r['kind'] in ('row-title', 'row-description'):
                kind = r['kind'][4:]
                counters[kind] += 1
                key = 'UI_LaoYu_%s_%s_%d' % (slug, 'Group' if kind == 'title' else 'Description', counters[kind])
                mappings['rowTexts'].append(dict(base, rowType=kind, sourceValue=r['source'], translationKey=key, zhCN=r['translation']))
        for option in page['options']:
            fields = {}
            for field, kind in (('name', 'option-name'), ('tooltip', 'option-tooltip')):
                hit = [r for r in rows if r['kind'] == kind and r.get('option') == option['id']]
                if option.get(field):
                    assert len(hit) == 1 and hit[0]['source'] == option[field], (mod_id, option['id'], field)
                    fields[field] = {'sourceValue': option[field], 'zhCN': hit[0]['translation']}
            mappings['optionTexts'].append(dict(base, optionId=option['id'], fields=fields))
        for option, items in page['combos'].items():
            values = [r for r in rows if r['kind'] == 'combo-value' and r.get('option') == option]
            assert [r['source'] for r in values] == items
            mappings['comboValues'].append(dict(base, optionId=option, values=[
                {'sourceValue': r['source'], 'zhCN': r['translation'], 'translationKey': 'UI_LaoYu_%s_Combo_%s_%d' % (slug, option, i + 1)} for i, r in enumerate(values)]))
    dump(ROOT / 'mod_options_titles.json', mappings)
    wipers = {r['source']: r['translation'] for r in by['wipers']}
    assert set(wipers) == set(WIPER_KEYS)
    assert {WIPER_KEYS[s]: t for s, t in wipers.items()} == read(ROOT / 'translation_sources/DrivingWeather/UI.json')
    target = manifest['targets']['ImmersiveDrivingWeather']
    target.update(reviewFile=rel(new_dir / 'records-reviewed.json'), upstreamVersion='3.21.4')
    print('weather options', {k: len(v['options']) for k, v in pages.items()}, 'records', len(records), 'fresh', fresh)


# ---------------------------------------------------------------- Viewpoint Interface 0.14.0 (one tooltip revised)
UI_ID = '3812616893'
NESTED_OLD = 'A toolbox, bag or crate sitting in a shelf, counter, car seat or on a body is listed under it and opens where it is, the way a bag on the floor already does. Locked containers stay shut.'
NESTED_NEW = ('Single player: a toolbox, bag or crate sitting in a shelf, counter, car seat or on a body is listed under it and opens where it is, the way a bag on the floor already does. '
              'Locked containers stay shut. On a server the game does not allow reaching into them, so there they are not listed.')
NESTED_ZH = '单人游戏：放在架子、柜台、汽车座位或尸体上的工具箱、包和箱子会列在其下方，并可直接原地打开，就像地上的包一样。上锁的容器仍无法打开。在服务器上，游戏不允许伸手到它们里面，所以那里不会列出。'
UI_LOGS = {'freeForContextMenu', "another mod's right-click menu is open, so the cursor is free until it closes", 'freeForPzapi:', 'a game window (PZAPI.UI ',
           ') is open, so the cursor is free until it closes', 'ContextMenu_Drop', 'drop failed: ', 'harvestSkipped',
           'a right-click menu is open; the item actions are not read until it closes'}


def interface(manifest):
    target = manifest['targets']['ViewpointUI']
    old = ROOT / 'translation_reviews/viewpoint-interface-20261024'
    new = ROOT / 'translation_reviews/viewpoint-interface-20261103'
    assert target['reviewFile'].startswith('translation_reviews/viewpoint-interface-20261024/')
    rows = read(old / 'literal-reviewed.json')
    source = read(old / 'literal-source.json')
    by = {r['source']: r for r in rows}
    mod = SNAP / UI_ID / 'mods/ViewpointUI/42'
    scan = {}
    for path in sorted((mod / 'media/lua').rglob('*.lua')):
        text = path.read_text('utf-8-sig')
        tokens = [m for m in TOKEN.finditer(text) if not m.group().startswith('--')]
        i = 0
        while i < len(tokens):
            token = tokens[i]
            value, end = decode(token.group()), token.end()
            while i + 1 < len(tokens) and re.fullmatch(r'\s*\.\.\s*', text[end:tokens[i + 1].start()]):
                i += 1
                value += decode(tokens[i].group())
                end = tokens[i].end()
            i += 1
            if re.search('[A-Za-z]', value) and value not in by:
                context = text[text.rfind('\n', 0, token.start()) + 1:text.find('\n', end)].strip()[:300]
                scan.setdefault(value, []).append({'file': 'media/lua/' + path.relative_to(mod / 'media/lua').as_posix(),
                                                   'line': text.count('\n', 0, token.start()) + 1, 'context': context})
    assert set(scan) == UI_LOGS | {NESTED_NEW}, set(scan) ^ (UI_LOGS | {NESTED_NEW})
    next_id = max(r['id'] for r in rows) + 1
    added = []
    for text, locations in scan.items():
        zh = NESTED_ZH if text == NESTED_NEW else None
        reason = SHOWN if zh else ('游戏自带翻译键，保持原样。' if text == 'ContextMenu_Drop' else '内部标识、日志、代码模式或资源路径，非界面显示文字，保持原样。')
        row = dict(id=next_id, key='UI_LaoYu_VPInterface_%04d' % next_id, source=text, locations=locations, translation=zh, status='reviewed', reason=reason)
        rows.append(row)
        source.append({k: v for k, v in row.items() if k not in ('translation', 'status', 'reason')})
        added.append(row)
        next_id += 1
    dump(new / 'literal-reviewed.json', rows)
    dump(new / 'literal-source.json', source)
    for name in ['gear-slots-reviewed.json', 'translation.md', 'text-fields-reviewed.json', 'text-fields-source.json']:
        if (old / name).is_file():
            shutil.copyfile(old / name, new / name)
    text = (mod / 'media/lua/client/ViewpointUI/Settings.lua').read_text('utf-8-sig')
    options = options_of(text, 'TickBox|KeyBind|Slider|ComboBox')
    previous = read(old / 'options-source.json')
    # 0.14.0 no longer registers hudReset and debugWords; earlier versions still do, so the source list keeps them
    assert {o['id'] for o in options} <= {o['id'] for o in previous['options']}
    current = {o['id']: o for o in options}
    merged = [{k: current.get(p['id'], p)[k] for k in ('id', 'kind', 'name', 'tooltip')} for p in previous['options']]
    dump(new / 'options-source.json', dict(previous, options=merged))
    changed = [m['id'] for m, p in zip(merged, previous['options']) if (m['name'], m['tooltip']) != (p['name'], p['tooltip'])]
    assert changed == ['nestedLoot'], changed
    assert {p['id'] for p in previous['options']} - set(current) == {'hudReset', 'debugWords'}
    mappings = read(ROOT / 'mod_options_titles.json')
    hit = [r for r in mappings['optionTexts'] if r['modOptionsId'] == 'VPInterface' and r['optionId'] == 'nestedLoot']
    assert len(hit) == 1 and hit[0]['fields']['tooltip']['sourceValue'] == NESTED_OLD
    hit[0]['fields']['tooltip'] = {'sourceValue': NESTED_NEW, 'zhCN': NESTED_ZH}
    dump(ROOT / 'mod_options_titles.json', mappings)
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    for r in added:
        if r['translation'] is not None:
            ui[r['key']] = r['translation']
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    update_keys(target, {'UI': ui})
    # the audit leaves out `source` folders, but the Interface's own Lua test fixtures live there
    live_source = Path('E:/Steam/steamapps/workshop/content/108600') / UI_ID / 'mods/ViewpointUI/source'
    if live_source.is_dir() and not (SNAP / UI_ID / 'mods/ViewpointUI/source').exists():
        shutil.copytree(live_source, SNAP / UI_ID / 'mods/ViewpointUI/source')
    dump(new / 'upstream-files.json', files(SNAP / UI_ID))
    target.update(upstreamVersion='0.14.0', reviewFile=rel(new / 'literal-reviewed.json'), currentLocalVersion='0.14.0',
                  supportedVersions=['0.13.2', '0.13.5', '0.14.0'],
                  compatibilitySnapshots=['build/workshop-snapshot-1.21.1', 'build/workshop-snapshot-1.21.0', 'build/workshop-snapshot-1.20.0'])
    print('Interface rows', len(rows), 'added', len(added), 'catalog', len(ui))


# ---------------------------------------------------------------- DeadWorks Vehicle Framework 1.0.3 (+ Nomad RV 0.9.1, Dale RV 0.2.1)
DWVF_ZH = {
    'IGUI_DWVF_Legacy': '旧版（Legacy）房车代码仍在与 DeadWorks Vehicle Framework 同时运行，车厢会出现异常（漂浮、无法进入）。'
                        '请完全退出游戏，只开启新的房车模组后重新启动。专用服务器还需要从服务器启动设置中移除旧的 GridRV.jar 那一行。',
}


def framework(manifest):
    target = manifest['targets']['ViewpointRVs']
    rows = read(ROOT / target['reviewFile'])
    path = ROOT / target['sourceDir'] / 'IG_UI.json'
    catalog = read(path)
    english = read(SNAP / '3825724093/mods/DeadWorksVehicleFramework/42/media/lua/shared/Translate/EN/IG_UI.json')
    review = []
    for key, translation in DWVF_ZH.items():
        assert key in english and key not in catalog and digits(english[key]) == digits(translation)
        record = dict(category='IG_UI', key=key, source=english[key], translation=translation, status='reviewed')
        rows.append(record)
        review.append(record)
        catalog[key] = translation
    folder = ROOT / 'translation_reviews/upstream-20261103'
    dump(folder / 'framework-reviewed.json', review)
    dump(folder / 'rvs-reviewed.json', rows)
    dump(path, catalog)
    target.update(reviewFile=rel(folder / 'rvs-reviewed.json'), frameworkVersion='1.0.3', nomadVersion='0.9.1', daleVersion='0.2.1')
    cats = {c: read(ROOT / target['sourceDir'] / (c + '.json')) for c in target['categories']}
    target.update(expectedCategoryCounts={c: len(v) for c, v in cats.items()}, expectedTotal=sum(map(len, cats.values())),
                  enKeys=sorted(k for v in cats.values() for k in v))
    print('framework key added', list(DWVF_ZH))


# ---------------------------------------------------------------- Viewpoint 0.1.7-rc2 (preview, ahead of the Workshop release)
PREVIEW = 'build/upstream-vp-0.1.7-rc2'
VP_NEW_KEYS = [('keys.inventory', 'Inventory screen'), ('keys.lootPlace', 'Loot menu: place'), ('keys.groundMode', 'Ground mode on or off'),
               ('keys.furnitureMode', 'Furniture mode: next mode'), ('keys.profiler', 'Profiler')]
# Lua-drawn texts of the new inventory screen, pad prompts and radial modes (LaoYu_VpHandsLocalization.lua applies them where they are drawn)
VP_LUA = {
    'Equipment': '装备', 'Vicinity': '周边', 'Close': '关闭', 'Tabs': '标签页', 'Split across': '拆分后转移', 'Choose': '选择', 'Unchoose': '取消选择',
    'Cancel action': '取消动作', 'Close details': '关闭详情', 'Unfold': '展开', 'Fold': '折叠', 'Actions': '动作', 'Select': '选中', 'Across': '转移',
    'Take off': '脱下', 'Cancel': '取消',
    'Drag: move    Shift+drag: split    Ctrl+click: across': '拖动：移动    Shift+拖动：拆分    Ctrl+点击：转移',
    'Alt+click: equip    Double-click: use    Right-click: actions': 'Alt+点击：装备    双击：使用    右键：动作',
    'Ground mode: off': '地面模式：关', 'Ground mode: on': '地面模式：开',
    'the find is gone': '该发现物已不在', 'nothing on the square': '这个格子上什么也没有', 'the squares by it are not loaded yet': '它旁边的格子尚未加载',
}
VP_LUA_PATTERNS = [('Furniture mode: ', '^Furniture mode: (.+)$', '家具模式：%s')]
# short display words that the candidate filter skips (pool names, window buttons and section paths)
VP_EXTRA = {
    'profiler': '性能分析器', 'particles': '粒子', 'grass': '草', 'Id': '标识', 'inactive': '未启用', 'Profiler##viewpoint': '性能分析器##viewpoint',
    'Cancel##consent': '取消##consent', 'Back##addon-info': '返回##addon-info', 'Back##addon-settings': '返回##addon-settings',
    'Back##shaderpack-info': '返回##shaderpack-info', 'World/Grass': '世界/草', 'World/Weather': '世界/天气', 'Debug/Sound': '调试/声音',
}


def viewpoint(manifest):
    import vp_rc2_check
    import qol_extra_texts2 as extra
    assert not set(extra.RUNTIME) & set(VP_LUA), set(extra.RUNTIME) & set(VP_LUA)
    lua_texts = dict(VP_LUA, **extra.RUNTIME)
    lua_patterns = VP_LUA_PATTERNS + [(prefix, pattern, zh) for pattern, prefix, zh in extra.RUNTIME_PATTERNS]
    target = manifest['targets']['Viewpoint']
    old = ROOT / target['reviewFile']
    new = ROOT / 'translation_reviews/viewpoint-0.1.7-rc2-20261103'
    review = read(old)
    rows, bad = vp_rc2_check.load(['vp_rc2_a', 'vp_rc2_b', 'vp_rc2_c', 'vp_rc2_d'])
    assert not bad
    rows = rows + list(VP_EXTRA.items())
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    known = {r['source']: r for r in review['records']}
    numbers = [int(m.group(1)) for r in review['records'] for m in [re.fullmatch(r'UI_LaoYu_Viewpoint_(\d{4})', r['key'])] if m]
    next_id = max(numbers) + 1
    added, kept, seen = [], [], {}
    for raw, zh in rows:
        source = raw.replace('\x01', '%s')
        if source in seen:
            assert seen[source] == zh, (source, seen[source], zh)
            continue
        seen[source] = zh
        if source in known:
            if known[source]['translation'] != zh:
                kept.append((source, known[source]['translation'], zh))
            continue
        key = 'UI_LaoYu_Viewpoint_%04d' % next_id
        next_id += 1
        origin = 'Viewpoint 0.1.7-rc2 jar concat' if raw != raw.replace('\x01', '') else 'Viewpoint 0.1.7-rc2 jar display/settings'
        added.append(dict(key=key, source=source, translation=zh, status='reviewed', origin=origin))
        ui[key] = zh
    for source, zh in VP_EXTRA.items():  # the review's own word list wins over an older, differently worded record
        if source in known and known[source]['translation'] != zh:
            known[source]['translation'] = zh
            ui[known[source]['key']] = zh
    review['records'] += added
    print('rc2 records added', len(added), 'already known', len(seen) - len(added), 'differing kept', len(kept))
    for source, was, now in kept:
        print('  kept', repr(source)[:60], was[:30], '| rc2 wanted', now[:30])
    # Lua-drawn texts: a separate list, not Java display records
    lua_keys = {}
    for i, (source, zh) in enumerate(lua_texts.items(), 1):
        key = 'UI_LaoYu_VpHands_%04d' % i
        lua_keys[source] = key
        ui[key] = zh
    pattern_rows = []
    for i, (prefix, pattern, zh) in enumerate(lua_patterns, 1):
        key = 'UI_LaoYu_VpHands_P%02d' % i
        assert len(re.findall(r'(?<!%)\(', pattern)) == len(re.findall(r'%s', zh)), pattern
        ui[key] = zh
        pattern_rows.append((prefix, pattern, key))
    review['luaDisplay'] = [dict(key=k, source=s, translation=ui[k], status='reviewed') for s, k in lua_keys.items()] +         [dict(key=k, source=pattern, translation=ui[k], status='reviewed') for p, pattern, k in pattern_rows]
    lines = ['LaoYuVpHandsText = {'] + ['    [%s] = %s,' % (json.dumps(s), json.dumps(k)) for s, k in lua_keys.items()] + ['}', 'LaoYuVpHandsPatterns = {']
    lines += ['    { %s, %s, %s },' % (json.dumps(p), json.dumps(pattern), json.dumps(k)) for p, pattern, k in pattern_rows] + ['}']
    client = ROOT / 'Contents/mods/LaoYuTranslationJava/common/media/lua/client'
    (client / 'LaoYu_VpHandsData.lua').write_text('\n'.join(lines) + '\n', encoding='ascii', newline='\n')
    # keybinds shown in Options > Keybinds
    by_source = {r['source']: r['key'] for r in review['records']}
    bindings = read(ROOT / 'mod_options_titles.json')
    existing = {b['id'] for b in review['keybinds']}
    extra = [dict(id=i, source=s, key=by_source[s]) for i, s in VP_NEW_KEYS if i not in existing]
    review['keybinds'] += extra
    bindings['displayOnlyKeybinds'] += extra
    dump(ROOT / 'mod_options_titles.json', bindings)
    review.update(previewVersion='0.1.7-rc2')
    review['compatibleVersions'] = sorted(set(review['compatibleVersions']) | {'0.1.7-rc2'})
    dump(new / 'review.json', review)
    for name in ('list.json', 'missing.json'):
        shutil.copyfile(ROOT / PREVIEW / name, new / name)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    update_keys(target, {'UI': ui})
    dump(ROOT / 'tests/test_data/viewpoint_en_keys.json', sorted(ui))
    target.update(reviewFile=rel(new / 'review.json'), previewVersion='0.1.7-rc2', previewJar=PREVIEW + '/Viewpoint.jar')
    print('Viewpoint rc2: records', len(review['records']), 'UI keys', len(ui), 'keybinds', len(review['keybinds']))


def finish(manifest):
    assert manifest['mod']['modversion'] == '1.21.1'
    manifest['upstreamAudit'] = dict(date='2026-11-03', snapshot='build/workshop-snapshot-1.21.1', report='reports/upstream-20261103/inventory.json',
                                     baselineBackup='backups/before-1.21.1-upstream-20261103/project.zip')
    print('manifest keeps 1.21.1')


def main():
    for step in sys.argv[1:]:
        manifest = read(ROOT / 'mod_manifest.json')
        globals()[step](manifest)
        dump(ROOT / 'mod_manifest.json', manifest)


if __name__ == '__main__':
    main()

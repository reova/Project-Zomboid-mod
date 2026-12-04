"""Second pass of 2026-11-03 (snapshot 1.21.1b, the mod version stays 1.21.1): QOL core delta, the split-out Additional Features and Controller Support, Isometric No More 0.1.23."""
import json
import re
import sys
from pathlib import Path

from apply_upstream_20261012 import ROOT, read, dump, files, update_keys, rel
from apply_upstream_20261013 import options_of, SHOWN
from apply_upstream_20261016 import literals, TECH_ANY
from prepare_pzopt import TOKEN, decode
import qol_extra_texts as ctl
import qol_extra_texts2 as extra

SNAP = ROOT / 'build/workshop-snapshot-1.21.1b'
PREV = ROOT / 'build/workshop-snapshot-1.21.1'
QOL = '3811256204'
MODS = SNAP / QOL / 'mods'
cjk = lambda s: re.search(r'[\u3400-\u9fff]', s) is not None
digits = lambda s: sorted(re.findall(r'\d+(?:[.,]\d+)*', s))


def display_literals(path):
    """Literals of one Lua file that carry words (the extra mods' own display texts)."""
    text = path.read_text('utf-8-sig')
    found = []
    for m in TOKEN.finditer(text):
        if not m.group().startswith('--'):
            value = decode(m.group())
            if ' ' in value and re.search('[A-Za-z]{3}', value) and not value.startswith(('[', 'media/')):
                found.append(value)
    return found


# ---------------------------------------------------------------- QOL core delta
def qol2(manifest):
    target = manifest['targets']['ProjectViewpointQOL']
    old = ROOT / 'translation_reviews/viewpoint-qol-20261103'  # the first pass of the day; this step always starts from it
    new = ROOT / 'translation_reviews/viewpoint-qol-20261103b'
    rows = read(old / 'records-reviewed.json')
    ui = {k: v for k, v in read(ROOT / target['sourceDir'] / 'UI.json').items() if not k.startswith('UI_LaoYu_QOLExtra_')}
    native = read(old / 'native-reviewed.json')
    scan, was = literals(MODS / 'ProjectViewpointQOL'), literals(PREV / QOL / 'mods/ProjectViewpointQOL')
    fresh, gone = sorted(set(scan) - set(was)), sorted(set(was) - set(scan))
    assert len(gone) == 5, (len(fresh), len(gone))
    by_source = {r['source']: r for r in rows}
    stale = [by_source[s] for s in gone if s in by_source]
    for record in stale:
        key = 'UI_LaoYu_QOL_%04d' % record['id']
        ui.pop(key, None)
        native.pop(record['source'], None)
    rows = [r for r in rows if r['source'] not in gone]
    # the two first-aid and ammo tooltips only changed their key letter (G to Z): reuse the reviewed sentences
    reused = {}
    for source in fresh:
        for prefix in ('Key to apply first aid', 'Key to unpack ammo'):
            if source.startswith(prefix):
                previous = [r for r in stale if r['source'].startswith(prefix)][0]
                reused[source] = previous['translation'].replace('G键', 'Z键')
    opt = (MODS / 'ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua').read_text('utf-8-sig')
    table = {decode(m.group()) for line in opt.splitlines() if re.match(r'\s*\{\s*"[A-Za-z]+",\s*"QOL/', line) for m in TOKEN.finditer(line)}
    zh_by = dict(extra.QOL_CORE, **reused)
    for source in ('That world action is not available in the 3D view.', 'No valid world-action target.', 'Move closer to use that world action.',
                   'This world action cannot be used on that target.'):
        zh_by[source] = extra.RUNTIME[source]
    next_id = max(r['id'] for r in rows) + 1
    for source in fresh:
        zh = zh_by.get(source)
        locations = [{'file': str(p.relative_to(MODS / 'ProjectViewpointQOL')), 'line': n, 'context': ''} for p, n in scan[source][:2]]
        row = dict(id=next_id, source=source, locations=locations, translation=zh, status='reviewed', reason=SHOWN if zh else TECH_ANY, native=False)
        if zh:
            key = 'UI_LaoYu_QOL_%04d' % next_id
            ui[key] = zh
            if source in table:
                row['native'] = True
                native[source] = key
        rows.append(row)
        next_id += 1
    missing = [s for s in zh_by if s not in {r['source'] for r in rows}]
    assert not missing, missing
    dump(new / 'records-reviewed.json', rows)
    dump(new / 'native-reviewed.json', native)
    options = options_of(opt, 'TickBox|KeyBind|Slider')
    titles = [decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)', opt)]
    prev = read(old / 'options-reviewed.json')
    assert set(titles) == set(prev['titles']) | {'3D World Actions (Experimental)'}, set(titles) ^ set(prev['titles'])
    ids = [o['id'] for o in options]
    assert set(ids) == {o['id'] for o in prev['options']} | {'closeOtherInventoryHealth', 'enableWorldActions', 'showNonWorldActions'}, set(ids) ^ {o['id'] for o in prev['options']}
    # one id can be added twice (Viewpoint 0.1.6.1 and 0.1.7 wording): keep the first call, as the page of the installed version shows it
    seen, unique = set(), []
    for option in options:
        if option['id'] not in seen:
            seen.add(option['id'])
            unique.append(option)
    dump(new / 'options-reviewed.json', {'options': unique, 'titles': titles})
    bysrc = {r['source']: r['translation'] for r in rows if r['translation'] is not None}
    mappings = read(ROOT / 'mod_options_titles.json')
    mappings['optionTexts'] = [r for r in mappings['optionTexts'] if r['modOptionsId'] != 'ProjectViewpointQOL' or r['optionId'].startswith('additionalFeatures')]
    base = {'modOptionsId': 'ProjectViewpointQOL', 'workshopId': QOL, 'source': 'Workshop 3811256204 / Project Viewpoint QOL',
            'sourceFile': 'mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua'}
    for option in unique:
        fields = {k: {'sourceValue': option[k], 'zhCN': bysrc[option[k]]} for k in ('name', 'tooltip') if option[k]}
        mappings['optionTexts'].append(dict(base, optionId=option['id'], fields=fields))
    mappings['rowTexts'] = [r for r in mappings['rowTexts'] if not (r['modOptionsId'] == 'ProjectViewpointQOL' and r['sourceValue'] in ('3D World Actions (Experimental)', 'Additional Features'))]
    qol_rows = [r for r in mappings['rowTexts'] if r['modOptionsId'] == 'ProjectViewpointQOL' and r['rowType'] == 'title']
    mappings['rowTexts'].append(dict(base, rowType='title', sourceValue='3D World Actions (Experimental)', zhCN=extra.QOL_CORE['3D World Actions (Experimental)'],
                                     translationKey='UI_LaoYu_QOL_Title_%d' % (len(qol_rows) + 1)))
    dump(ROOT / 'mod_options_titles.json', mappings)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    update_keys(target, {'UI': ui})
    dump(new / 'upstream-files.json', files(SNAP / QOL / 'mods/ProjectViewpointQOL'))
    target.update(reviewFile=rel(new / 'records-reviewed.json'), upstreamVersion='workshop-20261103b')
    print('QOL core: rows', len(rows), 'options', len(unique), 'fresh', len(fresh), 'removed', len(stale))


# ---------------------------------------------------------------- Additional Features + Controller Support
def literal_pairs(expression):
    """Two string literals of `PAF.native017 and A or B` (native, legacy), or the one plain literal twice."""
    values = [decode(m.group()) for m in TOKEN.finditer(expression) if not m.group().startswith('--')]
    return (values[0], values[1]) if 'native017' in expression and len(values) == 2 else (values[0], values[0])


def paf_rows():
    text = (MODS / 'ProjectViewpointQOLAdditionalFeatures/42/media/lua/client/PAF_30_Options.lua').read_text('utf-8-sig')
    rows = []
    for m in re.finditer(r'\{ key = "(\w+)", page = "(\w+)"', text):
        end = text.index('\n    { key', m.end()) if '\n    { key' in text[m.end():m.end() + 2500] else text.index('\n}', m.end())
        block = text[m.start():end]
        label = block[block.index('label ='):block.index('default =')]
        tip = block[block.index('tip ='):]
        native_only = 'nativeOnly = true' in block
        rows.append(dict(key=m.group(1), page=m.group(2), label=literal_pairs(label), tip=literal_pairs(tip), native_only=native_only,
                         legacy_only='legacyOnly = true' in block))
    return rows


def extra_mods(manifest):
    target = manifest['targets']['ProjectViewpointQOL']
    folder = ROOT / 'translation_reviews/viewpoint-qol-20261103b'
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    native = read(folder / 'native-reviewed.json')
    viewpoint_known = {r['source'] for r in read(ROOT / manifest['targets']['Viewpoint']['reviewFile'])['records']}
    # --- sources the translations must cover
    controller_file = MODS / 'ProjectViewpointQOLControllerSupport/42/media/lua/client/ViewpointController_Options.lua'
    controller_text = (controller_file).read_text('utf-8-sig')
    start, end = controller_text.index('local TOGGLES = {'), controller_text.index('local function viewpoint017')
    shown = set()
    for m in TOKEN.finditer(controller_text[start:end]):
        if not m.group().startswith('--'):
            value = decode(m.group())
            if ' ' in value or value.startswith('Controller QOL'):
                shown.add(value)
    tail = controller_text[controller_text.index('registerSubtabs("Controller QOL"'):]
    tail_values = [decode(m.group()) for m in TOKEN.finditer(tail[:400]) if not m.group().startswith('--')]
    shown.update(v for v in tail_values if v in ctl.CONTROLLER)
    absent = shown - set(ctl.CONTROLLER)
    assert not absent, sorted(absent)
    rows = paf_rows()
    assert len(rows) == 22, len(rows)
    paf_sources = set()
    for row in rows:
        paf_sources.update(row['label'])
        paf_sources.update(row['tip'])
    paf_sources.update(('Additional Features (Experimental)', 'Additional Features', 'QOL/Additional Features (Experimental)', 'QOL/Additional Features'))
    assert paf_sources <= set(extra.PAF), paf_sources - set(extra.PAF)
    for source, zh in list(ctl.CONTROLLER.items()) + list(extra.PAF.items()):
        assert cjk(zh) and digits(source) == digits(zh), (source, zh)
    # --- catalog and native mapping (Viewpoint's settings window draws these through its display bank)
    records = []
    index = 0
    for group, table in (('Controller Support', ctl.CONTROLLER), ('Additional Features', extra.PAF)):
        for source, zh in table.items():
            if source in native or source in viewpoint_known:
                continue
            index += 1
            key = 'UI_LaoYu_QOLExtra_%04d' % index
            ui[key] = zh
            native[source] = key
            records.append(dict(mod=group, key=key, source=source, translation=zh, status='reviewed'))
    dump(folder / 'native-reviewed.json', native)
    dump(folder / 'extra-reviewed.json', records)
    # --- Mod Options page rows that Additional Features adds to the QOL page (the wording of the installed Viewpoint decides the variant)
    mappings = read(ROOT / 'mod_options_titles.json')
    mappings['optionTexts'] = [r for r in mappings['optionTexts'] if not (r['modOptionsId'] == 'ProjectViewpointQOL' and r['optionId'].startswith('additionalFeatures'))]
    mappings['rowTexts'] = [r for r in mappings['rowTexts'] if not (r['modOptionsId'] == 'ProjectViewpointQOL' and r['sourceValue'].startswith('Additional Features'))]
    base = {'modOptionsId': 'ProjectViewpointQOL', 'workshopId': QOL, 'source': 'Workshop 3811256204 / Project Viewpoint QOL Additional Features',
            'sourceFile': 'mods/ProjectViewpointQOLAdditionalFeatures/42/media/lua/client/PAF_30_Options.lua'}
    for row in rows:
        variant = 0 if row['native_only'] else 1
        label, tip = row['label'][variant], row['tip'][variant]
        fields = {'name': {'sourceValue': label, 'zhCN': extra.PAF[label]}, 'tooltip': {'sourceValue': tip, 'zhCN': extra.PAF[tip]}}
        mappings['optionTexts'].append(dict(base, optionId=row['page'], fields=fields))
    titles = [r for r in mappings['rowTexts'] if r['modOptionsId'] == 'ProjectViewpointQOL' and r['rowType'] == 'title']
    mappings['rowTexts'].append(dict(base, rowType='title', sourceValue='Additional Features', zhCN=extra.PAF['Additional Features'],
                                     translationKey='UI_LaoYu_QOL_Title_%d' % (len(titles) + 1)))
    dump(ROOT / 'mod_options_titles.json', mappings)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    update_keys(target, {'UI': ui})
    target.update(additionalFeaturesVersion='workshop-20261103b', controllerSupportVersion='workshop-20261103b')
    print('QOL family: new catalog keys', len(records), 'additional features rows', len(rows), 'controller texts', len(ctl.CONTROLLER))


# ---------------------------------------------------------------- Isometric No More 0.1.23
INM_UI = {
    'UI_INM_pad_mode': '家具模式（按住）',
    'UI_INM_Retry': '重试 3D 交互',
    'UI_INM_RetryHelp': '集成出错后，释放当前预览并重试。已排队的动作会保留，不会重放。缺少 Java 组件时需要完全重启游戏。',
    'UI_INM_StatusReady': '就绪',
    'UI_INM_StatusStopped': '出错后已停止',
    'UI_INM_StatusDisabled': '模组已禁用',
    'UI_INM_StatusNotInGame': '载入游戏后才能检查',
    'UI_INM_StatusBridgeMissing': 'Java 组件不可用',
    'UI_INM_StatusBridgeIncompatible': 'Viewpoint API 不可用',
    'UI_INM_StatusViewInactive': '3D 视角未启用',
}
INM_IG = {
    'IGUI_INM_Mode': '家具模式（按住）',
    'IGUI_INM_InputStopped': '3D 交互因错误而停止。请打开本模组的设置并选择“重试 3D 交互”。详情见 console.txt。',
    'IGUI_INM_InputRetry': '3D 交互将重新检查。已排队的动作不会重新开始。请在本模组的设置中查看状态。',
}


def inm(manifest):
    target = manifest['targets']['IsometricNoMore']
    base = SNAP / '3819166046/mods/isometricnomore/42/media/lua/shared/Translate/EN'
    en_ui, en_ig = read(base / 'UI.json'), read(base / 'IG_UI.json')
    ui, ig = read(ROOT / target['sourceDir'] / 'UI.json'), read(ROOT / target['sourceDir'] / 'IG_UI.json')
    assert set(en_ui) - set(ui) == set(INM_UI) and set(en_ig) - set(ig) == set(INM_IG), (set(en_ui) - set(ui), set(en_ig) - set(ig))
    for table, english in ((INM_UI, en_ui), (INM_IG, en_ig)):
        for key, zh in table.items():
            assert cjk(zh) and digits(english[key]) == digits(zh), key
    ui.update(INM_UI)
    ig.update(INM_IG)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    dump(ROOT / target['sourceDir'] / 'IG_UI.json', ig)
    folder = ROOT / 'translation_reviews/viewpoint-addons-20261103b'
    old_rows = read(ROOT / target['reviewFile'])
    rows = old_rows + [dict(category='UI', key=k, source=en_ui[k], translation=v, status='reviewed') for k, v in INM_UI.items()] + \
        [dict(category='IG_UI', key=k, source=en_ig[k], translation=v, status='reviewed') for k, v in INM_IG.items()]
    dump(folder / 'inm-reviewed.json', rows)
    keys = sorted(set(ui) | set(ig))
    target.update(reviewFile=rel(folder / 'inm-reviewed.json'), upstreamVersion='0.1.23', expectedTotal=len(keys),
                  expectedCategoryCounts={'UI': len(ui), 'IG_UI': len(ig)}, enKeys=keys)
    print('INM keys', len(keys))


def finish(manifest):
    manifest['upstreamAudit'] = dict(date='2026-11-03', snapshot='build/workshop-snapshot-1.21.1b', report='reports/upstream-20261103b/inventory.json',
                                     baselineBackup='backups/before-1.21.1b-upstream-20261103b/project.zip')
    print('snapshot 1.21.1b')


def main():
    for step in sys.argv[1:]:
        manifest = read(ROOT / 'mod_manifest.json')
        globals()[step](manifest)
        dump(ROOT / 'mod_manifest.json', manifest)


if __name__ == '__main__':
    main()

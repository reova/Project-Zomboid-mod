"""Connect the 2026-11-28 upstream changes (mod version 1.24.0): QOL and Controller Support moved their item keys to N,
DeadWorks Vehicle Framework 1.0.5 (one notice), Rolling Hills 0.2.31 (its page moved under Northwake Interactive)."""
import json
import re
import shutil
import sys

from apply_upstream_20261012 import ROOT, read, dump, rel

SNAP = ROOT / 'build/workshop-snapshot-1.24.0'
cjk = lambda s: re.search(r'[㐀-鿿]', s) is not None

# (old source, new source, old translation or None, new translation or None)
QOL = [
    ("Displays an on-screen prompt ('Press U to bandage [body part]') when injured and carrying medical supplies in inventory.",
     "Displays an on-screen prompt ('Press N to bandage [body part]') when injured and carrying medical supplies in inventory.",
     None, None),
    ('Key to apply first aid (bandage, disinfect, suture) directly from containers or inventory. Shares the Item Action key (Z) by default.',
     'Key to apply first aid (bandage, disinfect, suture) directly from containers or inventory. Shares the Item Action key (N) by default.',
     '直接使用容器或背包中的物品进行急救（包扎、消毒或缝合），默认与物品动作共用Z键。',
     '直接使用容器或背包中的物品进行急救（包扎、消毒或缝合），默认与物品动作共用N键。'),
    ('Key to unpack ammo boxes/cartons or load magazines directly from containers. Shares the Item Action key (Z) by default.',
     'Key to unpack ammo boxes/cartons or load magazines directly from containers. Shares the Item Action key (N) by default.',
     '直接从容器中拆开弹药盒、整箱弹药或装填弹匣，默认与物品动作共用Z键。',
     '直接从容器中拆开弹药盒、整箱弹药或装填弹匣，默认与物品动作共用N键。'),
    ("Equips, eats, drinks or reads the targeted container item (sends QOL's contextual key, default Z). Default: X.",
     "Equips, eats, drinks or reads the targeted container item (sends QOL's contextual key, default N). Default: X.",
     '装备、食用、饮用或阅读所瞄准的容器物品（发送 QOL 的情境键，默认 Z）。默认：X。',
     '装备、食用、饮用或阅读所瞄准的容器物品（发送 QOL 的情境键，默认 N）。默认：X。'),
    ("Bandage, disinfect or suture (sends QOL's first aid key, default Z). Default: Left Bumper.",
     "Bandage, disinfect or suture (sends QOL's first aid key, default N). Default: Left Bumper.",
     '包扎、消毒或缝合（发送 QOL 的急救键，默认 Z）。默认：左肩键。',
     '包扎、消毒或缝合（发送 QOL 的急救键，默认 N）。默认：左肩键。'),
    ("Unpacks ammo and loads magazines (sends QOL's ammo key, default Z). Default: modifier + Start.",
     "Unpacks ammo and loads magazines (sends QOL's ammo key, default N). Default: modifier + Start.",
     '拆开弹药并装填弹匣（发送 QOL 的弹药键，默认 Z）。默认：修饰键 + Start。',
     '拆开弹药并装填弹匣（发送 QOL 的弹药键，默认 N）。默认：修饰键 + Start。'),
    ("Only needed when you rebind QOL's eat key away from G. Default: None (covered by Use or equip).",
     "Only needed when you rebind QOL's eat key away from N. Default: None (covered by Use or equip).",
     '只有当你把 QOL 的食用键从 G 改到别处时才需要。默认：无（已由“使用或装备”涵盖）。',
     '只有当你把 QOL 的食用键从 N 改到别处时才需要。默认：无（已由“使用或装备”涵盖）。'),
    ("Only needed when you rebind QOL's read key away from G. Default: None (covered by Use or equip).",
     "Only needed when you rebind QOL's read key away from N. Default: None (covered by Use or equip).",
     '只有当你把 QOL 的阅读键从 G 改到别处时才需要。默认：无（已由“使用或装备”涵盖）。',
     '只有当你把 QOL 的阅读键从 N 改到别处时才需要。默认：无（已由“使用或装备”涵盖）。'),
]


def rewrite(value, counts):
    """Swap the old texts for the new ones anywhere in a review document (sources, contexts, translations, native keys)."""
    if isinstance(value, dict):
        return {rewrite(k, counts): rewrite(v, counts) for k, v in value.items()}
    if isinstance(value, list):
        return [rewrite(v, counts) for v in value]
    if not isinstance(value, str):
        return value
    for i, (old, new, old_zh, new_zh) in enumerate(QOL):
        if old in value:
            counts[i] += 1
            value = value.replace(old, new)
        if old_zh and value == old_zh:
            value = new_zh
    return value


def qol(manifest):
    old_dir = ROOT / 'translation_reviews/viewpoint-qol-20261110'
    new_dir = ROOT / 'translation_reviews/viewpoint-qol-20261128'
    counts = [0] * len(QOL)
    for path in old_dir.glob('*.json'):
        dump(new_dir / path.name, rewrite(read(path), counts))
    assert all(counts), counts
    shipped = {}
    for mod in ('ProjectViewpointQOL', 'ProjectViewpointQOLControllerSupport'):
        for lua in (SNAP / '3811256204/mods' / mod / '42/media/lua/client').glob('*.lua'):
            shipped[mod] = shipped.get(mod, '') + lua.read_text('utf-8')
    for old, new, _, _ in QOL:
        assert any(new in text for text in shipped.values()) and not any(old in text for text in shipped.values()), new
    mappings = read(ROOT / 'mod_options_titles.json')
    mappings_counts = [0] * len(QOL)
    mappings = rewrite(mappings, mappings_counts)
    assert mappings_counts[:3] == [1, 1, 1], mappings_counts
    dump(ROOT / 'mod_options_titles.json', mappings)
    target = manifest['targets']['ProjectViewpointQOL']
    ui_path = ROOT / target['sourceDir'] / 'UI.json'
    ui = rewrite(read(ui_path), [0] * len(QOL))
    native = read(new_dir / 'native-reviewed.json')
    for old, new, old_zh, new_zh in QOL[3:]:
        assert ui[native[new]] == new_zh, new
    dump(ui_path, ui)
    target.update(reviewFile=rel(new_dir / 'records-reviewed.json'), upstreamVersion='workshop-20261128', controllerSupportVersion='workshop-20261128')
    print('QOL texts rewritten', counts, 'mod options', mappings_counts)


# ---------------------------------------------------------------- DeadWorks Vehicle Framework 1.0.5
DWVF = {'IGUI_DWVF_RoofCovered': '%1上方有东西挡着，上面没有空间。'}


def rvs(manifest):
    target = manifest['targets']['ViewpointRVs']
    english = read(SNAP / '3825724093/mods/DeadWorksVehicleFramework/42/media/lua/shared/Translate/EN/IG_UI.json')
    path = ROOT / target['sourceDir'] / 'IG_UI.json'
    catalog = read(path)
    rows = read(ROOT / target['reviewFile'])
    for key, zh in DWVF.items():
        assert key in english and key not in catalog, key
        assert re.findall(r'%\d', english[key]) == re.findall(r'%\d', zh) and cjk(zh), key
        catalog[key] = zh
        rows.append(dict(category='IG_UI', key=key, source=english[key], translation=zh, status='reviewed'))
    absent = sorted(k for k in english if k not in catalog)
    assert not absent, absent
    dump(path, catalog)
    folder = ROOT / 'translation_reviews/upstream-20261128'
    dump(folder / 'rvs-reviewed.json', rows)
    cats = {c: read(ROOT / target['sourceDir'] / (c + '.json')) for c in target['categories']}
    target.update(reviewFile=rel(folder / 'rvs-reviewed.json'), frameworkVersion='1.0.5', nomadVersion='0.9.3', daleVersion='0.2.3',
                  expectedCategoryCounts={c: len(v) for c, v in cats.items()}, expectedTotal=sum(map(len, cats.values())),
                  enKeys=sorted(k for v in cats.values() for k in v))
    print('RV keys', target['expectedTotal'])


# ---------------------------------------------------------------- Viewpoint Rolling Hills 0.2.31: settings path in Viewpoint's window
def rollinghills(manifest):
    path = ROOT / 'translation_reviews/viewpoint-addons-20261019/window-texts.json'
    texts = read(path)
    assert 'Northwake Interactive/Rolling Hills' not in texts
    # the publisher name stays as it is, like the other add-on publishers
    texts['Northwake Interactive/Rolling Hills'] = 'Northwake Interactive/起伏丘陵'
    dump(path, texts)
    print('window texts', len(texts))


# ---------------------------------------------------------------- Legacy 0.1.6 keeps the earlier wording (its translations stay)
def legacy(manifest):
    target = manifest['targets']['ProjectViewpointQOL']
    folder = ROOT / 'translation_reviews/viewpoint-qol-20261128'
    lua = (SNAP / '3811256204/mods/ProjectViewpointQOLLegacy0.1.6/42/media/lua/client')
    shipped = ''.join(p.read_text('utf-8') for p in lua.glob('*.lua'))
    extra = read(folder / 'extra-reviewed.json')
    native = read(folder / 'native-reviewed.json')
    ui_path = ROOT / target['sourceDir'] / 'UI.json'
    ui = read(ui_path)
    number = max(int(re.search(r'(\d+)$', r['key']).group(1)) for r in extra)
    for old, new, old_zh, new_zh in QOL[6:]:
        assert old in shipped and old not in native, old
        number += 1
        key = 'UI_LaoYu_QOLExtra_%04d' % number
        extra.append(dict(mod='Legacy 0.1.6', key=key, source=old, translation=old_zh, status='reviewed'))
        native[old] = key
        ui[key] = old_zh
    dump(folder / 'extra-reviewed.json', extra)
    dump(folder / 'native-reviewed.json', native)
    dump(ui_path, ui)
    mappings = read(ROOT / 'mod_options_titles.json')
    old, new = QOL[0][0], QOL[0][1]
    assert old in shipped
    core = [r for r in mappings['optionTexts'] if r['modOptionsId'] == 'ProjectViewpointQOL' and r['optionId'] == 'enableFirstAidHUD' and not r.get('variant')]
    assert len(core) == 1 and core[0]['fields']['tooltip']['sourceValue'] == new
    assert not [r for r in mappings['optionTexts'] if r['optionId'] == 'enableFirstAidHUD' and r.get('variant')]
    row = json.loads(json.dumps(core[0]))
    row.update(source='Workshop 3811256204 / Project Viewpoint QOL Legacy 0.1.6', variant='legacy',
               sourceFile='mods/ProjectViewpointQOLLegacy0.1.6/42/media/lua/client/ProjectViewpointQOL_Options.lua')
    row['fields']['tooltip']['sourceValue'] = old
    at = mappings['optionTexts'].index(core[0]) + 1
    mappings['optionTexts'].insert(at, row)
    dump(ROOT / 'mod_options_titles.json', mappings)
    cats = {'UI': ui}
    target.update(expectedCategoryCounts={'UI': len(ui)}, expectedTotal=len(ui), enKeys=sorted(ui))
    print('legacy keys', number, 'UI', len(ui))


# ---------------------------------------------------------------- Viewpoint 0.1.7 built-in shader packs (default, library, somber, vivid)
def pack_texts(jar):
    import zipfile
    found = set()
    with zipfile.ZipFile(jar) as z:
        for name in z.namelist():
            if not name.endswith('pack.properties'):
                continue
            data = re.sub(r'\\r?\n[ \t]*', '', z.read(name).decode('utf-8'))
            for line in data.splitlines():
                if '=' not in line or line.lstrip().startswith('#'):
                    continue
                key, value = line.split('=', 1)
                value = value.strip().replace(r'\n', '\n').replace(r'\t', '\t')
                if key in ('name', 'description') or key.endswith(('.label', '.tooltip')):
                    found.add(value)
                elif key.endswith('.values'):
                    for word in value.split():
                        shown = re.search(r'^' + re.escape(key[:-7] + '.value.' + word) + r'=(.*)$', data, re.M)
                        found.add(shown.group(1).strip() if shown else word)
    return found


def packs(manifest):
    import vp_017_packs as vp
    from apply_upstream_20261012 import update_keys
    target = manifest['targets']['Viewpoint']
    review = read(ROOT / target['reviewFile'])
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    known = {r['source'] for r in review['records']}
    shipped = pack_texts(SNAP / '3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar')
    digits = lambda s: sorted(re.findall(r'\d+', s))
    number = max(int(m.group(1)) for r in review['records'] for m in [re.fullmatch(r'UI_LaoYu_Viewpoint_(\d{4})', r['key'])] if m) + 1
    for source, zh in vp.PACKS.items():
        assert source in shipped and source not in known, source
        assert cjk(zh) and digits(source) == digits(zh), (source, zh)
        key = 'UI_LaoYu_Viewpoint_%04d' % number
        number += 1
        review['records'].append(dict(key=key, source=source, translation=zh, status='reviewed', origin='Viewpoint 0.1.7 built-in shader pack'))
        ui[key] = zh
    dump(ROOT / target['reviewFile'], review)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    native = read(ROOT / target['sourceDir'] / 'IG_UI.json')
    update_keys(target, {'UI': ui, 'IG_UI': native})
    dump(ROOT / 'tests/test_data/viewpoint_en_keys.json', sorted(ui))
    print('pack texts', len(vp.PACKS), 'Viewpoint UI keys', len(ui))


# ---------------------------------------------------------------- frozen files the regression tests still load
FIXTURES = [
    ('build/workshop-snapshot-1.23.0', '3811256204/mods/ProjectViewpointQOLLegacy0.1.6'),
    ('build/workshop-snapshot-1.23.0', '3809306528/mods/Viewpoint/42/media/lua/client/Viewpoint_Options.lua'),
    ('build/workshop-snapshot-1.23.0', '3809306528/mods/Viewpoint/42/media/lua/client/Viewpoint_PadDialog.lua'),
    ('build/workshop-snapshot-1.22.1', '3812616893/mods/ViewpointUI/source'),
    ('build/workshop-snapshot-1.23.0', '3820158673/mods/GridRV'),
    ('build/workshop-snapshot-1.23.0', '3820158673/mods/GridRVHost'),
    ('build/workshop-snapshot-1.23.0', '3820158673/mods/DaleChieftainRV'),
]


def fixtures(manifest):
    for base, part in FIXTURES:
        source, target = ROOT / base / part, SNAP / part
        if target.exists():
            continue
        assert source.exists(), source
        if source.is_dir():
            shutil.copytree(source, target)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, target)
        print('carried over', part)


def main():
    for step in sys.argv[1:]:
        manifest = read(ROOT / 'mod_manifest.json')
        globals()[step](manifest)
        dump(ROOT / 'mod_manifest.json', manifest)


if __name__ == '__main__':
    main()

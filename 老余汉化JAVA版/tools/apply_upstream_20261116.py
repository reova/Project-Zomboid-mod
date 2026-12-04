"""Connect the 2026-11-16 upstream changes (mod version 1.22.2): Immersive Driving road vibration and Parkour's own jump and ground movement."""
import re
import sys

import prepare_driving_weather as prep
from apply_upstream_20261012 import ROOT, read, dump, rel, files
from apply_driving_weather_20261014 import OWNED, placeholders, digits

SNAP = ROOT / 'build/workshop-snapshot-1.22.2'
cjk = lambda s: re.search(r'[㐀-鿿]', s) is not None
VERSIONS = {'ImmersiveDrivingCamera': '0.19.0', 'ViewpointTrueWeathers': '3.21.4', 'ViewpointTrueLighting': '3.21.4'}

FRESH = {
    'Road vibration': '道路振动',
    'Enable road vibration': '启用道路振动',
    'Adds first-person camera vibration and light driver torso motion above the configured speed. Body motion uses the existing Body movement setting. Pauses when aiming.':
        '车速超过设定值后，为第一人称镜头加入振动，并让驾驶员的躯干轻微晃动。身体动作沿用现有的“身体动作”设置。瞄准时暂停。',
    'Vibration strength (percent)': '振动强度（%）',
    'Scales the camera and driver effects. The speed effect reaches full strength at 100 km/h. Set to 0 percent to turn it off.':
        '缩放镜头和驾驶员的振动效果。速度效果在 100 km/h 时达到最大强度。设为 0% 即可关闭。',
    'Start speed (km/h)': '起振速度（km/h）',
    'Camera and driver vibration grow steadily from this speed and reach full strength at 100 km/h.':
        '镜头和驾驶员的振动从该速度起逐渐增强，到 100 km/h 时达到最大强度。',
}


def driving(manifest):
    old_dir = ROOT / 'translation_reviews/driving-weather-20261103'
    new_dir = ROOT / 'translation_reviews/driving-weather-20261116'
    prep.REVIEW = new_dir
    prep.UP = SNAP
    prep.PAGES = [(a, b, c, d, e, f, VERSIONS[a]) for a, b, c, d, e, f, _ in prep.PAGES]
    prep.extract()
    old = read(old_dir / 'records-reviewed.json')
    source = read(new_dir / 'records-source.json')
    pages = read(new_dir / 'pages-source.json')
    assert len(old) == 225 and len(source) == 232
    by_text = {(r['page'], r['kind'], r['source']): r for r in old}
    records, reused, fresh = [], 0, 0
    for r in source:
        prev = by_text.get((r['page'], r['kind'], r['source']))
        if prev is not None:
            translation, reused = prev['translation'], reused + 1
        else:
            translation, fresh = FRESH[r['source']], fresh + 1
        records.append(dict(r, translation=translation, status='reviewed'))
    assert fresh == len(FRESH) == 7 and reused == 225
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
    target = manifest['targets']['ImmersiveDrivingWeather']
    target.update(reviewFile=rel(new_dir / 'records-reviewed.json'))
    print('driving/weather options', {k: len(v['options']) for k, v in pages.items()}, 'records', len(records), 'fresh', fresh)


# ---------------------------------------------------------------- Project Viewpoint Parkour: its own jump and ground movement
PK = 'ProjectViewpointParkour'
PK_ID = '3811645644'
JUMP_NAME = ('Jump / climb up / wall jump', '跳跃／向上攀爬／蹬墙跳')
JUMP_TIP = ("Jumps (Parkour's own jump, in Viewpoint's first and third person, when no jump mod is installed); climbs up from a ledge hang; kicks off a wall during a wallrun; jumps again in the air. With a jump mod installed, match its jump key",
            '跳跃（未安装跳跃模组时，在 Viewpoint 的第一人称和第三人称下使用跑酷自带的跳跃）；从悬挂的边缘向上攀爬；蹬墙跑时蹬离墙面；在空中再次跳跃。已安装跳跃模组时，请设为与其跳跃键相同的按键')
PK_ZH = {
    'Sandbox_PVParkour_plainJumpHeight': '普通跳跃高度（%）',
    'Sandbox_PVParkour_plainJumpHeight_tooltip': '普通跳跃的高度，以百分比计：100为正常（约半米），50为一半高，200为两倍高。普通跳跃是跑酷自带的跳跃（Viewpoint 第一人称和第三人称下的跳跃键，空格）。安装了 Source Movement for Viewpoint 时改用该模组的跳跃，此时本项会与该模组自己的“跳跃高度”选项相乘',
    'Sandbox_PVParkour_parkourJumpHeight': '跑酷跳跃高度（%）',
    'Sandbox_PVParkour_parkourJumpHeight_tooltip': '本模组各动作中的跳跃高度，以百分比计：二段跳、跃过僵尸、攀墙、蹬离墙面，以及从蹬墙跑、梯子或边缘起跳。100为正常。负重和体力消耗仍会像以前一样降低高度',
    'Sandbox_PVParkour_moveGround': '射击游戏式地面移动',
    'Sandbox_PVParkour_moveGround_tooltip': '在 Viewpoint 的第一人称和第三人称下步行时：能很快达到全速、很快停下，并立即转向，方向由移动键相对视角的指向决定。行走、奔跑和冲刺的速度仍由游戏决定（受伤和负重仍会让你变慢）。关闭：使用游戏原有的步行。仅在未安装跳跃模组（Source Movement、Advanced Movement）时生效',
    'Sandbox_PVParkour_moveAccel': '地面加速度',
    'Sandbox_PVParkour_moveAccel_tooltip': '在地面上达到全速的快慢。10为正常（约十分之一秒内跑起来），越低越有笨重感',
    'Sandbox_PVParkour_moveFriction': '地面摩擦',
    'Sandbox_PVParkour_moveFriction_tooltip': '松开按键后在地面上停下的快慢。6为正常，越低滑得越远',
    'Sandbox_PVParkour_airControl': '空中控制（%）',
    'Sandbox_PVParkour_airControl_tooltip': '移动键在空中对你的转向程度。按住平移键并同时转动视角，可让跳跃弯出弧线并积累少许速度；一直向前推不会增加速度。100为正常，0为无',
    'Sandbox_PVParkour_topSpeed': '最高速度（%）',
    'Sandbox_PVParkour_topSpeed_tooltip': '使用跑酷移动时所能达到的最快速度，包括空中平移。100约为每秒9格',
    'Sandbox_Title_PVParkour_Movement': '移动（未安装跳跃模组时）',
}


def parkour(manifest):
    target = manifest['targets'][PK]
    old_rows = read(ROOT / target['reviewFile'])
    english = read(SNAP / PK_ID / 'mods/ProjectViewpointParkour/42/media/lua/shared/Translate/EN/Sandbox.json')
    sandbox = read(ROOT / target['sourceDir'] / 'Sandbox.json')
    assert set(PK_ZH) - set(english) == set() and not set(PK_ZH) & set(sandbox)
    assert set(english) - set(sandbox) == set(PK_ZH), sorted(set(english) - set(sandbox) - set(PK_ZH))
    rows = list(old_rows)
    for key, zh in PK_ZH.items():
        assert cjk(zh) and digits(english[key]) == digits(zh), (key, zh)
        rows.append(dict(target=PK, key=key, category='Sandbox', source=english[key], delivery='catalog', translation=zh, status='reviewed', existingTranslation=None))
        sandbox[key] = zh
    new = ROOT / 'translation_reviews/upstream-20261116'
    mappings = read(ROOT / 'mod_options_titles.json')
    hit = [r for r in mappings['optionTexts'] if r['modOptionsId'] == PK and r['optionId'] == 'jumpKey']
    assert len(hit) == 1
    for field, (source, zh) in (('name', JUMP_NAME), ('tooltip', JUMP_TIP)):
        hit[0]['fields'][field].update(sourceValue=source, zhCN=zh)
    for row in rows:
        if row['key'] == 'UI_LaoYu_ModOptionsText_ProjectViewpointParkour_jumpKey_Name':
            row.update(source=JUMP_NAME[0], translation=JUMP_NAME[1])
        if row['key'] == 'UI_LaoYu_ModOptionsText_ProjectViewpointParkour_jumpKey_Tooltip':
            row.update(source=JUMP_TIP[0], translation=JUMP_TIP[1])
    dump(new / 'parkour-reviewed.json', rows)
    dump(ROOT / target['sourceDir'] / 'Sandbox.json', sandbox)
    dump(ROOT / 'mod_options_titles.json', mappings)
    cats = {c: read(ROOT / target['sourceDir'] / (c + '.json')) for c in target['categories']}
    target.update(reviewFile=rel(new / 'parkour-reviewed.json'), upstreamVersion='workshop-20261116',
                  expectedCategoryCounts={c: len(v) for c, v in cats.items()}, expectedTotal=sum(map(len, cats.values())),
                  enKeys=sorted(k for v in cats.values() for k in v))
    print('Parkour sandbox keys', len(sandbox), 'rows', len(rows), 'total', target['expectedTotal'])


# ---------------------------------------------------------------- Project Viewpoint 0.1.7 (official, after rc4)
def viewpoint(manifest):
    import vp_017_texts as vp7
    from apply_upstream_20261012 import update_keys
    from apply_upstream_20261110 import jar_texts, FORMAT_SPEC
    snap = ROOT / 'build/workshop-snapshot-1.23.0/3809306528/mods/Viewpoint/42'
    target = manifest['targets']['Viewpoint']
    review = read(ROOT / target['reviewFile'])
    ui = read(ROOT / target['sourceDir'] / 'UI.json')
    known = {r['source'] for r in review['records']}
    in_jar = jar_texts(snap / 'media/java/client/Viewpoint.jar')
    next_id = max(int(m.group(1)) for r in review['records'] for m in [re.fullmatch(r'UI_LaoYu_Viewpoint_(\d{4})', r['key'])] if m) + 1
    added = []
    for source, zh in vp7.JAVA.items():
        if source not in in_jar:
            print('not in jar (skipped):', source[:60])
            continue
        assert source not in known, source
        assert cjk(zh) and digits(source) == digits(zh) and FORMAT_SPEC.findall(source) == FORMAT_SPEC.findall(zh), (source, zh)
        key = 'UI_LaoYu_Viewpoint_%04d' % next_id
        next_id += 1
        added.append(dict(key=key, source=source, translation=zh, status='reviewed', origin='Viewpoint 0.1.7 jar display/settings'))
        ui[key] = zh
    review['records'] += added
    english = read(snap / 'media/lua/shared/Translate/EN/IG_UI.json')
    assert set(english) == set(vp7.IG_UI), sorted(set(english) ^ set(vp7.IG_UI))
    for key, zh in vp7.IG_UI.items():
        assert re.findall(r'%\d', english[key]) == re.findall(r'%\d', zh), key
        assert cjk(zh) or key.startswith('IGUI_Viewpoint_Key'), key
    review['nativeIgUi'] = [dict(key=k, source=english[k], translation=vp7.IG_UI[k], status='reviewed') for k in sorted(english)]
    review['compatibleVersions'] = sorted(set(review['compatibleVersions']) | {'0.1.7'})
    review['version'] = '0.1.7'
    new = ROOT / 'translation_reviews/viewpoint-0.1.7-20261116'
    dump(new / 'review.json', review)
    dump(ROOT / target['sourceDir'] / 'UI.json', ui)
    dump(ROOT / target['sourceDir'] / 'IG_UI.json', vp7.IG_UI)
    update_keys(target, {'UI': ui, 'IG_UI': vp7.IG_UI})
    dump(ROOT / 'tests/test_data/viewpoint_en_keys.json', sorted(ui))
    target.update(reviewFile=rel(new / 'review.json'), upstreamVersion='0.1.7')
    print('Viewpoint 0.1.7: records added', len(added), 'UI keys', len(ui), 'IG_UI', len(vp7.IG_UI))


def main():
    for step in sys.argv[1:]:
        manifest = read(ROOT / 'mod_manifest.json')
        globals()[step](manifest)
        dump(ROOT / 'mod_manifest.json', manifest)


if __name__ == '__main__':
    main()

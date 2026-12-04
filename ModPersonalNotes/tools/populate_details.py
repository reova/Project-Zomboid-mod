from pathlib import Path
from collections import Counter, defaultdict
import argparse
import datetime
import hashlib
import json
import os
import re
import shutil
import sys
import zipfile

sys.stdout.reconfigure(encoding='utf-8')
ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'data'
PROFILE = Path(os.environ['USERPROFILE']) / 'Zomboid'
parser = argparse.ArgumentParser()
parser.add_argument('--apply', action='store_true')
parser.add_argument('--clean-fields', action='store_true')
args = parser.parse_args()
DATE = '2026-10-11'
inventory = json.loads((DATA / f'inventory-{DATE}.json').read_text(encoding='utf-8'))
mods = json.loads((DATA / 'current-mods.json').read_text(encoding='utf-8'))
by_id = {m['id']: m for m in mods}
catalog = json.loads((ROOT.parent / '中文模组备注与分类预设/catalog.json').read_text(encoding='utf-8'))
known = {m['id']: m for m in catalog['mods']}
groups = {g['key']: g['name'] for g in catalog['groups']}
overrides = {}
for line in (DATA / 'detail-overrides.txt').read_text(encoding='utf-8').splitlines():
    if not line.strip():
        continue
    mid, group, title, body = line.split('|', 3)
    assert mid not in overrides, f'Duplicate override: {mid}'
    overrides[mid] = {'group': group, 'title': title, 'body': body.replace('\\n', '\n')}

dependents = defaultdict(list)
for m in mods:
    for dependency in m['require']:
        dependents[dependency].append(m['id'])


def enc(value):
    return value.encode('utf-16-be').hex().upper()


def dec(value):
    return bytes.fromhex(value).decode('utf-16-be')


def digest(value):
    raw = value.encode('utf-16-be')
    a = b = 0
    for i in range(0, len(raw), 2):
        unit = int.from_bytes(raw[i:i+2], 'big')
        a = (a * 31 + unit) % 4294967296
        b = (b * 131 + unit) % 4294967296
    return f'{a:08X}{b:08X}'


def filename(mid):
    return digest(mid) + '.txt'


def pack(mid, note):
    body = enc(mid) + '\n' + enc(note)
    return 'ModPersonalNotes:1\n' + body + '\nEND:' + digest(body)


def unpack(mid, raw):
    match = re.fullmatch(r'ModPersonalNotes:1\n([0-9A-F]+)\n([0-9A-F]*)\nEND:([0-9A-F]+)', raw)
    assert match, f'Invalid note: {mid}'
    eid, enote, checksum = match.groups()
    assert dec(eid) == mid and digest(eid + '\n' + enote) == checksum, mid
    return dec(enote)


def label(mid):
    if mid in overrides:
        return overrides[mid]['title']
    if mid in known:
        return known[mid]['note'].replace('｜', '：')
    return by_id.get(mid, {}).get('name') or mid


def names(ids):
    return '；'.join(label(mid) + f' [{mid}]' for mid in ids)


def clean_note(note):
    fields = r'(?:版本声明|Mod\s*ID|工坊条目|(?:必需)?前置|分类|沙盒分类|原名|地图目录|地图覆盖单元格)'
    lines = []
    for line in note.split('\n'):
        if re.match(r'^\s*' + fields + r'\s*[：:]', line, re.I):
            continue
        if line.startswith(('本机依赖它的条目：', '声明加载顺序：', '声明互斥：')):
            line = re.sub(r' \[[^\]\n]+\]', '', line)
        line = line.replace('，具体占用单元格见下方地图范围', '')
        lines.append(line)
    return re.sub(r'\n{3,}', '\n\n', '\n'.join(lines)).strip('\n')


def roots(m):
    seen = set()
    for key in ['version_directory', 'common_directory']:
        value = m.get(key)
        if value and value not in seen and Path(value).is_dir():
            seen.add(value)
            yield Path(value)


def map_details(m):
    folders, cells = set(), set()
    for root in roots(m):
        base = root / 'media/maps'
        if not base.is_dir():
            continue
        for file in base.rglob('map.info'):
            folders.add(file.parent.name)
        for file in base.rglob('*.lotheader'):
            match = re.fullmatch(r'(-?\d+)_(-?\d+)\.lotheader', file.name)
            if match:
                cells.add(tuple(int(v) for v in match.groups()))
    lines = []
    if folders:
        lines.append('地图目录：' + '、'.join(sorted(folders)) + '。')
    if cells:
        ordered = sorted(cells)
        if len(ordered) <= 16:
            area = '、'.join(f'({x},{y})' for x, y in ordered)
        else:
            xs, ys = zip(*ordered)
            area = f'X={min(xs)}—{max(xs)}，Y={min(ys)}—{max(ys)} 范围内共 {len(ordered)} 个单元格（不表示范围内每格均被占用）'
        lines.append('地图覆盖单元格：' + area + '。')
        lines.append('加入已有存档前核对目标区域是否已生成，以及其他地图是否覆盖相同单元格。')
    return lines, sorted(cells)


def sandbox_details(m):
    options, pages, translations = set(), set(), {}
    for root in roots(m):
        file = root / 'media/sandbox-options.txt'
        if file.is_file():
            raw = file.read_text(encoding='utf-8-sig', errors='replace')
            raw = re.sub(r'/\*.*?\*/', '', raw, flags=re.S)
            raw = re.sub(r'//[^\n]*', '', raw)
            options.update(re.findall(r'\boption\s+([^\s{]+)\s*{', raw))
            pages.update(re.findall(r'\bpage\s*=\s*([^,\s}]+)', raw))
        for directory in ['media/lua/shared/Translate/CN', 'media/lua/shared/translate/cn']:
            file = root / directory / 'Sandbox.json'
            if file.is_file():
                try:
                    translations.update(json.loads(file.read_text(encoding='utf-8-sig')))
                except (ValueError, TypeError):
                    pass
    labels = sorted({translations['Sandbox_' + p] for p in pages if isinstance(translations.get('Sandbox_' + p), str)})
    return len(options), labels


def item_examples(m):
    items, translations = {}, {}
    for root in roots(m):
        for directory in ['media/lua/shared/Translate/CN', 'media/lua/shared/translate/cn']:
            base = root / directory
            file = base / 'ItemName.json'
            if file.is_file():
                try:
                    translations.update(json.loads(file.read_text(encoding='utf-8-sig')))
                except (ValueError, TypeError):
                    pass
            for file in base.glob('ItemName*.txt'):
                raw = file.read_text(encoding='utf-8-sig', errors='replace')
                translations.update(dict(re.findall(r'([\w.\-]+)\s*=\s*"([^"\n]+)"', raw)))
        for file in sorted((root / 'media/scripts').rglob('*.txt')):
            raw = file.read_text(encoding='utf-8-sig', errors='replace')
            raw = re.sub(r'/\*.*?\*/', '', raw, flags=re.S)
            raw = re.sub(r'//[^\n]*', '', raw)
            modules = list(re.finditer(r'\bmodule\s+([^\s{]+)\s*{', raw))
            for match in re.finditer(r'\bitem\s+([^\s{]+)\s*{([^}]*?)\}', raw, re.S):
                module = next((v.group(1) for v in reversed(modules) if v.start() < match.start()), 'Base')
                full_id = module + '.' + match.group(1)
                display = re.search(r'\bDisplayName\s*=\s*([^,\r\n]+)', match.group(2))
                items[full_id] = display.group(1).strip().strip('"') if display else ''
    values = []
    for mid, display in items.items():
        localized = translations.get(mid) or translations.get('ItemName_' + mid)
        value = localized if isinstance(localized, str) else display
        if value and not value.startswith('Fluid_') and '_' not in value:
            values.append(value)
    values = sorted(set(values), key=lambda s: (not bool(re.search('[\u4e00-\u9fff]', s)), s))
    return values[:6]


def additional(m, group, c):
    desc = re.sub(r'<[^>]+>', ' ', m.get('description') or '').strip()
    lines = []
    if group == 'vehicles':
        if re.search(r'adds extra (?:textures|skins)', desc, re.I):
            lines.append('模块类型：额外涂装；基础车型来自对应主体。')
        elif re.search(r'enables spawns|adds spawns', desc, re.I):
            lines.append('模块类型：特定车辆变体的刷新开关；对应主体见前置依赖。')
        elif re.search(r'(?:submod adds|adds) (\d+)\+ new variants', desc, re.I):
            number = re.search(r'(\d+)\+ new variants', desc, re.I).group(1)
            lines.append(f'模块类型：主体附加包，增加 {number} 余种车辆变体。')
        elif desc.lower().startswith('this mod adds'):
            lines.append('模块类型：新增车辆内容；车辆生成位置和出现频率由本模组分布定义及沙盒设置决定。')
        if c and re.search(r'刷新率\d+倍', c['note']):
            lines.append('分支选择：只开启一种刷新倍率，不叠加同系列多个倍率条目。')
    if group == 'frameworks':
        if c and ('素材' in c['note'] or '地图前置库' in c['note']):
            lines.append('用途：提供地图或建筑需要的贴图素材，本体不是一张独立城镇地图；可建造菜单通常由专门的建造适配包提供。')
        if dependents[m['id']]:
            current = sorted(dependents[m['id']], key=label)
            lines.append('本机依赖它的条目：' + names(current[:6]) + (f'；另有 {len(current)-6} 个。' if len(current) > 6 else '。'))
    if group == 'audio' and 'Generated with New Music Builder' in desc:
        lines.append('模块类型：歌曲素材扩展包，实际播放由 New Music 系统提供；搭配主体使用，不是独立播放器。')
    if c and ('二选一' in c['note'] or '三选一' in c['note']):
        lines.append('分支选择：同系列替代版本只选其中一个，按本条目说明选择适用版本。')
    if m['id'].startswith('DBFaster'):
        lines.append('分支选择：拖尸加速的不同倍率只选一个。')
    return lines


web_sources = {
    'Floatopia': 'https://steamcommunity.com/sharedfiles/filedetails/?id=3693913206',
    'twistgetupquick': 'https://steamcommunity.com/sharedfiles/filedetails/?id=3736837081',
}
notes = []
collisions = {}
for m in mods:
    mid = m['id']
    c, o = known.get(mid), overrides.get(mid)
    assert c or o, 'Missing functional summary: ' + mid
    group = o['group'] if o and o['group'] != '-' else c['group']
    title = label(mid)
    lines = [title, '分类：' + groups[group]]
    if m['name'] != title:
        lines.append('原名：' + m['name'])
    lines.append('')
    if o:
        lines.extend(o['body'].splitlines())
    else:
        if c['function']:
            lines.append('功能：' + c['function'].rstrip('。') + '。')
        else:
            lines.append('功能：' + c['work_label'].rstrip('。') + '。')
        # Retain substantive current Chinese descriptions rather than outdated summaries.
        raw = re.sub(r'<[^>]+>', ' ', m['description'] or '').replace('\\n', '\n')
        raw = re.split(r'/\s*English:|\[EN\]|===', raw, maxsplit=1)[0].strip()
        if len(re.findall(r'[\u4e00-\u9fff]', raw)) >= 25 and len(raw) <= 1000:
            lines.append('当前说明：' + raw)
    lines.extend(additional(m, group, c))
    map_lines, cells = map_details(m)
    if map_lines:
        lines.extend(map_lines)
    if not o and group in ['equipment', 'survival', 'building', 'maps']:
        examples = item_examples(m)
        if examples:
            lines.append('包含物品示例：' + '、'.join(examples) + '（仅列部分内容）。')
    option_count, setting_labels = sandbox_details(m)
    if option_count:
        lines.append(f'设置：当前文件声明 {option_count} 个沙盒选项，可在创建世界/服务器的沙盒设置中调整。')
        if setting_labels:
            lines.append('沙盒分类：' + '、'.join(setting_labels[:4]) + ('等。' if len(setting_labels) > 4 else '。'))
    if m['require']:
        lines.append('必需前置：' + names(m['require']) + '。')
        missing = [v for v in m['require'] if v not in by_id]
        if missing:
            lines.append('依赖检查：本次扫描未找到 ' + '、'.join(missing) + '，启用前需补齐。')
    else:
        lines.append('前置：本条目元数据未声明必需模组；额外运行时要求以本备注的使用说明为准。')
    if m['load_after']:
        lines.append('声明加载顺序：排在 ' + names(m['load_after']) + ' 之后。')
    if m['incompatible']:
        lines.append('声明互斥：' + names(m['incompatible']) + '。')
    versions = []
    if m['version']:
        versions.append('模组 ' + m['version'])
    if m['version_min']:
        versions.append('最低游戏 ' + m['version_min'])
    if m['version_max']:
        versions.append('最高游戏 ' + m['version_max'])
    if versions:
        lines.append('版本声明：' + '；'.join(versions) + '。')
    match = re.search(r'/108600/(\d+)/', m['directory'].replace('\\', '/'))
    workshop_id = match.group(1) if match else c.get('workshop_id', '') if c else ''
    lines.append('Mod ID：' + mid)
    if workshop_id:
        lines.append('工坊条目：' + workshop_id)
    else:
        lines.append('来源：本机本地模组目录。')
    if mid in web_sources:
        lines.append('补充说明来源：' + web_sources[mid])
    note = clean_note('\n'.join(lines))
    assert len(note.encode('utf-16-be')) // 2 <= 20000, mid
    path = filename(mid)
    assert path not in collisions, 'Filename collision: ' + mid
    collisions[path] = mid
    notes.append({'id': mid, 'title': title, 'group': group, 'note': note,
                  'metadata_directory': m['directory'], 'map_cells': cells,
                  'basis': ['当前游戏元数据'] + (['已有中文功能资料'] if c else []) + (['逐项补充说明'] if o else []),
                  'workshop_id': workshop_id, 'path': path})

payload = {'format': 1, 'author': '老余', 'date': DATE, 'game_version': inventory['game_version'], 'mods': notes}
(DATA / 'details.json').write_text(json.dumps(payload, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
package_dir = DATA / 'detail-files/ModPersonalNotes'
package_dir.mkdir(parents=True, exist_ok=True)
for record in notes:
    (package_dir / record['path']).write_text(pack(record['id'], record['note']), encoding='ascii')

report = ['# 现有模组详情备注', '', f'作者：老余。整理日期：{DATE}。当前游戏：{inventory["game_version"]}。', '',
          f'按完整 Mod ID 整理 {len(notes)} 个条目，包含已安装但未启用的模组。功能依据当前元数据、已有中文资料和逐项补充说明；未宣称所有条目都已在当前游戏版本运行验证。', '',
          '手动内容保留在备注开头，后面补充对应资料；此次导入不更改启用清单、模组源文件、改名或文件夹配置。', '']
for group, name in groups.items():
    report.extend(['## ' + name, ''])
    for record in sorted((r for r in notes if r['group'] == group), key=lambda r: r['title']):
        report.extend(['### ' + record['title'], '', record['note'], ''])
(DATA / '现有模组详情备注.md').write_text('\n'.join(report), encoding='utf-8')

if args.apply:
    target = PROFILE / 'Lua/ModPersonalNotes'
    backup_root = ROOT / 'backups' / ('details-before-' + datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))
    backup_root.mkdir(parents=True)
    if target.exists():
        shutil.copytree(target, backup_root / 'ModPersonalNotes')
    target.mkdir(parents=True, exist_ok=True)
    previous_manifest = DATA / 'installed-details.json'
    previous = json.loads(previous_manifest.read_text(encoding='utf-8')) if previous_manifest.exists() else {}
    imported, kept, unchanged = [], [], []
    expected = {}
    for record in notes:
        mid, candidate = record['id'], record['note']
        dest = target / record['path']
        before = dest.read_bytes() if dest.exists() else None
        if before is not None:
            existing = unpack(mid, before.decode('ascii'))
            prior = previous.get(mid)
            owned = isinstance(prior, dict) and prior.get('sha256') == hashlib.sha256(before).hexdigest()
            if args.clean_fields:
                candidate = clean_note(existing)
                if isinstance(prior, dict) and prior.get('manual_prefix') and existing.startswith(prior['manual_prefix']):
                    kept.append(mid)
                if candidate == existing:
                    unchanged.append(mid)
                    expected[mid] = existing
                    continue
            elif existing == candidate or existing.endswith('\n\n' + candidate):
                unchanged.append(mid)
                expected[mid] = existing
                if existing != candidate:
                    kept.append(mid)
                continue
            elif owned:
                prefix = prior.get('manual_prefix', '')
                if prefix:
                    candidate = prefix + '\n\n' + record['note']
                    kept.append(mid)
            elif existing:
                # Preserve the user's original text verbatim and append reviewed details.
                candidate = existing + '\n\n' + record['note']
                kept.append(mid)
        raw = pack(mid, candidate).encode('ascii')
        assert (dest.read_bytes() if dest.exists() else None) == before, 'Note changed during import: ' + mid
        if before is not None:
            backup = target / (record['path'] + '.bak.txt')
            backup.write_bytes(before)
        else:
            (target / (record['path'] + '.bak.txt')).write_bytes(raw)
        temp = target / (record['path'] + '.tmp')
        temp.write_bytes(raw)
        os.replace(temp, dest)
        assert unpack(mid, dest.read_text(encoding='ascii')) == candidate
        expected[mid] = candidate
        imported.append(mid)
    expected_rows = []
    installed = {}
    for record in notes:
        mid = record['id']
        dest = target / record['path']
        note = unpack(mid, dest.read_text(encoding='ascii'))
        assert note == expected[mid] and note == clean_note(note)
        if not args.clean_fields:
            assert record['note'] in note
        if note.endswith(record['note']):
            prefix = note[:-len(record['note'])].removesuffix('\n\n') if note != record['note'] else ''
        else:
            prior = previous.get(mid)
            prior_prefix = clean_note(prior.get('manual_prefix', '')) if isinstance(prior, dict) else ''
            prefix = prior_prefix if prior_prefix and note.startswith(prior_prefix) else ''
        installed[mid] = {'sha256': hashlib.sha256(dest.read_bytes()).hexdigest(),
                          'manual_prefix': prefix, 'generated_note': record['note']}
        expected_rows.append(enc(mid) + '\t' + enc(note) + '\t' + record['path'])
    previous_manifest.write_text(json.dumps(installed, ensure_ascii=False, indent=2), encoding='utf-8')
    (DATA / 'verification.tsv').write_text('\n'.join(expected_rows) + '\n', encoding='ascii')
    summary = {'count': len(notes), 'written': len(imported), 'unchanged': len(unchanged), 'preserved_manual_ids': kept,
               'backup': str(backup_root), 'target': str(target), 'groups': dict(Counter(groups[r['group']] for r in notes))}
    (DATA / 'import-result.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding='utf-8')
    print(json.dumps(summary, ensure_ascii=False))

dist = ROOT / 'dist'
dist.mkdir(exist_ok=True)
archive = dist / f'模组详情备注-{DATE}.zip'
with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as out:
    for record in notes:
        out.write(package_dir / record['path'], 'ModPersonalNotes/' + record['path'])
    out.write(DATA / '现有模组详情备注.md', '现有模组详情备注.md')
    out.write(DATA / 'details.json', 'details.json')
    out.write(DATA / '备注导入说明.md', '备注导入说明.md')
with zipfile.ZipFile(archive) as out:
    assert out.testzip() is None
print('DETAILS=' + str(len(notes)) + ' CURATED=' + str(sum(r['id'] in overrides for r in notes)))
print('GROUPS=' + json.dumps(dict(Counter(groups[r['group']] for r in notes)), ensure_ascii=False))
print('UNUSED_OVERRIDES=' + ','.join(set(overrides) - set(by_id)))
print('ARCHIVE=' + str(archive))

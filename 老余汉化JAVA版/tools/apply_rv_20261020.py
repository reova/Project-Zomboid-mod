"""Add Viewpoint - 3D RVs (Nomad Grid RV + Dale's Chieftain RV) and Viewpoint - 3D RV Van (2026-10-20).

Native keys go to the new targets ViewpointRVs / ViewpointRVVan; the hard-coded Lua and Java texts become the runtime dictionary
LaoYu_RvData.lua that LaoYu_RvLocalization.lua applies to Say, context menus, the RV windows and the placement label.
Run `python tools/apply_rv_20261020.py` and then `python tools/apply_rv_20261020.py freeze` once.
"""
import json
import re
import sys
import zipfile
from pathlib import Path

from apply_upstream_20261012 import ROOT, read, dump, rel
from viewpoint_classfile import references
import rv_texts as T

UP = Path('E:/Steam/steamapps/workshop/content/108600')
RV_WORKSHOP, VAN_WORKSHOP = '3820158673', '3821174725'
OUT = ROOT / 'translation_reviews/rv-20261020'
cjk = lambda s: re.search(r'[\u3400-\u9fff]', s) is not None
fmt = lambda s: sorted(re.findall(r'%(?:[0-9]+\$)?[-+0]*[0-9]*(?:\.[0-9]+)?[sdfi]|%%', s.replace('%%', '')))
digits = lambda s: sorted(re.findall(r'\d+(?:[.,]\d+)*', s))
tags = lambda s: re.findall(r'<[^>]+>', s)
BS = chr(92)


def lua_strings(text):
    """Every string literal of a Lua file (comments and long brackets skipped)."""
    esc = {'n': '\n', 't': '\t', BS: BS, '"': '"', "'": "'"}
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith('--', i):
            j = text.find('\n', i)
            i = n if j < 0 else j
        elif c in '"\'':
            j, buf = i + 1, []
            while j < n and text[j] != c:
                if text[j] == BS and j + 1 < n:
                    buf.append(esc.get(text[j + 1], BS + text[j + 1]))
                    j += 2
                else:
                    buf.append(text[j])
                    j += 1
            out.append(''.join(buf))
            i = j + 1
        else:
            i += 1
    return out


def pool(mod_dirs):
    """English literals of the Lua files and jar constants of the given upstream mod folders."""
    found = set()
    for folder in mod_dirs:
        for file in folder.rglob('*.lua'):
            found.update(lua_strings(file.read_text('utf-8', errors='replace')))
        for jar in folder.rglob('*.jar'):
            archive = zipfile.ZipFile(jar)
            for name in archive.namelist():
                if name.endswith('.class'):
                    found.update(references(archive.read(name))[1])
    return found


def native(workshop, mod, category):
    return read(UP / workshop / 'mods' / mod / '42/media/lua/shared/Translate/EN' / (category + '.json'))


def check_native(en, zh, label):
    assert set(en) == set(zh), (label, set(en) ^ set(zh))
    for key, value in zh.items():
        assert cjk(value), key
        assert fmt(en[key]) == fmt(value) and digits(en[key]) == digits(value) and tags(en[key]) == tags(value), (key, en[key], value)


def lua_literal(value):
    assert value.isascii(), value
    return json.dumps(value)


def main():
    rv_pool = pool([UP / RV_WORKSHOP / 'mods' / m for m in ('GridRV', 'GridRVHost', 'DaleChieftainRV')])
    van_pool = pool([UP / VAN_WORKSHOP / 'mods' / m for m in ('GridVans', 'GridVansHost')])
    # --- native catalogs
    en_ig = dict(native(RV_WORKSHOP, 'GridRV', 'IG_UI'))
    en_ig.update(native(RV_WORKSHOP, 'DaleChieftainRV', 'IG_UI'))
    rv_ig = {k: v for k, v in T.RV_IG_UI.items() if k not in T.RV_IG_UI_EXTRA}
    check_native(en_ig, rv_ig, 'RV IG_UI')
    en_van = native(VAN_WORKSHOP, 'GridVans', 'IG_UI')
    check_native(en_van, T.VAN_IG_UI, 'Van IG_UI')
    cats = {'IG_UI': T.RV_IG_UI, 'ItemName': T.RV_ITEMNAME, 'Recipes': T.RV_RECIPES, 'Tooltip': T.RV_TOOLTIP, 'Sandbox': T.RV_SANDBOX}
    for name, table in cats.items():
        if name != 'IG_UI':
            check_native(native(RV_WORKSHOP, 'GridRV', name), table, name)
    # --- runtime dictionary
    def present(source, source_pool):
        return source in source_pool or source + ' ' in source_pool or source.rstrip() in source_pool
    assert not set(T.RV_TEXT) & set(T.VAN_TEXT), set(T.RV_TEXT) & set(T.VAN_TEXT)
    for source in T.RV_TEXT:
        assert present(source, rv_pool) or present(source, van_pool), source
    for source in T.VAN_TEXT:
        assert present(source, van_pool), source
    for source, zh in list(T.RV_TEXT.items()) + list(T.VAN_TEXT.items()):
        assert cjk(zh) and fmt(source) == fmt(zh) and digits(source) == digits(zh), (source, zh)
    ui_rv = {}
    ui_van = {}
    dictionary = {}
    for i, source in enumerate(sorted(T.RV_TEXT), 1):
        key = 'UI_LaoYu_Rv_%04d' % i
        ui_rv[key] = T.RV_TEXT[source]
        dictionary[source] = key
    for i, source in enumerate(sorted(T.VAN_TEXT), 1):
        key = 'UI_LaoYu_RvVan_%04d' % i
        ui_van[key] = T.VAN_TEXT[source]
        dictionary[source] = key
    patterns = []
    counters = {'RV': 0, 'VAN': 0}
    for pattern, zh, where, translated, owner in T.PATTERNS:
        counters[owner] += 1
        key = 'UI_LaoYu_%s_P%02d' % ('Rv' if owner == 'RV' else 'RvVan', counters[owner])
        captures = len(re.findall(r'(?<!%)\(', pattern))
        assert len(re.findall(r'%s', zh.replace('%%', ''))) == captures, (pattern, zh)
        assert all(1 <= c <= captures for c in translated) and where in 'MASWH' and cjk(zh), pattern
        (ui_rv if owner == 'RV' else ui_van)[key] = zh
        patterns.append((pattern, key, where, translated))
    # --- source catalogs of the two targets
    dump(ROOT / 'translation_sources/RVs/UI.json', ui_rv)
    for name, table in cats.items():
        dump(ROOT / 'translation_sources/RVs' / (name + '.json'), table)
    dump(ROOT / 'translation_sources/RVVan/UI.json', ui_van)
    dump(ROOT / 'translation_sources/RVVan/IG_UI.json', T.VAN_IG_UI)
    # --- review records
    records = [dict(category=c, key=k, source=(en_ig if c == 'IG_UI' else native(RV_WORKSHOP, 'GridRV', c)).get(k, ''), translation=v, status='reviewed')
               for c, table in cats.items() for k, v in table.items()]
    records += [dict(category='runtime', key=dictionary[s], source=s, translation=z, status='reviewed') for s, z in T.RV_TEXT.items()]
    records += [dict(category='runtime-pattern', key=k, source=p, translation=ui_rv.get(k, ui_van.get(k)), status='reviewed') for p, k, w, t in patterns]
    dump(OUT / 'rvs-reviewed.json', records)
    dump(OUT / 'rv-van-reviewed.json',
         [dict(category='IG_UI', key=k, source=en_van[k], translation=v, status='reviewed') for k, v in T.VAN_IG_UI.items()]
         + [dict(category='runtime', key=dictionary[s], source=s, translation=z, status='reviewed') for s, z in T.VAN_TEXT.items()])
    # --- manifest
    manifest = read(ROOT / 'mod_manifest.json')
    rv_keys = sorted(set(T.RV_IG_UI) | set(T.RV_ITEMNAME) | set(T.RV_RECIPES) | set(T.RV_TOOLTIP) | set(T.RV_SANDBOX) | set(ui_rv))
    assert len(rv_keys) == sum(len(t) for t in cats.values()) + len(ui_rv)
    manifest['targets']['ViewpointRVs'] = {
        'displayName': 'Viewpoint - 3D RVs', 'sourceDir': 'translation_sources/RVs', 'reviewFile': rel(OUT / 'rvs-reviewed.json'),
        'workshopId': RV_WORKSHOP, 'upstreamVersion': '0.8.50', 'categories': ['IG_UI', 'ItemName', 'Recipes', 'Sandbox', 'Tooltip', 'UI'],
        'expectedTotal': len(rv_keys), 'expectedCategoryCounts': {**{c: len(t) for c, t in cats.items()}, 'UI': len(ui_rv)}, 'enKeys': rv_keys}
    van_keys = sorted(set(T.VAN_IG_UI) | set(ui_van))
    manifest['targets']['ViewpointRVVan'] = {
        'displayName': 'Viewpoint - 3D RV Van', 'sourceDir': 'translation_sources/RVVan', 'reviewFile': rel(OUT / 'rv-van-reviewed.json'),
        'workshopId': VAN_WORKSHOP, 'upstreamVersion': '0.1.8', 'categories': ['IG_UI', 'UI'],
        'expectedTotal': len(van_keys), 'expectedCategoryCounts': {'IG_UI': len(T.VAN_IG_UI), 'UI': len(ui_van)}, 'enKeys': van_keys}
    for name in ('GridRV', 'DaleChieftainRV', 'GridVans'):
        if name not in manifest['mod']['loadModAfter']:
            manifest['mod']['loadModAfter'].append(name)
    dump(ROOT / 'mod_manifest.json', manifest)
    # --- runtime dictionary for the Lua side
    lines = ['LaoYuRvText = {']
    lines += ['    [%s] = %s,' % (lua_literal(s), lua_literal(k)) for s, k in sorted(dictionary.items())]
    lines += ['}', 'LaoYuRvPatterns = {']
    lines += ['    { %s, %s, %s, { %s } },' % (lua_literal(p), lua_literal(k), lua_literal(w), ', '.join(map(str, t))) for p, k, w, t in patterns]
    lines.append('}')
    client = ROOT / 'Contents/mods/LaoYuTranslationJava/common/media/lua/client'
    (client / 'LaoYu_RvData.lua').write_text('\n'.join(lines) + '\n', encoding='ascii', newline='\n')
    print('rv: native', sum(len(t) for t in cats.values()), 'runtime', len(T.RV_TEXT), '+ van', len(T.VAN_TEXT), 'patterns', len(patterns))


def freeze():
    """Freeze both workshop items into the existing 1.17.0 snapshot and its audit inventory (the audit script never overwrites evidence)."""
    import hashlib
    from audit_upstream_update import selected
    snapshot = ROOT / 'build/workshop-snapshot-1.17.0'
    report = ROOT / 'reports/upstream-20261019'
    inventory = read(report / 'inventory.json')
    for wid in (RV_WORKSHOP, VAN_WORKSHOP):
        if any(t['workshopId'] == wid for t in inventory['targets']):
            continue
        rows = []
        for file in sorted((UP / wid).rglob('*')):
            path = file.relative_to(UP / wid)
            if file.is_file() and selected(path):
                data = file.read_bytes()
                target = snapshot / wid / path
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(data)
                rows.append({'file': path.as_posix(), 'sha256': hashlib.sha256(data).hexdigest()})
        dump(report / wid / 'files.json', rows)
        inventory['targets'].append({'workshopId': wid, 'files': len(rows), 'changed': [r['file'] for r in rows], 'removed': []})
        print(wid, len(rows))
    dump(report / 'inventory.json', inventory)


if __name__ == '__main__':
    if sys.argv[1:] == ['freeze']:
        freeze()
    else:
        main()

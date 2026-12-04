"""Inventory local sound definitions without requiring a save's enabled list."""
from __future__ import annotations
import json
import re
from pathlib import Path
import build_gamesound_translations as g

REPORT = g.PROJECT / '本地扫描记录' / '2026-10-02'

def read_catalog(path):
    raw = path.read_bytes()
    try:
        text = raw.decode('utf-8-sig')
    except UnicodeDecodeError:
        text = raw.decode('gb18030' if path.parent.name == 'CN' else 'cp1252', errors='replace')
    if path.suffix.lower() == '.json':
        try:
            return json.loads(re.sub(r',\s*([}\]])',r'\1',text))
        except json.JSONDecodeError:
            pass
    return dict(re.findall(r'''([A-Za-z_][\w.:-]*)\s*=\s*"((?:\\.|[^"\\])*)"''',text))

def language_catalogs(selected):
    catalogs = {'EN': {}, 'CN': {}}
    origins = {'EN': {}, 'CN': {}}
    for mod_id, directory in [('ProjectZomboid', g.GAME)] + selected:
        if mod_id == g.SELF_ID:
            continue
        for lang in catalogs:
            root = directory / 'media/lua/shared/Translate' / lang
            for path in sorted(root.glob('*')):
                if path.suffix.lower() not in {'.json','.txt'}:
                    continue
                for k,v in read_catalog(path).items():
                    if isinstance(v,str):
                        if lang == 'CN' and g.contains_han(catalogs[lang].get(k,'')) and not g.contains_han(v):
                            continue
                        catalogs[lang][k] = v
                        origins[lang][k] = str(path)
    return catalogs, origins

def inventory():
    packages = {}
    for root in g.SEARCH_ROOTS:
        if root.is_dir():
            for info in root.rglob('mod.info'):
                mod_id = g.parse_mod_id(info)
                if mod_id and mod_id != g.SELF_ID:
                    packages.setdefault(mod_id, set()).add(g.package_root(info))
    return packages

def sound_blocks(text):
    # Ignore comments and quoted braces; a clip's closing brace is not the
    # closing brace of the enclosing sound definition.
    tokens = list(re.finditer(r'//[^\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"|[{}]|[^\s{}]+', text))
    i = 0
    while i + 2 < len(tokens):
        if tokens[i][0] != 'sound' or tokens[i+2][0] != '{':
            i += 1
            continue
        name = tokens[i+1][0].strip('"')
        start = tokens[i+2].end()
        depth, j = 1, i+3
        while j < len(tokens) and depth:
            if tokens[j][0] == '{': depth += 1
            elif tokens[j][0] == '}': depth -= 1
            j += 1
        if depth:
            raise ValueError('Unclosed sound block: ' + name)
        body = text[start:tokens[j-1].start()]
        body = re.sub(r'//[^\n]*|/\*[\s\S]*?\*/', '', body)
        match = re.search(r'\bcategory\s*=\s*([^,;\r\n}]+)', body)
        category = match[1].strip().strip('"') if match else 'General'
        yield name, category
        i = j

def collect_sounds(selected):
    sounds, categories, origins = {}, {}, {}
    for mod_id, directory in [('ProjectZomboid',g.GAME)] + selected:
        if mod_id == g.SELF_ID: continue
        for path in (directory/'media/scripts').rglob('*.txt'):
            text = path.read_text(encoding='utf-8-sig',errors='replace')
            for name, category in sound_blocks(text):
                if category in {'Master','None',''}: continue
                sounds.setdefault(name,set()).add(category)
                categories.setdefault(category,set()).add(mod_id)
                origins.setdefault(name,set()).add(str(path))
    return sounds,categories,origins

def main():
    packages = inventory()
    selected = g.active_directories(sorted(packages), packages, g.current_game_version())
    sounds, categories, sound_origins = collect_sounds(selected)
    old = g.read_json_relaxed(g.OUTPUT)
    official = g.read_json_relaxed(g.GAME / 'media/lua/shared/Translate/CN/GameSound.json')
    community, paths = g.collect_active_cn_catalogs(selected)
    combined = dict(official)
    combined.update({k: v for k, v in community.items() if g.contains_han(v)})
    combined.update(old)
    missing = {n: sorted(c) for n,c in sounds.items() if not g.contains_han(combined.get('GameSound_'+n,''))}
    missing_categories = {c: sorted(s) for c,s in categories.items() if not g.contains_han(combined.get('GameSound_Category_'+c,''))}
    # Literal translation references for separate mod/sandbox volume settings.
    volume_refs = {}
    for mod_id, directory in selected:
        lua = directory / 'media/lua'
        if not lua.is_dir():
            continue
        for path in lua.rglob('*.lua'):
            if 'Translate' in path.parts:
                continue
            text = path.read_text(encoding='utf-8-sig', errors='replace')
            for key in re.findall(r'''getText(?:OrNull)?\s*\(\s*["']([^"']+)["']''', text):
                if re.search('volume', key, re.I):
                    volume_refs.setdefault(key, []).append(str(path))
    report = dict(game_version=g.current_game_version(), mod_ids=len(packages), packages=sum(map(len,packages.values())), layers=len(selected), sounds=len(sounds), categories=len(categories), old_keys=len(old), missing_sounds=missing, missing_categories=missing_categories, volume_refs=volume_refs, community_catalogs=[str(p) for p in paths], roots=[str(p) for p in g.SEARCH_ROOTS])
    catalogs, origins = language_catalogs(selected)
    for own_ui in g.OUTPUT.parent.glob('*.json'):
        for k,v in read_catalog(own_ui).items():
            catalogs['CN'][k] = v
            origins['CN'][k] = str(own_ui)
    volume_keys = set(volume_refs) | {k for k in catalogs['EN'] if re.search('volume',k,re.I) and k.startswith(('UI_', 'IGUI_', 'Sandbox_'))}
    report['volume_settings'] = {k: {'en':catalogs['EN'].get(k), 'cn':catalogs['CN'].get(k), 'source':origins['EN'].get(k), 'cn_source':origins['CN'].get(k), 'references':volume_refs.get(k,[])} for k in sorted(volume_keys)}
    report['missing_sources'] = {k: sorted(sound_origins[k]) for k in missing}
    report['missing_volume_text'] = {k:v for k,v in report['volume_settings'].items() if v['en'] and re.search('[A-Za-z]',v['en']) and not g.contains_han(v['cn'] or '')}
    REPORT.mkdir(parents=True, exist_ok=True)
    (REPORT / '扫描结果.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
    print(json.dumps({k:v for k,v in report.items() if k not in {'missing_sounds','volume_refs','community_catalogs','volume_settings','missing_sources'}}, ensure_ascii=False, indent=2))
    print('missing_sounds=',len(missing), 'volume_refs=',len(volume_refs))

if __name__ == '__main__':
    main()

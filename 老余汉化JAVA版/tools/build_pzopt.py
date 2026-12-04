"""Build PZ Optimization display catalogs from the reviewed source inventory."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SLOT = re.compile(r'\x01|%(?:[0-9]+\$)?[-+# 0,(]*[0-9]*(?:\.[0-9]+)?[sdfegGxXiu%](?![A-Za-z])')
SEARCH = {'lighting':'光照','shadow':'阴影','reflection':'反射','cache':'缓存','zombie':'僵尸','corpse':'尸体',
          'frame':'帧率','thread':'线程','tree':'树木','blood':'血迹','rain':'雨','fog':'雾','cloud':'云',
          'texture':'纹理','upscaler':'超分辨率','memory':'内存','gpu':'显卡','cpu':'处理器','hdr':'高动态范围',
          'performance':'性能','animation':'动画','vehicle':'车辆','sound':'声音','render':'渲染'}

def js(value):
    return json.dumps(value, ensure_ascii=False)

def parts(source):
    literals, types, start = [], [], 0
    current = ''
    for match in SLOT.finditer(source):
        current += source[start:match.start()]
        if match.group() == '%%':
            current += '%'
        else:
            literals.append(current)
            types.append(match.group())
            current = ''
        start = match.end()
    literals.append(current + source[start:])
    return literals, types

def prepare():
    manifest = json.loads((ROOT / 'mod_manifest.json').read_text(encoding='utf-8'))
    target = manifest['targets']['PZ_Optimization']
    folder = ROOT / target['reviewDirectory']
    inventory = json.loads((folder / 'inventory.json').read_text(encoding='utf-8'))
    assert inventory['version'] == target['upstreamVersion']
    original = json.loads((folder / 'records-reviewed.json').read_text(encoding='utf-8'))
    current = json.loads((folder / 'source.json').read_text(encoding='utf-8'))
    assert {row['source'] for row in original} == {row['source'] for row in current}
    assert len(original) == len(current) and all(row['status'] == 'reviewed' for row in original)
    byid = {row['id']: row for row in original}
    assert len(byid) == len(original)
    records, ui, mappings = [], {}, {}
    for row in original:
        draft = byid[row['id']]
        assert draft['source'] == row['source']
        value = draft['translation']
        if value is not None:
            value = value.replace('性能悬浮窗口', '性能浮层').replace('性能悬浮窗', '性能浮层')
        entry = dict(row, translation=value, reason=draft['reason'], status='reviewed')
        if value is not None:
            key = f"UI_LaoYu_Pzopt_{row['id']:04d}"
            entry['key'] = key
            ui[key] = value
            mappings[row['source']] = {'key': key}
        records.append(entry)
    overlay_records = json.loads((folder / 'overlay-reviewed.json').read_text(encoding='utf-8'))
    overlay = {row['source']: row['translation'] for row in overlay_records}
    for row in overlay_records:
        assert row['status'] == 'reviewed'
        assert parts(row['source'])[1] == parts(row['translation'])[1], row['source']
        ui[row['key']] = row['translation']
    ui['UI_LaoYu_Pzopt_UltraPerformance'] = '极致性能'
    ui['UI_optionscreen_binding_Toggle performance overlay'] = '切换性能浮层'
    for word, value in SEARCH.items():ui['UI_LaoYu_Pzopt_Search_'+word] = value
    dynamic = json.loads((folder / 'dynamic-reviewed.json').read_text(encoding='utf-8'))
    for row in dynamic:
        assert row['status'] == 'reviewed'
        row['key'] = 'UI_LaoYu_Pzopt_Dynamic_' + row['id']
        ui[row['key']] = row['translation']
    source_dir = ROOT / 'translation_sources/PZ_Optimization'
    source_dir.mkdir(parents=True, exist_ok=True)
    (source_dir / 'UI.json').write_text(js(ui) + '\n', encoding='utf-8')
    (folder / 'translation.json').write_text(js(records) + '\n', encoding='utf-8')
    (ROOT / target['reviewFile']).write_text(
        js({'version': inventory['version'], 'records': records, 'overlay': overlay_records, 'dynamic': dynamic,
            'sourceInventory': str((folder / 'source.json').relative_to(ROOT)).replace('\\', '/'),
            'upstreamSnapshot': str((folder / 'upstream-files.json').relative_to(ROOT)).replace('\\', '/'),
            'display_strings': len(mappings), 'technical_strings': len(records) - len(mappings)}) + '\n', encoding='utf-8')
    client = ROOT / 'Contents/mods/LaoYuTranslationJava/common/media/lua/client'
    lines = ['LaoYuPzoptData = {']
    for source, row in mappings.items():
        lines.append('    [' + js(source) + '] = { key = ' + js(row['key']) + ' },')
    lines.append('}')
    lines.append('LaoYuPzoptDynamic = {')
    for row in dynamic:
        lines.append('    { pattern = '+js(row['pattern'])+', key = '+js(row['key'])+
                     (', rawSecond = true' if row.get('rawSecond') else '')+' },')
    lines.append('}')
    lines.append('LaoYuPzoptSearch = {')
    for word in SEARCH:lines.append('    ['+js(word)+'] = '+js('UI_LaoYu_Pzopt_Search_'+word)+',')
    lines.append('}')
    (client / 'LaoYu_PzoptData.lua').write_text('\n'.join(lines) + '\n', encoding='utf-8')
    (client / 'LaoYu_PzoptLocalization.lua').write_bytes((ROOT / 'tools/pzopt_runtime.lua').read_bytes())
    return ui, overlay

def java_catalog(generated):
    _, overlay = prepare()
    lines = ['package laoyu.pzopt;', 'import java.util.*;', 'import java.util.regex.Pattern;',
             'final class Strings {', 'record Template(Pattern pattern,String prefix,String[] required,String[] parts) {}',
             'static final Map<String,String> TEXT; static final List<Template> TEMPLATES;',
             'static { Map<String,String> text=new HashMap<>(); List<Template> templates=new ArrayList<>();']
    for source, value in overlay.items():
        lines.append('text.put(' + js(source) + ',' + js(value) + ');')
        # Recipes retain their own argument boundaries through StringConcatFactory.
        if '\x01' in source:
            continue
        literal, slots = parts(source)
        target, target_slots = parts(value)
        if not slots or not any(part.strip() for part in literal):
            continue
        assert len(slots) == len(target_slots)
        pattern = '^' + '(.*?)'.join(re.escape(part) for part in literal) + '$'
        required = [part for part in literal if part.strip()]
        arr = lambda values: 'new String[]{' + ','.join(js(s) for s in values) + '}'
        lines.append('templates.add(new Template(Pattern.compile(' + js(pattern) + ',Pattern.DOTALL),'
                     + js(literal[0]) + ',' + arr(required) + ',' + arr(target) + '));')
    lines += ['TEXT=Map.copyOf(text); TEMPLATES=List.copyOf(templates); }', '}']
    folder = generated / 'laoyu/pzopt'
    folder.mkdir(parents=True, exist_ok=True)
    (folder / 'Strings.java').write_text('\n'.join(lines) + '\n', encoding='utf-8')

if __name__ == '__main__':
    ui, _ = prepare()
    print(f'[PZ Optimization] prepared {len(ui)} UI keys')

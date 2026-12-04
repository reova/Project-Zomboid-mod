"""Compile the reviewed catalog, preserving author/workshop provenance."""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]
def enc(s):
    data=s.encode('utf-16-be')
    return ','.join(f'{int.from_bytes(data[i:i+2], "big"):X}' for i in range(0,len(data),2))

catalog=json.loads((ROOT/'catalog.json').read_text(encoding='utf-8'))
assert catalog['format']==1 and len(catalog['groups'])==8
assert len({r['id'] for r in catalog['mods']}) == len(catalog['mods'])
by_workshop={};by_author={}
for m in catalog['mods']:
    prefix=m['work_label']+'｜'
    assert m['note']==m['work_label']+('｜'+m['function'] if m['function'] else '')
    if m['workshop_id']:
        assert by_workshop.setdefault(m['workshop_id'],prefix)==prefix
    assert by_author.setdefault(m['author_key'],m['author'])==m['author']
lua=['-- Generated from catalog.json; Unicode is encoded for the game Kahlua VM.',
     'return { format = 1, version = "'+catalog['version']+'", groups = {']
for g in catalog['groups']:
    lua.append('    { key = "%s", name = "%s" },' % (g['key'],enc(g['name'])))
lua.append('}, mods = {')
for m in catalog['mods']:
    fields=['id = "%s"'%enc(m['id']),'group = "%s"'%m['group']]
    if 'note' in m: fields.append('note = "%s"'%enc(m['note']))
    lua.append('    { '+', '.join(fields)+' },')
lua.append('} }')
target=ROOT/'Contents/mods/中文模组备注与分类预设/42/media/lua/shared/CNModPresets/Data.lua'
target.write_text('\n'.join(lua)+'\n',encoding='ascii')
test=ROOT/'tests';test.mkdir(exist_ok=True)
(test/'catalog-expected.tsv').write_text('\n'.join(m['id']+'\t'+m['group']+'\t'+m.get('note','') for m in catalog['mods'])+'\n',encoding='utf-8')
print(f'Catalog: {len(catalog["mods"])} notes/memberships, {len(catalog["groups"])} folders; workshop prefix checks passed')

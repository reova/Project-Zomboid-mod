"""Materialize reviewed translations and source-backed legacy Chinese recovery."""
from pathlib import Path
import collections, re, sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json
from scan_local_20260912 import readlang
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/upstream-20261009';REVIEW=ROOT/'translation_reviews/upstream-20261009-zh-CN'

def main():
    mods={r['id']:r for r in load_json(D/'inventory.json')}
    reviewed=load_json(REVIEW/'reviewed-translations.json')
    recovered={};legacy={};used=set();text=['# 本轮补充译文','']
    for group in ('settings','items','interface'):
        rows=load_json(D/(group+'-source.json'));result={'translations':{},'excluded':{}}
        for r in rows:
            mid,k=r['modId'],r['key'];value=None
            if k=='IGUI_OBNOXPN_FaqCompatExample3':
                result['excluded'][k]='兼容性示例中的模组原名列表，保持识别名称';continue
            if k in reviewed: value=reviewed[k];used.add(k)
            elif mid=='PzkVanillaPlusCarPack' and re.fullmatch(r'Base\.\d+_Water_Tank(?:_Tainted)?[123]',k):
                value='污水箱' if '_Tainted' in k else '水箱'
            else:
                if mid not in legacy:
                    legacy[mid]={}
                    for layer in dict.fromkeys([mods[mid]['commonDir'],mods[mid]['versionDir']]):
                        if layer:legacy[mid].update(readlang(Path(layer),'CN'))
                old=legacy[mid].get(r['originalKey'])
                if old and re.search('[\u3400-\u9fff]',old['value']):
                    value=old['value'];recovered[k]={'modId':mid,'source':old['file'],'translation':value}
            if value is None and k=='Base.RS_WaterFilter':value='滤水器'
            if value is None: raise AssertionError(('unreviewed',r))
            result['translations'][k]=value
            text.extend([f'## {mid} — {k}',r['value'],'',value,''])
        dump_json(D/(group+'-result.json'),result)
    dump_json(D/'recovered-legacy.json',recovered)
    unused=set(reviewed)-used
    # Source entries that became covered after a new upstream or normalization pass stay reviewed, not emitted.
    dump_json(D/'reviewed-unused.json',sorted(unused))
    (REVIEW/'translation.md').write_text('\n'.join(text)+'\n',encoding='utf-8')
    print('recovered',len(recovered),'unused',unused)

if __name__=='__main__':main()

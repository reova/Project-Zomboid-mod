"""Read current installed mods into a new audit without replacing prior reviews."""
from pathlib import Path
import contextlib, io, json, sys
sys.dont_write_bytecode = True
import scan_local_20260912 as scan

OUT = scan.ROOT / 'reports/upstream-20261009'
OUT.mkdir(parents=True, exist_ok=True)
scan.OUT = OUT
original_readlang = scan.readlang

def readlang(base, lang):
    if lang != 'CN': return original_readlang(base, lang)
    rows = {}
    valid = {p.name for p in (scan.GAME/'media/lua/shared/Translate/CN').glob('*.json')}
    for p in sorted((base/'media/lua/shared/Translate/CN').glob('*.json')):
        if p.name not in valid: continue
        try: values = json.loads(p.read_text(encoding='utf-8-sig'))
        except (ValueError, UnicodeError): continue
        if isinstance(values,dict):
            rows.update({k:{'value':v,'file':str(p),'line':0,'category':p.stem} for k,v in values.items() if isinstance(v,str)})
    return rows

scan.readlang = readlang
if __name__ == '__main__':
    stream = io.StringIO()
    with contextlib.redirect_stdout(stream): scan.main()
    (OUT/'scan-summary.txt').write_text(stream.getvalue(), encoding='utf-8')
    old = {r['id']:r for r in scan.json.loads((scan.ROOT/'reports/review-20261002/inventory.json').read_text(encoding='utf-8'))}
    now = {r['id']:r for r in scan.json.loads((OUT/'inventory.json').read_text(encoding='utf-8'))}
    scan.dump(OUT/'inventory-delta.json', {'added':[now[k] for k in now.keys()-old.keys()], 'removed':[old[k] for k in old.keys()-now.keys()]})
    missing = json.loads((OUT/'missing.json').read_text(encoding='utf-8'))
    print(json.dumps({'mods':len(now),'added':len(now.keys()-old.keys()),'removed':len(old.keys()-now.keys()),'missing':len(missing)},ensure_ascii=False))

from pathlib import Path
import sys,json
sys.dont_write_bytecode=True
import scan_local_20260912 as scan
scan.OUT=scan.ROOT/'reports/review-20261002'
scan.OUT.mkdir(parents=True,exist_ok=True)
scan.main()
old={r['id'] for r in json.loads((scan.ROOT/'reports/new-20260921/inventory.json').read_text(encoding='utf-8'))}
new=json.loads((scan.OUT/'inventory.json').read_text(encoding='utf-8'))
scan.dump(scan.OUT/'new-mods.json',[r for r in new if r['id'] not in old])
print('INVENTORY_DELTA',len(new),len({r['id'] for r in new}-old),len(old-{r['id'] for r in new}))

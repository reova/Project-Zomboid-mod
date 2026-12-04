from pathlib import Path
import sys,json
sys.dont_write_bytecode=True
import scan_local_20260912 as scan
scan.OUT=scan.ROOT/'reports/new-20260921'
scan.OUT.mkdir(parents=True,exist_ok=True)
scan.main()
old={r['id'] for r in json.loads((scan.ROOT/'reports/full-20260912/inventory.json').read_text(encoding='utf-8'))}
new=json.loads((scan.OUT/'inventory.json').read_text(encoding='utf-8'))
targets=[r for r in new if r['id'] not in old or '3800233932' in r['dir']]
scan.dump(scan.OUT/'new-mods.json',targets)
print('NEW_MODS',[(r['id'],r['name']) for r in targets])

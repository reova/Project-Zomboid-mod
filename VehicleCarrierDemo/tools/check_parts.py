from pathlib import Path
import re,sys,json
r=Path(__file__).resolve().parents[1];game=Path(sys.argv[1]) if len(sys.argv)>1 else Path('E:/Steam/steamapps/common/ProjectZomboid')
known=set()
for f in (game/'media/scripts/generated/items').glob('*.txt'):
 known.update('Base.'+x for x in re.findall(r'^\s*item\s+(\w+)\s*$',f.read_text(encoding='utf-8-sig'),re.M))
m=r/'Contents/mods/Flatbed Recovery Truck/42/media';script=(m/'scripts/VCD_Carrier.txt').read_text()
known.update('Base.'+x for x in re.findall(r'\bitem\s+(\w+)\s*\{',script))
references=set(re.findall(r"'?(Base\.[A-Za-z0-9_]+)'?",(m/'lua/client/VCD/Parts.lua').read_text()))
missing=references-known
assert not missing,missing
for lang in ['CN','EN']:
 for filename in ['IG_UI.json','ItemName.json','UI.json']:
  data=json.loads((m/'lua/shared/Translate'/lang/filename).read_text(encoding='utf-8'));assert data
print('PASS',len(references),'real registered vehicle component item IDs and B42 localization files')

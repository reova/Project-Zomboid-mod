from pathlib import Path
import json,re,sys
sys.dont_write_bytecode=True
from scan_vanilla_debug import literals
ROOT=Path(__file__).resolve().parents[1];GAME=Path('E:/steam/steamapps/common/ProjectZomboid');D=ROOT/'reports/debug-context-20260916';D.mkdir(exist_ok=True)
mapping=json.loads((ROOT/'reports/debug-20260916/mapping.json').read_text(encoding='utf-8'))
rows={}
for p in (GAME/'media/lua/client').rglob('*.lua'):
 text=p.read_text(encoding='utf-8-sig',errors='replace')
 if 'addDebugOption' not in text and not any(s in p.name for s in ('DebugContext','AdminContext','InventoryPaneContext','WorldObjectContext')):continue
 for n,line in enumerate(text.splitlines(),1):
  if line.lstrip().startswith('--') or not re.search(r':add(?:Debug)?Option(?:OnTop)?\(',line):continue
  if 'getText(' in line or 'getTextOrNull(' in line:continue
  for value,a,b in literals(line):
   if not re.search('[A-Za-z]{2}',value) or value.startswith(('UI_','IGUI_','ContextMenu_')):continue
   if value in mapping:continue
   rows.setdefault(value,{'value':value,'file':str(p),'line':n,'code':line.strip()})
(D/'missing.json').write_text(json.dumps(list(rows.values()),ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
for value,r in rows.items():print(value+' | '+r['code'])
print('MISSING',len(rows))

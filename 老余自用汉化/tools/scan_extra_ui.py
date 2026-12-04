from pathlib import Path
import json,re,hashlib
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/full-20260912'
mods=json.loads((D/'inventory.json').read_text(encoding='utf-8'));maps=json.loads((D/'maps.json').read_text(encoding='utf-8'))
known={r['value'] for m in maps.values() for r in m['EN'].values()}
known.update(json.loads((D/'hardcoded-translations.json').read_text(encoding='utf-8')))
out={}
for m in mods:
 for layer in dict.fromkeys([m['commonDir'],m['versionDir']]):
  if not layer:continue
  for p in (Path(layer)/'media/lua').rglob('*.lua'):
   if 'Translate' in p.parts:continue
   lines=p.read_text(encoding='utf-8-sig',errors='replace').splitlines()
   for i,line in enumerate(lines,1):
    if line.lstrip().startswith('--'):continue
    if not re.search(r':(?:drawText\w*|setTooltip|addOption|addTickBox|addComboBox|addSlider|addTextEntry|addTitle|addDescription|addButton|addKeyBind|setTitle|setName)\s*\(|\bIS(?:Button|Label|TextEntryBox):new\(',line):continue
    for quote,v in re.findall(r'([\"\x27])((?:\\.|[^\"\x27])*)[\"\x27]',line):
     if v in known or re.search('[\u3400-\u9fff]',v) or not re.search(r'[A-Za-z]{3}',v):continue
     if ' ' not in v and not v in ('Enabled','Disabled','Default','Volumes','Duration','Admin','Refresh','Apply','Cancel','Submit','Overview'):continue
     key='UI_LaoYu_Literal_'+hashlib.sha256(v.encode()).hexdigest()[:12]
     row=out.setdefault(v,{'key':key,'value':v,'modId':m['id'],'file':str(p),'line':i,'code':line.strip(),'mods':[]})
     if m['id'] not in row['mods']:row['mods'].append(m['id'])
(D/'extra-ui-source.json').write_text(json.dumps(list(out.values()),ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('extra ui candidates',len(out))

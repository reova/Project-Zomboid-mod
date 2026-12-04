"""Audit vanilla debug/admin UI string literals and translation references."""
from pathlib import Path
import re,json,hashlib,sys
ROOT=Path(__file__).resolve().parents[1];GAME=Path('E:/steam/steamapps/common/ProjectZomboid');D=ROOT/'reports/debug-20260916'
D.mkdir(parents=True,exist_ok=True)
def dump(name,value):(D/name).write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def loadlang(root,lang):
 vals={}
 for p in (root/'media/lua/shared/Translate'/lang).glob('*.json'):
  try: data=json.loads(p.read_text(encoding='utf-8-sig'))
  except Exception:continue
  vals.update({k:{'value':v,'file':str(p),'category':p.stem} for k,v in data.items() if isinstance(v,str)})
 return vals
def literals(line):
 i=0
 while i<len(line):
  if line[i:i+2]=='--':break
  if line[i] not in ('"',"'"):i+=1;continue
  quote=line[i];start=i;i+=1;chars=[]
  while i<len(line) and line[i]!=quote:
   if line[i]=='\\' and i+1<len(line):
    c=line[i+1];chars.append({'n':'\n','t':'\t','r':'\r'}.get(c,c));i+=2
   else:chars.append(line[i]);i+=1
  if i<len(line):yield ''.join(chars),start,i+1
  i+=1
def main():
 en=loadlang(GAME,'EN');cn=loadlang(GAME,'CN')
 ws=Path('E:/steam/steamapps/workshop/content/108600')
 for wid in ('3556540080','3488835702'):
  for layer in (ws/wid/'mods').glob('*/*'):
   for k,v in loadlang(layer,'CN').items():cn.setdefault(k,v)
 files=[p for p in (GAME/'media/lua/client').rglob('*.lua') if any(s in p.as_posix().lower() for s in ('debug','adminpanel','vehicleeditor','attachmenteditor','worldmapeditor'))]
 raw={};refs=set();fingerprints={};excluded=[]
 for p in files:
  txt=p.read_text(encoding='utf-8-sig',errors='replace');fingerprints[str(p)]=hashlib.sha256(p.read_bytes()).hexdigest()
  lines=txt.splitlines()
  for n,line in enumerate(lines,1):
   if line.lstrip().startswith('--'):continue
   for value,a,b in literals(line):
    if value in en:
     refs.add(value);continue
    if value.startswith(('IGUI_','UI_','ContextMenu_','Tooltip_')):refs.add(value);continue
    if not re.search('[A-Za-z]{2}',value) or re.search('[\u3400-\u9fff]',value):continue
    if line.lstrip().startswith(('require ','print(','print (')):continue
    if re.search(r'[/\\]|^[\w]+(?:\.[\w]+)+$',value):continue
    if ' ' not in value and not re.match(r'^[A-Z][a-z]+[:?!.]?$',value) and value not in ('OK','ALL','NONE','CLOSE','ADD','REMOVE','DELETE'):continue
    key='UI_LaoYu_Debug_'+hashlib.sha256(value.encode()).hexdigest()[:12]
    row=raw.setdefault(value,{'key':key,'value':value,'file':str(p),'line':n,'code':line.strip(),'context':'\n'.join(lines[max(0,n-3):min(len(lines),n+2)]),'occurrences':[]})
    row['occurrences'].append({'file':str(p),'line':n})
 missing=[];reuse={}
 for key in sorted(refs):
  if key in cn and re.search('[\u3400-\u9fff]',cn[key]['value']):continue
  if key in en:missing.append({'key':key,**en[key],'kind':'standard'})
 for value,row in raw.items():
  keys=[k for k,v in en.items() if v['value']==value and k in cn and re.search('[\u3400-\u9fff]',cn[k]['value'])]
  if keys and len({cn[k]['value'] for k in keys})==1:reuse[row['key']]={'key':keys[0],'value':cn[keys[0]]['value']}
 candidates=[r for r in raw.values() if r['key'] not in reuse]
 dump('raw.json',list(raw.values()));dump('reuse.json',reuse);dump('standard-source.json',missing);dump('fingerprints.json',fingerprints)
 # Sort stable across files; split by source context into manageable translation chunks.
 candidates.sort(key=lambda r:(r['file'],r['line']))
 groups=[candidates[i::3] for i in range(3)]
 for i,rows in enumerate(groups,1):dump('chunk-'+str(i)+'-source.json',rows)
 print(json.dumps({'files':len(files),'literal_candidates':len(raw),'reuse_existing_cn':len(reuse),'standard_missing':len(missing),'chunks':[len(r) for r in groups],'words':sum(len(r['value'].split()) for r in candidates)},ensure_ascii=False))
if __name__=='__main__':main()

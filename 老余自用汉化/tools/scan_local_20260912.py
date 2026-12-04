"""Inventory via installed PZ parser, then audit effective EN/CN and UI literals."""
from pathlib import Path
import json,re,subprocess,sys,collections
ROOT=Path(__file__).resolve().parents[1]; WORK=ROOT.parent
OUT=ROOT/'reports/full-20260912';OUT.mkdir(parents=True,exist_ok=True)
WS=Path('E:/Steam/steamapps/workshop/content/108600'); USER=Path('C:/Users/WINDOWS/Zomboid')
GAME=Path('E:/Steam/steamapps/common/ProjectZomboid')
sys.path.insert(0,str(WORK/'reports'));import mapmodmanager_audit as parser
sys.path.insert(0,str(ROOT/'tools'));from translation_common import parse_sandbox_options,sandbox_required_keys
def dump(p,d):p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def readlang(base,lang):
 out={}
 d=base/'media/lua/shared/Translate'/lang
 if not d.is_dir():return out
 for p in sorted(d.glob('*'),key=lambda x:(x.suffix=='.json',x.name)):
  if p.suffix not in ('.json','.txt'):continue
  # Current game Translator reads CN category JSON only; old TXT is reference,
  # never proof of a working Chinese translation.
  if lang=='CN' and p.suffix!='.json':continue
  try:
   if p.suffix=='.json':
    data=json.loads(p.read_text(encoding='utf-8-sig'));vals={k:(v,0) for k,v in data.items() if isinstance(v,str)}
   else:vals=parser.parse_translate(str(p))
  except Exception:vals=parser.parse_translate(str(p))
  cat=re.sub('_(EN|CN)$','',p.stem,flags=re.I);cat='Sandbox' if cat.lower()=='sandbox' else cat
  for k,(v,line) in vals.items():out[k]={'value':v,'file':str(p),'line':line,'category':cat}
 return out
def localized(v,en=''):
 return bool(re.search('[\u3400-\u9fff]',v)) or (v==en and (not re.search('[A-Za-z]{3}',v) or v.startswith('<IMAGE:') or re.fullmatch(r'[\d\s.%+*/():-]+',v)))
def main():
 roots=list(sorted((USER/'Workshop').glob('*/Contents/mods')))+list(sorted(WS.glob('*/mods')))+[USER/'mods']
 (OUT/'roots.txt').write_text('\n'.join(map(str,roots)),encoding='utf-8')
 source=WORK/'reports/modtag-cn-2026-09-07/ModTagAudit.java'
 subprocess.run(['javac','-cp',str(GAME/'projectzomboid.jar'),'-d',str(OUT),str(source)],check=True)
 cp=str(OUT)+';'+str(GAME/'projectzomboid.jar')
 with (OUT/'inventory.log').open('w',encoding='utf-8') as log:
  subprocess.run(['java','-Dfile.encoding=UTF-8','-cp',cp,'ModTagAudit',str(OUT/'roots.txt'),str(OUT/'inventory.json')],cwd=GAME,stdout=log,stderr=subprocess.STDOUT,check=True)
 mods=json.loads((OUT/'inventory.json').read_text(encoding='utf-8'))
 allmaps={}
 for mod in mods:
  maps={'EN':{},'CN':{}}
  for layer in dict.fromkeys([mod['commonDir'],mod['versionDir']]):
   if layer:
    for lang in maps:maps[lang].update(readlang(Path(layer),lang))
  allmaps[mod['id']]=maps
 external={}
 for mid in ('B42ModTrans_CN','GardeniaTranslate_CN','老余自用汉化'):external.update(allmaps.get(mid,{}).get('CN',{}))
 game=readlang(GAME,'CN'); external={**game,**external}
 missing=[];structural=[];literal=[];summary=[]
 for mod in mods:
  if mod['id'] in ('B42ModTrans_CN','GardeniaTranslate_CN','老余自用汉化'):continue
  en=allmaps[mod['id']]['EN'];cn=allmaps[mod['id']]['CN'];n=0
  for k,row in en.items():
   val=row['value']
   if not re.search('[A-Za-z]{3}',val) or re.search('[\u3400-\u9fff]',val):continue
   own=cn.get(k,{}).get('value','');other=external.get(k,{}).get('value','')
   if localized(own,val) or localized(other,val):continue
   if re.fullmatch(r'(?:<[^>]+>|\s)+',val):continue
   missing.append({'modId':mod['id'],'modName':mod['name'],'key':k,**row,'ownCN':own,'externalCN':other});n+=1
  layers=[Path(s) for s in dict.fromkeys([mod['commonDir'],mod['versionDir']]) if s]
  for base in layers:
   for p in (base/'media').glob('sandbox-options.txt'):
    for k in sorted(sandbox_required_keys(parse_sandbox_options(p))):
     if k not in en and not localized(cn.get(k,{}).get('value','')) and not localized(external.get(k,{}).get('value','')):
      structural.append({'modId':mod['id'],'key':k,'file':str(p)})
   for p in (base/'media/lua').rglob('*.lua'):
    if 'Translate' in p.parts:continue
    for i,line in enumerate(p.read_text(encoding='utf-8-sig',errors='replace').splitlines(),1):
     if line.lstrip().startswith('--'):continue
     if re.search(r'(:add(?:TickBox|ComboBox|Button|KeyBind|TextEntry|Slider|Description|Title)|:create\(|addOption\(|ISLabel:new\(|setTooltip\()',line):
      strs=re.findall(r'[\"\x27]([^\"\x27\n]+)[\"\x27]',line)
      human=[v for v in strs if re.search('[A-Za-z]{3}',v) and (' ' in v or v in ('Enabled','Disabled','Default')) and not re.search('[\u3400-\u9fff]',v)]
      if human:literal.append({'modId':mod['id'],'file':str(p),'line':i,'code':line.strip(),'candidates':human})
  if n:summary.append({'modId':mod['id'],'name':mod['name'],'missing':n})
 dump(OUT/'missing.json',missing);dump(OUT/'structural.json',structural);dump(OUT/'hardcoded.json',literal);dump(OUT/'maps.json',allmaps)
 summary.sort(key=lambda x:-x['missing']);dump(OUT/'summary.json',summary)
 print(json.dumps({'mods':len(mods),'missing_keys':len(missing),'structural_keys':len(structural),'hardcoded_rows':len(literal),'categories':dict(collections.Counter(x['category'] for x in missing)),'targets':summary},ensure_ascii=False))
if __name__=='__main__':main()

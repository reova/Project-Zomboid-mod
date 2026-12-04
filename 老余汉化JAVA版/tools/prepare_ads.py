"""Collect and connect ADS display text, keeping profile APIs and data original."""
import hashlib,json,re,sys
from pathlib import Path
from prepare_pzopt import TOKEN,decode

ROOT=Path(__file__).resolve().parents[1]
UP=Path('E:/Steam/steamapps/workshop/content/108600/3812612054')
MOD=UP/'mods/ProjectViewpointADS/42'
REVIEW=ROOT/'translation_reviews/viewpoint-ads-20261007'

def dump(path,data):
 path.parent.mkdir(parents=True,exist_ok=True)
 path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def key(source):return 'UI_LaoYu_ADS_'+hashlib.sha256(source.encode()).hexdigest()[:12]

def extract():
 rows=[];seen=set();options=[];groups=[];choices={}
 def add(source,name=None,delivery='catalog',**extra):
  name=name or key(source)
  if name not in seen:
   rows.append(dict(key=name,source=source,delivery=delivery,translation=None,status='pending',**extra));seen.add(name)
  return name
 file=MOD/'media/lua/client/PVADS/PVADS_Options.lua';text=file.read_text(encoding='utf-8-sig')
 masked=TOKEN.sub(lambda m:' '*len(m.group()),text)
 for match in re.finditer(r'opts:add(TickBox|KeyBind|Slider|ComboBox)\(',text):
  depth=1
  for end in range(match.end(),len(masked)):
   if masked[end]=='(':depth+=1
   if masked[end]==')':depth-=1
   if depth==0:break
  strings=[decode(m.group()) for m in TOKEN.finditer(text[match.end():end]) if not m.group().startswith('--')]
  row={'id':strings[0],'kind':match.group(1),'name':strings[1],'tooltip':strings[2] if len(strings)>2 else None,
       'call':text[match.start():end+1]}
  options.append(row)
  for field in ['name','tooltip']:
   if row[field]:add(row[field],'UI_LaoYu_ModOptionsText_ProjectViewpointADS_'+row['id']+'_'+field.title(),delivery='modoptions')
  if row['kind']=='ComboBox':
   before=text[max(0,text.rfind('\n',0,match.start())):match.start()]
   var=re.search(r'local\s+(\w+)\s*=\s*$',before).group(1)
   values=[decode(m.group(1)) for m in re.finditer(re.escape(var)+r':addItem\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')',text)]
   choices[row['id']]=values
   for i,value in enumerate(values):add(value,'UI_LaoYu_ADS_Combo_'+row['id']+'_'+str(i+1),delivery='modoptions')
 for kind in ['Title','Description']:
  for m in re.finditer(r'opts:add'+kind+r'\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)',text):
   source=decode(m.group(1));name='UI_LaoYu_ADS_'+kind+'_'+str(len(groups)+1)
   groups.append({'type':kind.lower(),'source':source,'key':name});add(source,name,delivery='modoptions')
 add('Project Viewpoint ADS','UI_LaoYu_ModOptionsTitle_ProjectViewpointADS',delivery='modoptions')
 calib=(MOD/'media/lua/client/PVADS/PVADS_Calibrator.lua').read_text(encoding='utf-8-sig')
 fields=[{'id':m.group(1),'label':m.group(2)} for m in re.finditer(r'key\s*=\s*"([^"]+)",\s*label\s*=\s*"([^"]+)"',calib)]
 for item in fields:add(item['label'])
 for source in ['Step x5','Step x1','Step x0.2','Step x0.05','Picture-in-picture (scopes / red dots)',
  'Hold ADS','Release','Reset','Copy','Save','Probe','Validate','Close','Save failed','no firearm','no local player',
  'Project Viewpoint - ADS calibrator','Copied: %s','Saved to Zomboid/Lua/%s',"Not a number for %s: '%s'",
  'Validation: %s finding(s), see console / Zomboid/Lua/PVADS_validation.txt',
  'mode %s  optic %s  model %s','irons: %s   reticle %s   mag %s',
  'ADS %.2f   misalign %.2f deg   fov %.1f -> %.1f','issue: %s','drawing','not drawn (raise the sight)',
  'PiP %s   lens (%.0f, %.0f) r %.0f px','PiP: not used for this sight',
  'Weapon presence: amount %.2f  view block %.2f  sight %s','probe: %s  need %.2f m  hit at %.2f m',
  'gun: %.2f m (%s, %s)  pose pitch %.1f  yaw %.1f deg','BLOCKED','free','Zero %s',
  'clear','wall','door','window','furniture','vehicle','pistol','revolver','smg','carbine','rifle','sniper','shotgun','lmg',
  'iron','reflex','scope','auto','profile','model','mesh','fallback',
  'Project Viewpoint ADS: another aiming mod is enabled (see console). Sights may not line up.']:
  add(source)
 for caption in ['viewpoint','firstPerson','weaponModel','parentBone','attachSelf','attachments','parts','optic','state','t','misalign','issue','error']:
  add(caption,'UI_LaoYu_ADS_Probe_'+caption)
 ads=(MOD/'src/pvads/ADS.java').read_text(encoding='utf-8-sig')
 for match in re.finditer(r'lastIssue\s*=\s*("(?:\\.|[^"\\])*")',ads):
  value=decode(match.group(1))
  if value:add(value)
 files=[{'file':str(p),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in sorted(MOD.rglob('*'))
  if p.is_file() and (p.suffix in {'.lua','.java','.jar'} or p.name=='mod.info')]
 dump(REVIEW/'records-source.json',rows);dump(REVIEW/'upstream-files.json',files)
 dump(REVIEW/'options-source.json',{'options':options,'groups':groups,'choices':choices,'calibrationFields':fields})
 print(json.dumps({'records':len(rows),'words':sum(len(r['source'].split()) for r in rows),'options':len(options),
  'groups':len(groups),'choice_values':sum(map(len,choices.values())),'calibration_fields':len(fields)},ensure_ascii=False))

def apply():
 records=json.loads((REVIEW/'records-reviewed.json').read_text(encoding='utf-8'))
 originals=json.loads((REVIEW/'records-source.json').read_text(encoding='utf-8'))
 assert len(records)==len(originals)==185
 fmt=lambda value:re.findall(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]',value)
 for row,original in zip(records,originals):
  assert {k:v for k,v in row.items() if k not in {'translation','status'}}=={k:v for k,v in original.items() if k not in {'translation','status'}}
  assert row['status']=='reviewed' and re.search(r'[\u3400-\u9fff]',row['translation'])
  assert fmt(row['source'])==fmt(row['translation']),row['key']
 for item in json.loads((REVIEW/'upstream-files.json').read_text(encoding='utf-8')):
  assert hashlib.sha256(Path(item['file']).read_bytes()).hexdigest()==item['sha256'],item['file']
 options=json.loads((REVIEW/'options-source.json').read_text(encoding='utf-8'))
 translations={row['key']:row['translation'] for row in records}
 catalog={row['key']:row['translation'] for row in records if row['delivery']=='catalog'}
 dump(ROOT/'translation_sources/ViewpointADS/UI.json',catalog)
 manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
 manifest['targets']['ProjectViewpointADS']={'displayName':'后坐力与开镜瞄准','workshopId':'3812612054','upstreamVersion':'1.6.2',
  'sourceDir':'translation_sources/ViewpointADS','reviewFile':str((REVIEW/'records-reviewed.json').relative_to(ROOT)).replace('\\','/'),
  'upstreamJar':str(MOD/'media/java/client/ProjectViewpointADS.jar'),'categories':['UI'],
  'expectedTotal':len(catalog),'expectedCategoryCounts':{'UI':len(catalog)},'enKeys':sorted(catalog)}
 mappings=json.loads((ROOT/'mod_options_titles.json').read_text(encoding='utf-8'));owned='ProjectViewpointADS'
 mappings['titles']=[r for r in mappings['titles'] if owned not in r['modOptionsIds']]
 for name in ['optionTexts','rowTexts','comboValues']:mappings[name]=[r for r in mappings[name] if r['modOptionsId']!=owned]
 base={'modOptionsId':owned,'workshopId':'3812612054','source':'Workshop 3812612054 / Project Viewpoint ADS 1.6.2',
  'sourceFile':'mods/ProjectViewpointADS/42/media/lua/client/PVADS/PVADS_Options.lua'}
 mappings['titles'].append({'modOptionsIds':[owned],'sourceNames':['Project Viewpoint ADS'],
  'zhCN':translations['UI_LaoYu_ModOptionsTitle_ProjectViewpointADS'],'source':base['source']})
 for row in options['options']:
  fields={name:{'sourceValue':row[name],'zhCN':translations['UI_LaoYu_ModOptionsText_ProjectViewpointADS_'+row['id']+'_'+name.title()]}
   for name in ['name','tooltip'] if row.get(name)}
  mappings['optionTexts'].append(dict(base,optionId=row['id'],fields=fields))
 for row in options['groups']:
  mappings['rowTexts'].append(dict(base,rowType=row['type'],sourceValue=row['source'],translationKey=row['key'],zhCN=translations[row['key']]))
 for id,values in options['choices'].items():
  mappings['comboValues'].append(dict(base,optionId=id,values=[{'sourceValue':value,
   'zhCN':translations['UI_LaoYu_ADS_Combo_'+id+'_'+str(i+1)],'translationKey':'UI_LaoYu_ADS_Combo_'+id+'_'+str(i+1)}
   for i,value in enumerate(values)]))
 manifest['mod']['modversion']='1.9.0'
 if owned not in manifest['mod']['loadModAfter']:manifest['mod']['loadModAfter'].append(owned)
 manifest['mod']['description']='为需要Java批准的模组及Viewpoint扩展提供汉化，覆盖Viewpoint、PZ_Optimization、投掷、QOL、屋顶修复、建造、第三人称相机、Source风格移动、跑酷及后坐力与开镜瞄准，并补充23个光影包中文。'
 dump(ROOT/'mod_manifest.json',manifest);dump(ROOT/'mod_options_titles.json',mappings)
 print(json.dumps({'version':'1.9.0','catalog_keys':len(catalog),'generated_keys':len(records)-len(catalog),'options':len(options['options'])},ensure_ascii=False))

if __name__=='__main__':
 if '--apply' in sys.argv:apply()
 else:extract()

"""Snapshot new Viewpoint extension display text without modifying upstream files."""
import hashlib,json,re,sys,zipfile
from pathlib import Path
from viewpoint_classfile import references
from prepare_pzopt import TOKEN,decode

ROOT=Path(__file__).resolve().parents[1]
UP=Path('E:/Steam/steamapps/workshop/content/108600')
REVIEW=ROOT/'translation_reviews/viewpoint-movement-20261007'
TARGETS={
 'ViewpointThirdPerson':('3811587776','ThirdPerson','0.3.8'),
 'ViewpointSourceMovement':('3811141563','SourceMovement','1.0'),
 'ProjectViewpointParkour':('3811645644','Parkour','workshop-20261007'),
}

def dump(path,data):
 path.parent.mkdir(parents=True,exist_ok=True)
 path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def extract():
 records=[];files=[];metadata={};options={}
 def add(target,source,key=None,category='UI',delivery='catalog',**extra):
  key=key or 'UI_LaoYu_'+TARGETS[target][1]+'_'+hashlib.sha256(source.encode()).hexdigest()[:12]
  if any(r['target']==target and r['key']==key for r in records):return key
  records.append(dict(target=target,key=key,category=category,source=source,delivery=delivery,translation=None,status='pending',**extra))
  return key
 def snapshot(path):
  files.append({'file':str(path),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
 for target,(wid,slug,version) in TARGETS.items():
  mod=UP/wid/'mods'/target
  layer=mod/('42.21' if target=='ViewpointThirdPerson' else '42')
  for p in sorted(layer.rglob('*')):
   if p.is_file() and (p.suffix in {'.lua','.json','.jar'} or p.name in {'mod.info','sandbox-options.txt'}):snapshot(p)
  metadata[target]={'workshopId':wid,'upstreamVersion':version,'sourceDir':'translation_sources/'+slug,'layer':str(layer)}
  for p in sorted(layer.glob('media/lua/shared/Translate/EN/*.json')):
   english=json.loads(p.read_text(encoding='utf-8-sig'))
   cn=p.parents[1]/'CN'/p.name
   previous=json.loads(cn.read_text(encoding='utf-8-sig')) if cn.exists() else {}
   for key,value in english.items():add(target,value,key,p.stem,existingTranslation=previous.get(key))
  if target=='ViewpointThirdPerson':continue
  source=layer/'media/lua/client'/('SourceMovement.lua' if target=='ViewpointSourceMovement' else 'ProjectViewpointParkour.lua')
  text=source.read_text(encoding='utf-8-sig');rows=[];groups=[];choices=[]
  if target=='ViewpointSourceMovement':
   title='Source Movement'
   for match in re.finditer(r'opts:add(?:TickBox|KeyBind)\(([^\n]+)\)',text):
    strings=[decode(m.group()) for m in TOKEN.finditer(match.group(1)) if not m.group().startswith('--')]
    rows.append({'id':strings[0],'name':strings[1],'tooltip':strings[2] if len(strings)>2 else None})
   groups=[decode(m.group(1)) for m in re.finditer(r'opts:addTitle\(("[^"\n]+")\)',text)]
  else:
   title='Project Viewpoint Parkour'
   table=text.split('local KEY_ROWS = {',1)[1].split('\n}',1)[0]
   for line in table.splitlines():
    strings=[decode(m.group()) for m in TOKEN.finditer(line) if not m.group().startswith('--')]
    if len(strings)==4:rows.append({'id':strings[0],'name':strings[2],'tooltip':strings[3]})
   combo=re.search(r'menu:addComboBox\("crosshair",\s*("[^"\n]+"),\s*("[^"\n]+")',text)
   rows.append({'id':'crosshair','name':decode(combo.group(1)),'tooltip':decode(combo.group(2))})
   groups=[decode(m.group(1)) for m in re.finditer(r'menu:addTitle\(("[^"\n]+")\)',text)]
   choices=[decode(m.group()) for m in TOKEN.finditer(text.split('local CROSSHAIRS = {',1)[1].split('}',1)[0])]
  base={'modOptionsId':target,'workshopId':wid,'source':'Workshop '+wid+' / '+title,'sourceFile':str(source.relative_to(UP/wid)).replace('\\','/')}
  options[target]=dict(base,title=title,options=rows,groups=groups,choices=choices)
  add(target,title,'UI_LaoYu_ModOptionsTitle_'+target,delivery='modoptions')
  for option in rows:
   for field in ('name','tooltip'):
    if option.get(field):add(target,option[field],f"UI_LaoYu_ModOptionsText_{target}_{option['id']}_{field.title()}",delivery='modoptions')
  for i,group in enumerate(groups):add(target,group,'UI_LaoYu_'+slug+'_Group_'+str(i+1),delivery='modoptions')
  for i,choice in enumerate(choices):add(target,choice,'UI_LaoYu_'+slug+'_Crosshair_'+str(i+1),delivery='modoptions')
 third=ROOT/'build/upstream-third-person-20261007/src/pzmod/viewpointthirdperson'
 jar=UP/'3811587776/mods/ViewpointThirdPerson/42.21/media/java/client/viewpointthirdperson.jar'
 with zipfile.ZipFile(jar) as z:
  constants=set().union(*(references(z.read(n))[1] for n in z.namelist() if n.endswith('.class')))
 third_settings=[]
 for file in ['ThirdPersonRig','VehicleCamera','MouseKeyboard','ControllerLook','ViewpointKeys']:
  text=(third/(file+'.java')).read_text(encoding='utf-8')
  labels=[(m.group(1),m.group(2)) for m in re.finditer(r'LiveSettings\.(?:number|toggle|choice)\("([^"]+)",\s*"([^"]+)"',text)]
  for id,label in labels:
   assert label in constants,label
   third_settings.append({'id':id,'label':label});add('ViewpointThirdPerson',label)
  for m in re.finditer(r'\.describe\("((?:\\.|[^"\\])*)"\)',text):
   value=decode('"'+m.group(1)+'"');assert value in constants,value
   add('ViewpointThirdPerson',value)
 for value in ['Third person','On foot','Combat','Vehicle','Mouse and keyboard','Controller','Keys','Right','Left',
   'Toggle cursor','Swap shoulder','Look around','Hold to look around while you keep walking. In a vehicle, holds the view.',
   'Middle mouse button','D-pad Down','D-pad Up','D-pad Left','D-pad Right','Viewpoint Third Person']:
  add('ViewpointThirdPerson',value)
 options['ViewpointThirdPerson']={'settings':third_settings,'keyIds':['thirdPersonCamera.keys.cursor','thirdPersonCamera.keys.swapShoulder','thirdPersonCamera.keys.lookAround']}
 source_extra=['%.1f tiles/s','Source movement ON','Source movement OFF',
  'Source movement: Jump and Melee are both on %s - rebind one in Options',
  'Source movement: no answer from the server, off for this game',
  'Source movement: server has no ZombieBuddy, its anticheat may pull you back after jumps',
  'Source movement: no player','%s (waiting for server)','%s (multiplayer)','%s (multiplayer, server has no Java side)',
  ' | off: %s',' | last jump refused: %s',' | GRABBED',' | nearest car roof %.2f lv (%s)',
  'collision log (newest first)','side view along %s  %.1f tiles/s  vz %.2f lv/s',
  'top view  z %.2f (level %d +%.2f)','car-area pushback KEPT: %s','car-area pushback ignored: %s',
  'collision: (repeated %s times)','blocked %s%s: %s','on %s','roof %.2f','tent %.2f','in %.2f',
  ' (rising, will clear: speed kept)',' (x%s)','airborne','grounded','facing','velocity','no square','stairs','solid','water']
 sm=UP/'3811141563/mods/ViewpointSourceMovement/42/media/java/SourceMovement.jar'
 with zipfile.ZipFile(sm) as z:
  status=references(z.read('sourcemove/Status.class'))[1]
  for text in status:
   if text.startswith('Source movement %s'):source_extra+=text.split('\n')
 for value in source_extra:add('ViewpointSourceMovement',value)
 names=['Vaulting','Fast sprint','Sliding','Roll landing','Wall running','Climbing','Double jump','Shoving','Drop kick','Kick','Wall scramble','Leap frog']
 for value in names+['Parkour level %s','%s unlocked']:add('ProjectViewpointParkour',value)
 dump(REVIEW/'records-source.json',records);dump(REVIEW/'upstream-files.json',files)
 dump(REVIEW/'options-source.json',options);dump(REVIEW/'targets-source.json',metadata)
 print(json.dumps({'records':len(records),'words':sum(len(r['source'].split()) for r in records),'targets':{t:sum(r['target']==t for r in records) for t in TARGETS}},ensure_ascii=False))

def apply():
 records=json.loads((REVIEW/'records-reviewed.json').read_text(encoding='utf-8'))
 originals=json.loads((REVIEW/'records-source.json').read_text(encoding='utf-8'))
 assert len(records)==len(originals)==288
 placeholders=re.compile(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]')
 for row,original in zip(records,originals):
  assert {k:v for k,v in row.items() if k not in {'translation','status'}}=={k:v for k,v in original.items() if k not in {'translation','status'}}
  assert row['status']=='reviewed' and re.search(r'[\u3400-\u9fff]',row['translation']),row['key']
  assert placeholders.findall(row['source'])==placeholders.findall(row['translation']),row['key']
 for item in json.loads((REVIEW/'upstream-files.json').read_text(encoding='utf-8')):
  assert hashlib.sha256(Path(item['file']).read_bytes()).hexdigest()==item['sha256'],item['file']
 manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
 metadata=json.loads((REVIEW/'targets-source.json').read_text(encoding='utf-8'))
 settings=json.loads((REVIEW/'options-source.json').read_text(encoding='utf-8'))
 mappings=json.loads((ROOT/'mod_options_titles.json').read_text(encoding='utf-8'))
 owned=set(TARGETS)
 mappings['titles']=[r for r in mappings['titles'] if not owned.intersection(r['modOptionsIds'])]
 for section in ['optionTexts','rowTexts','comboValues']:
  mappings[section]=[r for r in mappings[section] if r['modOptionsId'] not in owned]
 bykey={r['key']:r['translation'] for r in records}
 for target,(wid,slug,version) in TARGETS.items():
  catalog={}
  for row in records:
   if row['target']==target and row['delivery']=='catalog':catalog.setdefault(row['category'],{})[row['key']]=row['translation']
  for category,values in catalog.items():dump(ROOT/metadata[target]['sourceDir']/(category+'.json'),values)
  keys=sorted(k for values in catalog.values() for k in values)
  jar=next(Path(metadata[target]['layer']).rglob('*.jar'))
  manifest['targets'][target]={
   'displayName':{'ViewpointThirdPerson':'Viewpoint第三人称相机','ViewpointSourceMovement':'Source风格移动','ProjectViewpointParkour':'Viewpoint跑酷'}[target],
   'sourceDir':metadata[target]['sourceDir'],'reviewFile':str((REVIEW/'records-reviewed.json').relative_to(ROOT)).replace('\\','/'),
   'workshopId':wid,'upstreamVersion':version,'upstreamJar':str(jar),'categories':list(catalog),
   'expectedTotal':len(keys),'expectedCategoryCounts':{c:len(v) for c,v in catalog.items()},'enKeys':keys}
  if target=='ViewpointThirdPerson':continue
  config=settings[target];base={k:config[k] for k in ['modOptionsId','workshopId','source','sourceFile']}
  mappings['titles'].append({'modOptionsIds':[target],'sourceNames':[config['title']],
    'zhCN':bykey['UI_LaoYu_ModOptionsTitle_'+target],'source':base['source']})
  for option in config['options']:
   fields={field:{'sourceValue':option[field],'zhCN':bykey[f"UI_LaoYu_ModOptionsText_{target}_{option['id']}_{field.title()}"]}
    for field in ('name','tooltip') if option.get(field)}
   mappings['optionTexts'].append(dict(base,optionId=option['id'],fields=fields))
  for i,group in enumerate(config['groups']):
   key='UI_LaoYu_'+slug+'_Group_'+str(i+1)
   mappings['rowTexts'].append(dict(base,rowType='title',sourceValue=group,zhCN=bykey[key],translationKey=key))
  if config['choices']:
   mappings['comboValues'].append(dict(base,optionId='crosshair',values=[
    {'sourceValue':value,'zhCN':bykey['UI_LaoYu_'+slug+'_Crosshair_'+str(i+1)],'translationKey':'UI_LaoYu_'+slug+'_Crosshair_'+str(i+1)}
    for i,value in enumerate(config['choices'])]))
 manifest['mod']['modversion']='1.8.0'
 manifest['mod']['description']='为需要Java批准的模组及Viewpoint扩展提供汉化。覆盖Viewpoint、PZ_Optimization、高级投掷、QOL、屋顶修复、第一人称建造、第三人称相机、Source风格移动和跑酷，并补充23个光影包中文。'
 for target in TARGETS:
  if target not in manifest['mod']['loadModAfter']:manifest['mod']['loadModAfter'].append(target)
 dump(ROOT/'mod_manifest.json',manifest);dump(ROOT/'mod_options_titles.json',mappings)
 print(json.dumps({'new_version':'1.8.0','catalog_keys':sum(sum(r['target']==t and r['delivery']=='catalog' for r in records) for t in TARGETS),
   'mod_options':{t:len(c['options']) for t,c in settings.items() if 'options' in c}},ensure_ascii=False))

if __name__=='__main__':
 if '--apply' in sys.argv:apply()
 else:extract()

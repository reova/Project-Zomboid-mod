"""Snapshot the Mod Options text of Immersive Driving and True Weathers & Lighting (read-only on upstream files)."""
import hashlib,json,re,sys
from pathlib import Path
from prepare_pzopt import TOKEN,decode

ROOT=Path(__file__).resolve().parents[1]
UP=Path('E:/Steam/steamapps/workshop/content/108600')
REVIEW=ROOT/'translation_reviews/driving-weather-20261014'
PAGES=[
 # (modOptionsId, workshop id, mod folder, lua file, page title, short slug, version)
 ('ImmersiveDrivingCamera','3817413313','ImmersiveDriving','ImmersiveDrivingCamera_Options.lua','Immersive Driving','Driving','0.18.3'),
 ('ViewpointTrueWeathers','3813908957','ViewpointTrueWeathers','VTW/VTW_Options.lua','True Weathers & Lighting: weather','Weather','3.11.1'),
 ('ViewpointTrueLighting','3813908957','ViewpointTrueWeathers','VTL/VTL_Options.lua','True Weathers & Lighting: lighting','Lighting','3.11.1'),
]
WIPERS=['Wipers: automatic','Wipers: off','Wipers: slow','Wipers: fast']

def dump(path,data):
 path.parent.mkdir(parents=True,exist_ok=True)
 path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def calls(text,names):
 """Yield (name, [arg text]) for every call whose callee ends with one of names, at most the first 7 top level arguments."""
 pattern=re.compile(r'(?<![\w.])(?:\w+[:.])?('+'|'.join(names)+r')\(')
 skip=[(m.start(),m.end()) for m in TOKEN.finditer(text) if m.group().startswith('--')]
 for match in pattern.finditer(text):
  if any(a<=match.start()<b for a,b in skip):continue
  depth=0;args=[];start=match.end();i=start
  while i<len(text):
   m=TOKEN.match(text,i)
   if m and not m.group().startswith('--'):i=m.end();continue
   if m:i=m.end();continue
   c=text[i]
   if c in '({[':depth+=1
   elif c in ')}]':
    if depth==0:args.append(text[start:i]);break
    depth-=1
   elif c==',' and depth==0:args.append(text[start:i]);start=i+1
   i+=1
  yield match.group(1),args

def literal(arg):
 """The Lua string an argument evaluates to (concatenations only), else None."""
 tokens=[m for m in TOKEN.finditer(arg) if not m.group().startswith('--')]
 if not tokens:return None
 rest=TOKEN.sub(lambda m:'' if m.group().startswith('--') else '\0',arg)
 if not re.fullmatch(r'\s*\0(\s*\.\.\s*\0)*\s*',rest):return None
 return ''.join(decode(t.group()) for t in tokens)

def strings(arg):
 return [decode(m.group()) for m in TOKEN.finditer(arg) if not m.group().startswith('--')]

def extract():
 records=[];pages={};files=[]
 for mod_id,wid,folder,lua,title,slug,version in PAGES:
  path=UP/wid/'mods'/folder/'42/media/lua/client'/lua
  text=path.read_text(encoding='utf-8-sig')
  files.append({'file':str(path),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
  options=[];rows=[];combos={}
  order=[]
  for name,args in calls(text,['addTitle','addDescription','addTickBox','addSlider','addKeyBind','addButton','addComboBox','toggle','slider','combo']):
   if name in ('addTitle','addDescription'):
    value=literal(args[0]);assert value,args
    order.append(('title' if name=='addTitle' else 'description',value))
   elif name in ('toggle','slider'):   # Immersive Driving helpers: (id, label, tooltip)
    order.append(('option',literal(args[0]),literal(args[1]),literal(args[2])))
   elif name=='addTickBox' or name=='addKeyBind':
    order.append(('option',literal(args[0]),literal(args[1]),literal(args[3]) if len(args)>3 else None))
   elif name=='addSlider':
    order.append(('option',literal(args[0]),literal(args[1]),literal(args[6]) if len(args)>6 else None))
   elif name=='addButton':
    order.append(('option',literal(args[0]),literal(args[1]),literal(args[2])))
   elif name=='addComboBox':
    order.append(('option',literal(args[0]),literal(args[1]),literal(args[2])))
   elif name=='combo':
    if literal(args[0]) is None:continue    # the helper's own definition: combo(id, name, tooltip, items, selected)
    items=strings(args[3]);order.append(('option',literal(args[0]),literal(args[1]),literal(args[2])));combos[literal(args[0])]=items
  # the Lua-side definition lines of the helpers ("local function toggle(id, label, tooltip)") have no string ids: skipped by literal()
  for entry in order:
   if entry[0]=='option':
    if entry[1] is None:continue
    options.append({'id':entry[1],'name':entry[2],'tooltip':entry[3]})
   else:rows.append({'type':entry[0],'source':entry[1]})
  assert all(o['name'] for o in options),[o for o in options if not o['name']]
  pages[mod_id]={'modOptionsId':mod_id,'workshopId':wid,'version':version,'title':title,'slug':slug,
   'sourceFile':str(path.relative_to(UP/wid)).replace('\\','/'),'options':options,'rows':rows,'combos':combos}
  def add(kind,source,**extra):
   records.append(dict(page=mod_id,kind=kind,source=source,translation=None,status='pending',**extra))
  add('page-title',title)
  for r in rows:add('row-'+r['type'],r['source'])
  for o in options:
   add('option-name',o['name'],option=o['id'])
   if o['tooltip']:add('option-tooltip',o['tooltip'],option=o['id'])
  for option,items in combos.items():
   for item in items:add('combo-value',item,option=option)
 for message in WIPERS:records.append(dict(page='wipers',kind='halo',source=message,translation=None,status='pending'))
 dump(REVIEW/'records-source.json',records);dump(REVIEW/'pages-source.json',pages);dump(REVIEW/'upstream-files.json',files)
 print(json.dumps({'records':len(records),'words':sum(len(r['source'].split()) for r in records),
  'pages':{k:{'options':len(v['options']),'rows':len(v['rows']),'combos':len(v['combos'])} for k,v in pages.items()}},ensure_ascii=False))

if __name__=='__main__':extract()

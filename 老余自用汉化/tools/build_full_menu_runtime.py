from pathlib import Path
import json,re,hashlib,sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/full-20260912'
def luaquote(s):
 return '"'+''.join('\\%03d'%b if b<32 or b>126 else '\\'+chr(b) if b in (34,92) else chr(b) for b in s.encode('utf-8'))+'"'
def main():
 maps=load_json(D/'maps.json'); reviewed=load_json(D/'hardcoded-translations.json'); sources=load_json(D/'hardcoded.json')
 extra=load_json(D/'extra-ui-source.json');result=load_json(D/'extra-ui-result.json')
 assert {x['key'] for x in extra}==set(result['translations'])|set(result['excluded'])
 mapping={};private={};reuse={}
 for mid,lang in maps.items():
  for key,row in lang['EN'].items():
   if not key.startswith(('UI_','IGUI_','ContextMenu_','Sandbox_','Tooltip_')):continue
   for owner in (mid,'B42ModTrans_CN','GardeniaTranslate_CN'):
    cn=maps.get(owner,{}).get('CN',{}).get(key,{}).get('value','')
    if re.search('[\u3400-\u9fff]',cn):reuse[(mid,row['value'])]=key
 def add(text,zh,mods):
  if not text or not re.search('[\u3400-\u9fff]',zh):return
  reference=next((reuse[(mid,text)] for mid in mods if (mid,text) in reuse),None)
  if reference and text not in mapping:
   mapping[text]={'key':reference,'mods':list(mods)};return
  key='UI_LaoYu_Literal_'+hashlib.sha256(text.encode()).hexdigest()[:12]
  if text in mapping:
   if key in private:assert private[key]==zh,(text,private[key],zh)
   mapping[text]['mods']=sorted(set(mapping[text]['mods'])|set(mods));return
  private[key]=zh;mapping[text]={'key':key,'mods':list(mods)}
 for row in sources:
  for text in row['candidates']:
   if text in reviewed:add(text,reviewed[text],[row['modId']])
 for row in extra:
  if row['key'] in result['translations']:add(row['value'],result['translations'][row['key']],row['mods'])
 for text,row in load_json(D/'runtime-extra.json').items():add(text,row['value'],row['mods'])
 prefixes={"Power Grid Status: ","Failed to load player list: ","Computer Condition: ","Attempt number: ","Bank balance: $","Total money hacked. $","AOL | America Online - ","Account Balance $","Wallet Balance ","Wallet Balance: $","Transaction fee: ","Fee: $","Current Grime: ","DBG: Part ID: ","DBG: Can Gain Part XP: ","Tracking items:","Floating items:","Player ID:","Selecting loads overlay and light from ","Selecting loads overlay settings from ","Selecting loads light settings from ","AVAILABLE ONLY IN DEBUG (mod must be updated to "}
 # Existing option mappings already carry reviewed translations and private keys.
 opts=load_json(ROOT/'mod_options_titles.json')
 for row in sources:
  for text in row['candidates']:
   if text in mapping:continue
   choices=[]
   for entry in opts.get('titles',[]):
    if text in entry['sourceNames']:choices.append(entry['zhCN'])
   for entry in opts.get('optionTexts',[]):
    choices += [v['zhCN'] for v in entry['fields'].values() if v['sourceValue']==text]
   for entry in opts.get('rowTexts',[]):
    if entry['sourceValue']==text:choices.append(entry['zhCN'])
   if choices and len(set(choices))==1:add(text,choices[0],[row['modId']])
 m=load_json(ROOT/'mod_manifest.json');name='FullLocalRuntime'
 t={'workshopId':'local','localSource':str(ROOT),'modId':'老余自用汉化','displayName':'已安装模组硬编码界面','sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':sorted(private),'expectedTotal':len(private),'expectedCategoryCounts':{'UI':len(private)}}
 m['targets'][name]=t;dump_json(ROOT/'mod_manifest.json',m)
 dump_json(ROOT/t['sourceDir']/'UI.json',private);dump_json(ROOT/t['enSnapshot'],{'keys':sorted(private),'count':len(private),'generated_from':'reviewed-hardcoded-UI'})
 client=ROOT/'Contents/mods/老余自用汉化/common/media/lua/client'
 lines=['-- Generated from reviewed installed-mod UI text.','LaoYuFullMenuData = {']
 for text,row in sorted(mapping.items()):
  row['prefix']=text in prefixes
  lines.append('['+luaquote(text)+']={key='+luaquote(row['key'])+',prefix='+('true' if row['prefix'] else 'false')+',mods={'+','.join(luaquote(x) for x in row['mods'])+'}},')
 lines.append('}')
 (client/'LaoYu_FullMenuData.lua').write_text('\n'.join(lines)+'\n',encoding='ascii')
 (client/'LaoYu_FullMenuRuntime.lua').write_bytes((ROOT/'tools/full_menu_runtime.lua').read_bytes())
 dump_json(D/'runtime-mapping.json',mapping)
 print('UI literal entries',len(private))
if __name__=='__main__':main()

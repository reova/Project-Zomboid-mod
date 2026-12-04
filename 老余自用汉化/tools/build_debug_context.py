from pathlib import Path
import hashlib,sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json
from build_full_menu_runtime import luaquote
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/debug-context-20260916'
translations=load_json(D/'translations.json');translations.update(load_json(D/'story-translations.json'))
for row in load_json(D/'stories.json')['rows']:
 translations.setdefault(row['name'],row['name']+'（场景）')
private={'UI_LaoYu_DebugContext_On':'（开启）','UI_LaoYu_DebugContext_Off':'（关闭）'};mapping={}
for text,zh in translations.items():
 key='UI_LaoYu_DebugContext_'+hashlib.sha256(text.encode()).hexdigest()[:12]
 private[key]=zh;mapping[text]=key
prefixes=sorted([s for s in translations if s.endswith(' ')],key=len,reverse=True)
m=load_json(ROOT/'mod_manifest.json');name='VanillaDebugContext'
t={'workshopId':'local','localSource':'E:/steam/steamapps/common/ProjectZomboid','modId':'老余自用汉化','displayName':'原版右键调试菜单','sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':sorted(private),'expectedTotal':len(private),'expectedCategoryCounts':{'UI':len(private)}}
m['targets'][name]=t;m['mod']['modversion']='1.5.2';dump_json(ROOT/'mod_manifest.json',m)
dump_json(ROOT/t['sourceDir']/'UI.json',private);dump_json(ROOT/t['enSnapshot'],{'keys':t['enKeys'],'count':len(private),'generated_from':'context-menu source and native story names'})
client=ROOT/'Contents/mods/老余自用汉化/common/media/lua/client'
lines=['LaoYuDebugContextData = {']+[f'[{luaquote(s)}]={luaquote(k)},' for s,k in sorted(mapping.items())]+['}','LaoYuDebugContextPrefixes = {']+[luaquote(s)+',' for s in prefixes]+['}']
(client/'LaoYu_DebugContextData.lua').write_text('\n'.join(lines)+'\n',encoding='ascii')
(client/'LaoYu_DebugContextRuntime.lua').write_bytes((ROOT/'tools/debug_context_runtime.lua').read_bytes())
(client/'LaoYu_VanillaDebugRuntime.lua').write_bytes((ROOT/'tools/vanilla_debug_runtime.lua').read_bytes())
dump_json(D/'mapping.json',{s:{'key':k} for s,k in mapping.items()})
print('Context menu keys',len(private),'prefixes',len(prefixes))

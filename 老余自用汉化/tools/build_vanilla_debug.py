"""Build reviewed vanilla debug display data and private translation sources."""
from pathlib import Path
import json,re,hashlib,shutil,sys
sys.dont_write_bytecode=True
from translation_common import load_json,dump_json
from build_full_menu_runtime import luaquote
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/debug-20260916'
categories={'Animation':'动画','Asset':'资源','Character':'角色','Cheat':'作弊','Checks':'校验','CollideWithObstacles':'障碍物碰撞','DeadBodyAtlas':'尸体贴图集','DebugDraw':'调试绘制','DebugScenario':'调试场景','Entity':'实体','FBORenderChunk':'区块帧缓冲渲染','FBORenderLevels':'层级帧缓冲渲染','GameProfiler':'游戏性能分析','GameTime':'游戏时间','Instancing':'实例化渲染','IsoSprite':'等距精灵','Joypad':'手柄','Lighting':'光照','Mechanics':'车辆机械','Mod':'模组','Model':'模型','Multiplayer':'多人游戏','Network':'网络','OffscreenBuffer':'离屏缓冲','Pathfind':'寻路','Physics':'物理','Render':'渲染','Rendering':'渲染设置','Skybox':'天空盒','Sound':'声音','Statistics':'统计','Terrain':'地形','ThreadCrash':'线程崩溃测试','Threading':'多线程','Thumpable':'可敲击对象','Tooltip':'悬浮提示','Translation':'翻译','UI':'界面','Vehicle':'车辆','Visibility':'可见性','Weather':'天气','World':'世界','WorldItemAtlas':'世界物品贴图集','WorldStreamer':'世界流式加载','Zombie':'僵尸'}
def escape(s):return ''.join('%'+c if c in '^$()%.[]*+-?' else c for c in s)
def main():
 backup=ROOT/'backups/source-before-1.5.0-20260916'
 if not backup.exists():
  backup.mkdir(parents=True)
  for name in ('Contents','translation_sources','mod_manifest.json','README.md','workshop.txt'):
   p=ROOT/name
   if p.is_dir():shutil.copytree(p,backup/name)
   else:shutil.copy2(p,backup/name)
 raw={r['key']:r for r in load_json(D/'raw.json')};mapping={};private={};excluded={}
 for i in (1,2,3):
  source=load_json(D/f'chunk-{i}-source.json');result=load_json(D/f'chunk-{i}-result.json')
  assert {r['key'] for r in source}==set(result['translations'])|set(result['excluded'])
  assert not set(result['translations'])&set(result['excluded'])
  excluded.update(result['excluded'])
  for key,zh in result['translations'].items():
   r=raw[key];private[key]=zh
   prefix=('..' in r['code'] and (r['value'].rstrip().endswith(':') or r['value'].endswith(' = ')))
   mapping[r['value']]={'key':key,'prefix':prefix}
 review=load_json(D/'reuse-review.json');reuse=load_json(D/'reuse.json')
 assert set(reuse)==set(review['approved'])|set(review['excluded'])|set(review['overrides'])
 for key,row in reuse.items():
  if key in review['excluded']:continue
  if key in review['overrides']:
   private[key]=review['overrides'][key];mapping[raw[key]['value']]={'key':key,'prefix':False};continue
  reference=row['key']
  if not reference.startswith(('UI_','IGUI_','ContextMenu_','Sandbox_','Tooltip_','Moodles_','IGUI')):
   # Item/recipe names use separate native APIs; copy the existing Chinese value
   # into a private display key instead of querying the wrong getText namespace.
   reference=key;private[key]=row['value']
  mapping.setdefault(raw[key]['value'],{'key':reference,'prefix':False})
 flags=load_json(D/'native-flags-result.json')
 assert {r['name'] for r in load_json(D/'native-flags.json')}==set(flags['translations'])|set(flags['excluded'])
 for text,zh in flags['translations'].items():
  key='UI_LaoYu_DebugFlag_'+hashlib.sha256(text.encode()).hexdigest()[:12]
  private[key]=zh+'（'+text+'）';mapping[text]={'key':key,'prefix':False}
 for text,zh in categories.items():
  key='UI_LaoYu_DebugCategory_'+text
  private[key]=zh;mapping[text]={'key':key,'prefix':False}
 igui={'IGUI_BulletTracerEffect_Alpha':'不透明度','IGUI_BulletTracerEffect_Red':'红色','IGUI_BulletTracerEffect_Green':'绿色','IGUI_BulletTracerEffect_Blue':'蓝色'}
 patterns=[]
 token=re.compile(r'(?<!%)%(?!%)[-+ #0]*(?:\d+)?(?:\.\d+)?[sdfiugxX]')
 for text,entry in mapping.items():
  matches=list(token.finditer(text))
  if not matches:continue
  # Require literal context; do not intercept arbitrary numbers or generic strings.
  literal=token.sub('',text)
  if len(re.sub('[^A-Za-z]','',literal))<4:continue
  pos=0;parts=[]
  for match in matches:
   parts.append(escape(text[pos:match.start()].replace('%%','%')))
   parts.append('(.-)' if match.group()[-1]=='s' else '([%dA-Fa-fxX.,+%-]+)');pos=match.end()
  parts.append(escape(text[pos:].replace('%%','%')))
  patterns.append({'head':text[:matches[0].start()][:12],'pattern':'^'+''.join(parts)+'$','key':entry['key'],'count':len(matches)})
 name='VanillaDebug';m=load_json(ROOT/'mod_manifest.json')
 t={'workshopId':'local','localSource':'E:/steam/steamapps/common/ProjectZomboid','modId':'老余自用汉化','displayName':'原版调试模式','sourceDir':'translation_sources/'+name,'enSnapshot':'tests/test_data/en_keys_'+name+'.json','enKeys':sorted(set(private)|set(igui)),'expectedTotal':len(private)+len(igui),'expectedCategoryCounts':{'UI':len(private),'IG_UI':len(igui)}}
 m['targets'][name]=t;m['mod']['modversion']='1.5.0';dump_json(ROOT/'mod_manifest.json',m)
 dump_json(ROOT/t['sourceDir']/'UI.json',private);dump_json(ROOT/t['sourceDir']/'IG_UI.json',igui)
 dump_json(ROOT/t['enSnapshot'],{'keys':t['enKeys'],'count':len(t['enKeys']),'generated_from':'reviewed vanilla debug source and native DebugOptions'})
 client=ROOT/'Contents/mods/老余自用汉化/common/media/lua/client'
 lines=['-- Generated vanilla debug text; original option IDs remain intact.','LaoYuVanillaDebugData = {']
 for text,row in sorted(mapping.items()):lines.append('['+luaquote(text)+']={key='+luaquote(row['key'])+',prefix='+('true' if row['prefix'] else 'false')+'},')
 lines+=['}','LaoYuVanillaDebugPatterns = {']
 for row in patterns:lines.append('{key='+luaquote(row['key'])+',head='+luaquote(row['head'])+',pattern='+luaquote(row['pattern'])+',count='+str(row['count'])+'},')
 lines.append('}')
 (client/'LaoYu_VanillaDebugData.lua').write_text('\n'.join(lines)+'\n',encoding='ascii')
 (client/'LaoYu_VanillaDebugRuntime.lua').write_bytes((ROOT/'tools/vanilla_debug_runtime.lua').read_bytes())
 dump_json(D/'mapping.json',mapping);dump_json(D/'patterns.json',patterns);dump_json(D/'excluded.json',excluded)
 summary={'private_keys':len(private),'standard_keys':len(igui),'mappings':len(mapping),'patterns':len(patterns),'prefixes':sum(r['prefix'] for r in mapping.values()),'flags':len(flags['translations']),'categories':len(categories),'excluded_literals':len(excluded),'reuse_approved':len(review['approved']),'reuse_corrected':len(review['overrides']),'reuse_excluded':len(review['excluded'])}
 dump_json(D/'summary.json',summary);print(summary)
if __name__=='__main__':main()

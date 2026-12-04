"""Build the independent Java localization collection and its Lua/JSON UI text."""
from pathlib import Path
import json,subprocess,sys

ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'tools'))
from translation_common import (load_json,load_mod_options_titles,load_mod_options_combo_values,
    load_mod_options_option_texts,load_mod_options_row_texts,mod_options_generated_translations,
    render_mod_options_titles_lua,dump_json)

def lua_string(value):
    assert value.isascii()
    return json.dumps(value)

def main():
    manifest=load_json(ROOT/'mod_manifest.json');mod=manifest['mod']
    from build_pzopt import prepare
    prepare()
    titles=load_mod_options_titles(ROOT);combos=load_mod_options_combo_values(ROOT)
    fields=load_mod_options_option_texts(ROOT);rows=load_mod_options_row_texts(ROOT)
    catalogs={'UI':{}}
    for target in manifest['targets'].values():
        target_keys=set()
        for category in target.get('categories',['UI']):
            source=load_json(ROOT/target['sourceDir']/(category+'.json'))
            assert not target_keys&set(source),'duplicate target category keys'
            target_keys.update(source)
            catalog=catalogs.setdefault(category,{})
            assert not set(source)&set(catalog),'duplicate target keys'
            catalog.update(source)
        assert len(target_keys)==target['expectedTotal'] and target_keys==set(target['enKeys'])
    ui=catalogs['UI']
    options=mod_options_generated_translations(titles,combos,fields,rows)
    assert not set(ui)&set(options),'duplicate generated keys'
    ui.update(options)
    subprocess.run([sys.executable,'-X','utf8',str(ROOT/'tools/build_viewpoint.py')]+sys.argv[1:],check=True)
    output=ROOT/'Contents/mods'/mod['id']
    for category, values in catalogs.items():
        dump_json(output/'common/media/lua/shared/Translate/CN'/(category+'.json'),values)
    client=output/'common/media/lua/client'
    client.mkdir(parents=True,exist_ok=True)
    (client/'LaoYu_JavaModOptionsTitles.lua').write_text(
        render_mod_options_titles_lua(titles,combos,fields,rows),encoding='utf-8',newline='\n')
    bindings=load_json(ROOT/'mod_options_titles.json')['displayOnlyKeybinds']
    lines=['LaoYuViewpointKeyLabels = {']
    for row in bindings:
        lines.append('    ['+lua_string(row['id'])+'] = { source = '+lua_string(row['source'])+', key = '+lua_string(row['key'])+' },')
    lines.append('}')
    (client/'LaoYu_ViewpointKeysData.lua').write_text('\n'.join(lines)+'\n',encoding='ascii')
    for layer in ['42','common']:
        info=[f'{key}={mod[key]}' for key in ['name','id','description','modversion','versionMin','require','ZBVersionMin']]
        info.append('loadModAfter='+','.join(mod['loadModAfter']))
        if mod.get('author'):info.append('author='+mod['author'])
        if layer=='42':info.extend(f'{key}={mod[key]}' for key in ['javaJarFile','javaPkgName'])
        path=output/layer/'mod.info';path.parent.mkdir(parents=True,exist_ok=True)
        path.write_text('\n'.join(info)+'\n',encoding='utf-8',newline='\n')
    (output/'说明.txt').write_text(
        '老余汉化JAVA版 '+mod['modversion']+'\n专门为需要 Java 批准的模组提供简体中文汉化。\n'
        f"支持 Project Viewpoint {manifest['targets']['Viewpoint'].get('upstreamVersion','0.1.5')} 的首次设置向导、独立设置、游戏菜单和设置。\n"
        f"支持 PZ_Optimization {manifest['targets']['PZ_Optimization']['upstreamVersion']} 的统一设置页、问题排查、提示和性能浮层。\n"
        '支持 Viewpoint - Advanced Throwables 1.4.0 的个人选项、沙盒与调试显示。\n'
        '支持 Viewpoint QOL 的模组选项、独立菜单、拾取与急救提示。\n'
        '支持 Viewpoint Tile Fix 的屋顶修复与检查设置、Construction 1P Viewpoint 的建造设置和提示。\n'
        '支持 Viewpoint 第三人称相机的独立设置与手柄菜单、Source风格移动的设置和浮层、跑酷的按键、沙盒、技能、职业和通知。\n'
        '支持 Project Viewpoint: Recoil & ADS 的开镜、后坐力、瞄具、归零与校准界面。\n'+
        '支持 Immersive Driving（沉浸式驾驶）的选项页，以及 True Weathers & Lighting（真实天气与光照）的天气页、光照页和雨刮器提示。\n'+
        ('支持 Viewpoint Interface 的交互、背包、装备、合成、建造、健康、技能、角色、车辆和管理界面。\n' if 'ViewpointUI' in manifest['targets'] else '')+
        '支持 Viewpoint - 3D RVs（含 Dale\'s Chieftain RV）与 Viewpoint - 3D RV Van 的车辆名称、部件、沙盒、物品、菜单、窗口和提示。\n'
        '支持 Viewpoint 0.1.7 正式版、0.1.7-rc4 测试版与 0.1.6.2，以及 QOL 的 Controller Support 与 Legacy 0.1.6 子模组（Additional Features 的旧译文保留）。\n'
        'PZ_Optimization本体需按原作者步骤手动安装；本汉化只修改显示。\n'
        '需要游戏 42.21、ZombieBuddy 2.3.0 以上和目标模组。\n'
        '启用后重启游戏，并通过 ZombieBuddy 的正常流程批准汉化补丁 laoyu.javacn。\n'
        '可与老余自用汉化同时启用；本模组不要求安装普通版。\n'
        f"另为提供版本中的{manifest['shaderPacks']['supported']}个导入光影包补充中文显示，光影包需单独导入。\n",encoding='utf-8')
    print(f'[build] 老余汉化JAVA版 {mod["modversion"]}，{sum(len(v) for v in catalogs.values())} 个生产键；Mod ID={mod["id"]}')

if __name__=='__main__':main()

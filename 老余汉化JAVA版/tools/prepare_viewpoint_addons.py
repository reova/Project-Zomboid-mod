"""Connect reviewed Viewpoint add-on text to the existing display mappings."""
import hashlib,json,re
from pathlib import Path
from prepare_pzopt import TOKEN,decode

ROOT=Path(__file__).resolve().parents[1]
UP=Path('E:/Steam/steamapps/workshop/content/108600')

def dump(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def main():
    manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
    qol=(ROOT/manifest['targets']['ProjectViewpointQOL']['reviewFile']).parent
    reviewed=json.loads((qol/'records-reviewed.json').read_text(encoding='utf-8'))
    translations={r['source']:r['translation'] for r in reviewed if r['translation'] is not None}
    text=(UP/'3811256204/mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua').read_text(encoding='utf-8-sig')
    masked=TOKEN.sub(lambda m:' '*len(m.group()),text)
    options=[]
    for m in re.finditer(r'page:add(TickBox|KeyBind|Slider)\(',text):
        depth=1
        for end in range(m.end(),len(masked)):
            if masked[end]=='(':depth+=1
            elif masked[end]==')':
                depth-=1
                if depth==0:break
        assert depth==0
        strings=[decode(t.group()) for t in TOKEN.finditer(text[m.end():end]) if not t.group().startswith('--')]
        options.append({'id':strings[0],'kind':m.group(1),'name':strings[1],'tooltip':strings[-1] if len(strings)>2 else None})
    titles=[decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)',text)]
    expected=json.loads((qol/'options-reviewed.json').read_text(encoding='utf-8'))
    assert options==expected['options'] and titles==expected['titles']
    data=json.loads((ROOT/'mod_options_titles.json').read_text(encoding='utf-8'))
    owned={'ProjectViewpointQOL','ViewpointTileFix','Construction1PViewpoint'}
    data['titles']=[r for r in data['titles'] if not set(r['modOptionsIds'])&owned]
    data['optionTexts']=[r for r in data['optionTexts'] if r['modOptionsId'] not in owned]
    data['rowTexts']=[r for r in data.get('rowTexts',[]) if r['modOptionsId'] not in owned]
    for id,name,en in [('ProjectViewpointQOL','视角便捷功能','Project Viewpoint QOL'),('ViewpointTileFix','视角屋顶修复','Viewpoint Tile Fix'),('Construction1PViewpoint','第一人称建造','Construction 1P Viewpoint')]:
        workshop={'ProjectViewpointQOL':'3811256204','ViewpointTileFix':'3814178814','Construction1PViewpoint':'3812312558'}[id]
        data['titles'].append({'modOptionsIds':[id],'sourceNames':[en],'zhCN':name,'source':'Workshop '+workshop+' / '+en})
    base={'modOptionsId':'ProjectViewpointQOL','workshopId':'3811256204','source':'Workshop 3811256204 / Project Viewpoint QOL','sourceFile':'mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua'}
    for option in options:
        fields={k:{'sourceValue':option[k],'zhCN':translations[option[k]]} for k in ('name','tooltip') if option[k]}
        data['optionTexts'].append(dict(base,optionId=option['id'],fields=fields))
    for i,title in enumerate(titles):
        data['rowTexts'].append(dict(base,rowType='title',sourceValue=title,zhCN=translations[title],translationKey='UI_LaoYu_QOL_Title_'+str(i+1)))
    base={'modOptionsId':'ViewpointTileFix','workshopId':'3814178814','source':'Workshop 3814178814 / Viewpoint Tile Fix 1.0','sourceFile':'mods/ViewpointTileFix/common/media/lua/client/ViewpointTileFix_Roofs.lua'}
    data['optionTexts'].append(dict(base,optionId='completeRoofs',fields={
        'name':{'sourceValue':'Complete the roofs','zhCN':'补全屋顶'},
        'tooltip':{'sourceValue':'Adds the missing back halves of roofs, roof corners and gable walls (drawn by Viewpoint), and gives gable ends the material of the wall under them. Off: puts everything back around you and wherever you go.','zhCN':'补齐缺失的屋顶背面、转角和山墙（由Viewpoint绘制），并使山墙端部使用下方墙体的材质。关闭后，会在你周围及之后到访的位置恢复原状。'}}))
    data['optionTexts'].append(dict(base,sourceFile='mods/ViewpointTileFix/common/media/lua/client/ViewpointTileFix_Inspector.lua',optionId='inspect',fields={
        'name':{'sourceValue':'Save the tiles around me','zhCN':'保存周围地块信息'},
        'tooltip':{'sourceValue':'Writes every tile around you, up to the roofs, to Zomboid/Lua/ViewpointTileFix_dump.txt.','zhCN':'将周围从当前楼层到屋顶的地块信息写入Zomboid/Lua/ViewpointTileFix_dump.txt。'}}))
    dump(ROOT/'mod_options_titles.json',data)
    dump(qol/'options-reviewed.json',{'options':options,'titles':titles})
    for name,id,version,folder in [('ViewpointTileFix','3814178814','1.0','viewpoint-tilefix-20261006'),('Construction1PViewpoint','3812312558','0.1.3','construction1p-20261006')]:
        up=UP/id/'mods'/name
        review={'version':version,'workshopId':id,'upstream':str(up),
                'files':[{'file':str(p),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in up.rglob('*') if p.is_file()]}
        if name=='Construction1PViewpoint':review['english']=json.loads((up/'42/media/lua/shared/Translate/EN/UI.json').read_text(encoding='utf-8-sig'))
        dump(ROOT/'translation_reviews'/folder/'review.json',review)
    manifest=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
    manifest['mod']['loadModAfter']=list(dict.fromkeys(manifest['mod']['loadModAfter']+list(sorted(owned))))
    manifest['mod']['description']='为需要Java批准的模组及Viewpoint扩展提供汉化。覆盖Viewpoint、PZ_Optimization、高级投掷、QOL、屋顶修复和第一人称建造，并补充23个光影包中文；保留原始参数和保存值。'
    for name,dir,review,id,version in [
        ('ProjectViewpointQOL','ViewpointQOL',str((qol/'records-reviewed.json').relative_to(ROOT)).replace('\\','/'),'3811256204','workshop-20261007'),
        ('ViewpointTileFix','ViewpointTileFix','translation_reviews/viewpoint-tilefix-20261006/review.json','3814178814','1.0'),
        ('Construction1PViewpoint','Construction1PViewpoint','translation_reviews/construction1p-20261006/review.json','3812312558','0.1.3')]:
        ui=json.loads((ROOT/'translation_sources'/dir/'UI.json').read_text(encoding='utf-8'))
        manifest['targets'][name]={'displayName':name,'sourceDir':'translation_sources/'+dir,'reviewFile':review,'workshopId':id,'upstreamVersion':version,
                                   'expectedTotal':len(ui),'expectedCategoryCounts':{'UI':len(ui)},'enKeys':sorted(ui)}
    manifest['shaderPacks'].update(reviewFile='translation_reviews/shader-bundle-20261006.json',supported=23)
    dump(ROOT/'mod_manifest.json',manifest)
    native={r['source']:'UI_LaoYu_QOL_'+f"{r['id']:04d}" for r in reviewed if r['native']}
    native.update({s:'UI_LaoYu_QOL_Group_'+s for s in ('QOL','General','Mouse','Zoom','Loot','Movement','Hotkeys')})
    dump(qol/'native-reviewed.json',native)
    hints={r['source']:'UI_LaoYu_QOL_'+f"{r['id']:04d}" for r in reviewed if r['translation'] is not None and (r['id']<168 or r['id'] in (399,438))}
    hints['Store All']='UI_LaoYu_QOL_Group_Store_All'
    client=ROOT/'Contents/mods/LaoYuTranslationJava/common/media/lua/client'
    client.joinpath('LaoYu_ViewpointAddonsData.lua').write_text('LaoYuQolText = {\n'+''.join('    ['+json.dumps(s)+'] = '+json.dumps(k)+',\n' for s,k in hints.items())+'}\n',encoding='ascii')
    print('QOL settings',len(options),'titles',len(titles),'native display mappings',len(native))

if __name__=='__main__':main()

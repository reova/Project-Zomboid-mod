#!/usr/bin/env python3
"""Build optional Viewpoint display hooks, isolated ASM and a bundled OFL font.

Requires JDK, fontTools, a local ASM core JAR and Noto Sans SC TrueType font.
No target JAR or game files are edited. Translation review and UI.json are inputs.
"""
import argparse,base64,hashlib,json,re,shutil,subprocess,zipfile
from pathlib import Path
from viewpoint_classfile import references,relocate

ROOT=Path(__file__).resolve().parents[1]
REPO=ROOT.parent
DISPLAY={'begin','beginTabItem','collapsingHeader','button','checkbox','combo',
         'sliderFloat','sliderInt','smallButton','treeNode','beginCombo','selectable',
         'tableSetupColumn','calcTextSize','progressBar',
         'textUnformatted','textWrapped','textDisabled','textColored','text','bulletText',
         'radioButton','beginPopupModal','setTooltip'}
LABEL={'begin','beginTabItem','collapsingHeader','button','checkbox','combo','sliderFloat',
       'sliderInt','smallButton','treeNode','beginCombo','selectable','tableSetupColumn',
       'radioButton','beginPopupModal'}

def java_type(desc,pos):
    array=''
    while desc[pos]=='[':array+='[]';pos+=1
    if desc[pos]=='L':
        end=desc.index(';',pos)
        return desc[pos+1:end].replace('/','.').replace('$','.')+array,end+1
    return {'V':'void','I':'int','F':'float','D':'double','J':'long','Z':'boolean',
            'B':'byte','C':'char','S':'short'}[desc[pos]]+array,pos+1

def signature(desc):
    args=[];pos=1
    while desc[pos]!=')':
        typ,pos=java_type(desc,pos);args.append(typ)
    ret,_=java_type(desc,pos+1)
    return args,ret

def display_calls(jar,prefixes=('viewpoint/',)):
    calls=set()
    with zipfile.ZipFile(jar) as z:
        for name in z.namelist():
            if not name.startswith(prefixes) or not name.endswith('.class'):continue
            refs,_=references(z.read(name))
            calls.update(ref for ref in refs if
                ref[0]=='imgui/ImGui' and ref[1] in DISPLAY or
                ref[0]=='imgui/ImDrawList' and ref[1]=='addText' or
                ref[0]=='zombie/ui/TextManager' and ref[1] in {'DrawString','MeasureStringX','MeasureStringY'})
    return sorted(calls)

def generate_bridge(calls):
    lines=['package laoyu.viewpoint;', 'public final class DisplayCalls {',
           'public static String bridge(String owner,String method,String desc) {',
           'return switch(owner+"."+method+desc) {']
    for i,(owner,name,desc) in enumerate(calls):
        lines.append('case '+json.dumps(owner+'.'+name+desc)+' -> "call'+str(i)+'";')
    lines+=['default -> null;','};','}']
    for i,(owner,name,desc) in enumerate(calls):
        args,ret=signature(desc)
        params=[t+' a'+str(n) for n,t in enumerate(args)]
        invocation=owner.replace('/','.')+'.'+name
        if owner!='imgui/ImGui':
            params.insert(0,owner.replace('/','.')+' receiver');invocation='receiver.'+name
        values=[]
        for n,typ in enumerate(args):
            value='a'+str(n)
            if typ=='java.lang.String':
                if name=='sliderInt' and n==len(args)-1:value='UiText.valueFormat('+value+',a0)'
                else:value='UiText.'+('label' if name in LABEL and n==0 else 'text')+'('+value+')'
            elif typ=='java.lang.String[]':value='UiText.values('+value+',a0)'
            elif typ=='zombie.ui.UIFont':value='UiText.font('+value+')'
            values.append(value)
        lines.append('public static '+ret+' call'+str(i)+'('+','.join(params)+') { '+
                     ('' if ret=='void' else 'return ')+invocation+'('+','.join(values)+'); }')
    lines.append('}')
    return '\n'.join(lines)

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--game-dir',type=Path,default=Path('E:/Steam/steamapps/common/ProjectZomboid'))
    ap.add_argument('--target-jar',type=Path,default=Path('E:/Steam/steamapps/workshop/content/108600/3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar'))
    ap.add_argument('--asm',type=Path)
    ap.add_argument('--font',type=Path,default=REPO/'ZombieBuddyCN/build/generated/fonts/NotoSansSC-Regular.ttf')
    args=ap.parse_args()
    if not args.asm:
        candidates=sorted((Path.home()/'.gradle/caches/modules-2/files-2.1/org.ow2.asm/asm').glob('*/*/asm-*.jar'))
        args.asm=candidates[-1] if candidates else None
    assert args.asm and args.asm.is_file(),'Provide an ASM 9.9+ core jar using --asm'
    assert args.font.is_file(),'Provide an OFL Noto Sans SC glyf font using --font'
    build=ROOT/'build/viewpoint';classes=build/'classes';gen=build/'generated/laoyu/viewpoint'
    classes.mkdir(parents=True,exist_ok=True);gen.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(ROOT/'Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_ViewpointLocalization.lua',
                    build/'LaoYu_ViewpointLocalization.lua')
    # Rebuild only our isolated output directory; never remove other project builds.
    assert build.resolve() in classes.resolve().parents
    shutil.rmtree(classes);classes.mkdir()
    with zipfile.ZipFile(args.asm) as z:
        for name in z.namelist():
            if name.startswith('org/objectweb/asm/') and name.endswith('.class'):
                dst=classes/name.replace('org/objectweb/asm/','laoyu/viewpoint/asm/',1)
                dst.parent.mkdir(parents=True,exist_ok=True)
                dst.write_bytes(relocate(z.read(name),'org/objectweb/asm','laoyu/viewpoint/asm'))
    metadata=json.loads((ROOT/'mod_manifest.json').read_text(encoding='utf-8'))
    review=json.loads((ROOT/metadata['targets']['Viewpoint']['reviewFile']).read_text(encoding='utf-8'))
    source=json.loads((ROOT/'translation_sources/Viewpoint/UI.json').read_text(encoding='utf-8'))
    entries=[]
    for record in review['records']:
        assert record['status']=='reviewed' and source[record['key']]==record['translation']
        entries.append('values.put('+json.dumps(record['source'],ensure_ascii=False)+','+
                       json.dumps(source[record['key']],ensure_ascii=False)+');')
    # Section paths and hidden suffixes are split by the upstream UI before draw.
    visible={}
    for record in review['records']:
        raw=record['source'];translated=source[record['key']]
        # SettingsPages draws and measures this breadcrumb prefix separately.
        if raw in ('Options','Advanced'):
            visible.setdefault(raw+'  /  ',translated+'  /  ')
        if '##' in raw and not raw.startswith('##'):
            left=raw.split('##',1)[0];right=translated.split('##',1)[0]
            if '%' not in left:visible.setdefault(left,right)
        if '/' in raw and '/' in translated and len(raw)<70 and not any(c in raw for c in ('%','\\','.',':','\n')):
            en=raw.split('/');cn=translated.split('/')
            if len(en)==len(cn):
                for left,right in zip(en,cn):visible.setdefault(left,right)
    for raw,translated in visible.items():
        entries.append('values.putIfAbsent('+json.dumps(raw)+','+json.dumps(translated,ensure_ascii=False)+');')
    qol_target=metadata['targets'].get('ProjectViewpointQOL')
    if qol_target:
        qol_ui=json.loads((ROOT/qol_target['sourceDir']/'UI.json').read_text(encoding='utf-8'))
        native=json.loads(((ROOT/qol_target['reviewFile']).parent/'native-reviewed.json').read_text(encoding='utf-8'))
        for text,key in native.items():
            entries.append('values.putIfAbsent('+json.dumps(text)+','+json.dumps(qol_ui[key],ensure_ascii=False)+');')
    movement_reviews={ROOT/metadata['targets'][name]['reviewFile'] for name in
        ('ViewpointThirdPerson','ViewpointSourceMovement','ProjectViewpointParkour') if name in metadata['targets']}
    for movement_review in sorted(movement_reviews):
        for record in json.loads(movement_review.read_text(encoding='utf-8')):
            if record['delivery']=='catalog' and record['category']=='UI':
                assert record['status']=='reviewed' and record['translation']
                entries.append('values.putIfAbsent('+json.dumps(record['source'])+','+
                               json.dumps(record['translation'],ensure_ascii=False)+');')
    # ADS 1.7.4+ draws its options in Viewpoint's own settings window, so those texts go through the same display bank.
    ads_window=metadata['targets'].get('ProjectViewpointADS')
    if ads_window:
        for row in json.loads((ROOT/ads_window['reviewFile']).read_text(encoding='utf-8')):
            if row['translation'] and row['status']=='reviewed' and '%' not in row['source']:
                entries.append('values.putIfAbsent('+json.dumps(row['source'])+','+json.dumps(row['translation'],ensure_ascii=False)+');')
    # Rolling Hills adds one choice setting to Viewpoint's own settings window.
    window_texts=ROOT/'translation_reviews/viewpoint-addons-20261019/window-texts.json'
    if window_texts.is_file():
        for raw,translated in json.loads(window_texts.read_text(encoding='utf-8')).items():
            entries.append('values.putIfAbsent('+json.dumps(raw)+','+json.dumps(translated,ensure_ascii=False)+');')
    (gen/'Strings.java').write_text('package laoyu.viewpoint; import java.util.Map; import java.util.HashMap;\n'+
        'final class Strings { static final Map<String,String> TEXT; static {\n'+
        'Map<String,String> values = new HashMap<>();\n'+
        '\n'.join(entries)+'\nTEXT = Map.copyOf(values); } }\n',encoding='utf-8')
    ads_target=metadata['targets'].get('ProjectViewpointADS')
    ads_entries=[]
    if ads_target:
        for row in json.loads((ROOT/ads_target['reviewFile']).read_text(encoding='utf-8')):
            if row['delivery']=='catalog':
                assert row['status']=='reviewed'
                ads_entries.append('values.put('+json.dumps(row['source'])+','+json.dumps(row['translation'],ensure_ascii=False)+');')
    (gen/'AdsStrings.java').write_text('package laoyu.viewpoint; import java.util.Map; import java.util.HashMap;\n'
        +'final class AdsStrings { static final Map<String,String> TEXT; static {Map<String,String> values=new HashMap<>();\n'
        +'\n'.join(ads_entries)+'\nTEXT=Map.copyOf(values);}}\n',encoding='utf-8')
    from build_pzopt import java_catalog
    java_catalog(build/'generated')
    calls=display_calls(args.target_jar)
    preview=metadata['targets']['Viewpoint'].get('previewJar')
    if preview and (ROOT/preview).is_file():
        # a preview build (not on the Workshop yet) may draw through more ImGui calls than the released one
        calls=sorted(set(calls)|set(display_calls(ROOT/preview)))
    if 'ViewpointSourceMovement' in metadata['targets']:
        wire=Path(metadata['targets']['ViewpointSourceMovement']['upstreamJar'])
        calls=sorted(set(calls)|set(display_calls(wire,('sourcemove/Wire',))))
    (gen/'DisplayCalls.java').write_text(generate_bridge(calls),encoding='utf-8')
    bootstrap=ROOT/'java/viewpoint/laoyu/javacn/Main.java'
    java=[p for p in (ROOT/'java/viewpoint').rglob('*.java') if p!=bootstrap]+list((build/'generated').rglob('*.java'))
    cp=';'.join(str(p) for p in [classes,args.game_dir/'projectzomboid.jar',args.game_dir/'ZombieBuddy.jar'])
    subprocess.run(['javac','--release','17','-encoding','UTF-8','-cp',cp,'-d',str(classes)]+list(map(str,java)),check=True)
    from fontTools import subset
    from fontTools.ttLib import TTFont
    font=TTFont(args.font)
    chars=set(''.join(source.values()))|set('，。！？：；（）【】—·…')
    pzopt_source=ROOT/'translation_sources/PZ_Optimization/UI.json'
    if pzopt_source.is_file():chars.update(''.join(json.loads(pzopt_source.read_text(encoding='utf-8')).values()))
    shader_chars=ROOT/'translation_sources/ShaderPacks/charset.txt'
    if shader_chars.is_file():chars.update(shader_chars.read_text(encoding='utf-8'))
    for target in metadata['targets'].values():
        for catalog in (ROOT/target['sourceDir']).glob('*.json'):
            chars.update(''.join(json.loads(catalog.read_text(encoding='utf-8')).values()))
    # Covers Chinese item names drawn by Viewpoint's loot panel through ImGui too.
    for b1 in range(0xb0,0xf8):
        for b2 in range(0xa1,0xff):
            try:chars.add(bytes([b1,b2]).decode('gb2312'))
            except UnicodeDecodeError:pass
    chars.update(chr(i) for i in range(0x20,0x7f))
    available=set(font.getBestCmap())
    assert not {ord(c) for c in ''.join(source.values()) if c not in '\n\r\t'}-available,'Font misses translation glyphs'
    options=subset.Options();options.layout_features=[]
    sub=subset.Subsetter(options=options);sub.populate(unicodes={ord(c) for c in chars});sub.subset(font)
    font_dir=classes/'fonts';font_dir.mkdir(exist_ok=True);font.save(font_dir/'ViewpointCN.ttf')
    out=ROOT/'Contents/mods/LaoYuTranslationJava/42/media/java/client/LaoYuTranslationJava.jar'
    out.parent.mkdir(parents=True,exist_ok=True)
    manifest='Manifest-Version: 1.0\nImplementation-Title: LaoYu Translation Java\nImplementation-Version: '+metadata['mod']['modversion']+'\nPremain-Class: laoyu.javacn.Main\nCan-Retransform-Classes: true\n\n'
    runtime=build/'LaoYuTranslationJava-runtime.jar'
    with zipfile.ZipFile(runtime,'w',zipfile.ZIP_DEFLATED) as z:
        z.writestr('META-INF/MANIFEST.MF',manifest)
        for p in sorted(classes.rglob('*')):
            if p.is_file():z.write(p,p.relative_to(classes).as_posix())
        notice=ROOT/'java/viewpoint/THIRD_PARTY_NOTICES.txt'
        if notice.is_file():z.write(notice,'META-INF/THIRD_PARTY_NOTICES.txt')
        for name in ('ASM-LICENSE.txt','OFL-NotoSansSC.txt'):
            z.write(ROOT/'java/viewpoint'/name,'META-INF/'+name)
        shader_resources=ROOT/'translation_sources/ShaderPacks/catalogs'
        if shader_resources.is_dir():
            for resource in sorted(shader_resources.glob('*.properties')):z.write(resource,'shader-i18n/'+resource.name)
        shader_licenses=ROOT/'translation_sources/ShaderPacks/licenses'
        if shader_licenses.is_dir():
            for notice in sorted(shader_licenses.glob('*.txt')):z.write(notice,'META-INF/shader-ui-licenses/'+notice.name)
    payload=runtime.read_bytes();digest=hashlib.sha256(payload).hexdigest()
    payload_java=build/'bootstrap-source/laoyu/javacn/Payload.java';payload_java.parent.mkdir(parents=True,exist_ok=True)
    chunks=['LYJ1:'+f'{i:05d}'+':'+base64.b64encode(payload[start:start+32760]).decode('ascii')
            for i,start in enumerate(range(0,len(payload),32760))]
    payload_java.write_text('package laoyu.javacn;\nimport java.io.ByteArrayOutputStream;\nimport java.util.Base64;\n'
        +'final class Payload { static final String HASH="'+digest+'";\n'
        +'private static final String[] CHUNKS={'+','.join(json.dumps(c) for c in chunks)+'};\n'
        +'static byte[] runtime(){ ByteArrayOutputStream out=new ByteArrayOutputStream();'
        +'for(String row:CHUNKS){byte[] part=Base64.getDecoder().decode(row.substring(11));out.write(part,0,part.length);}'
        +'return out.toByteArray();} }\n',encoding='ascii')
    boot_classes=build/'bootstrap-classes';boot_classes.mkdir(exist_ok=True)
    subprocess.run(['javac','--release','17','-encoding','UTF-8','-d',str(boot_classes),str(bootstrap),str(payload_java)],check=True)
    # A rebuilt JAR must never retain the previous artifact's signature.
    out.with_name(out.name+'.zbs').unlink(missing_ok=True)
    with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
        z.writestr('META-INF/MANIFEST.MF',manifest.rstrip()+'\nLaoYu-Runtime-SHA256: '+digest+'\n\n')
        for p in sorted(boot_classes.rglob('*.class')):z.write(p,p.relative_to(boot_classes).as_posix())
        for name in ('THIRD_PARTY_NOTICES.txt','ASM-LICENSE.txt','OFL-NotoSansSC.txt'):
            z.write(ROOT/'java/viewpoint'/name,'META-INF/'+name)
    (build/'display-calls.json').write_text(json.dumps(calls,indent=2)+'\n',encoding='utf-8')
    print(f'[Viewpoint] built {len(review["records"])} strings; {len(calls)} display signatures; {out.stat().st_size} bytes')

if __name__=='__main__':main()

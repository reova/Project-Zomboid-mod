"""Prepare reviewed per-pack display language overlays from the supplied bundle."""
from pathlib import Path
import argparse,collections,hashlib,json,re

ROOT=Path(__file__).resolve().parents[1]
PLAN=ROOT.parent/'.planning/2026-10-02-shader-bundle-cn'

def clean(text):return re.sub('\u00a7.?','',text).strip()
def prop(text):
    return text.replace('\\','\\\\').replace('\n','\\n').replace('\r','\\r').replace('\t','\\t')

def main():
    inventory=json.loads((PLAN/'inventory.json').read_text(encoding='utf-8'))
    native=json.loads((PLAN/'native-inventory.json').read_text(encoding='utf-8'))
    visible=json.loads((PLAN/'visible-options.json').read_text(encoding='utf-8'))
    translated=json.loads((ROOT/'translation_work/shader-options/translation.json').read_text(encoding='utf-8'))
    results={r['source']:r for r in translated}
    raw=json.loads((ROOT/'translation_work/shader-options/raw-label-translations.json').read_text(encoding='utf-8'))
    raw.update(AUTHOR='作者',Debug='调试',Fog_Color='雾颜色',Sky_coefficients='天空散射系数',WIP='开发中')
    native_zh={}
    for pack in inventory:
        for key,en in pack['en'].items():
            zh=pack['cn'].get(key)
            if zh and re.search('[\u3400-\u9fff]',zh):native_zh.setdefault(en,zh)
    by_file={Path(p['file']).name:p for p in inventory}
    out=ROOT/'translation_sources/ShaderPacks/catalogs';out.mkdir(parents=True,exist_ok=True)
    report=[];chars=set();failures=[]
    for pack in native:
        source=by_file[pack['file']];overlay={};records=[]
        if 'error' in pack:
            report.append({'file':pack['file'],'supported':False,'reason':'Minecraft资源包，缺少VP可识别的OptiFine/Iris光影程序布局'})
            continue
        for key,en in source['en'].items():
            own=source['cn'].get(key)
            if own and (re.search('[\u3400-\u9fff]',own) or clean(own)==clean(en) and not re.search('[A-Za-z]',en)):
                chars.update(clean(own));records.append({'key':key,'origin':'包内中文','source':en,'translation':own});continue
            if en in native_zh:zh=native_zh[en];origin='同源文字的已有中文'
            elif en in results:zh=results[en]['translation'];origin='补充译文'
            else:zh=en;origin='保留数值、单位、品牌或技术标识'
            overlay[key]=zh;chars.update(clean(zh));records.append({'key':key,'origin':origin,'source':en,'translation':zh})
        # Native Chinese keys not present in EN remain available at runtime.
        chars.update(''.join(clean(v) for v in source['cn'].values()))
        for option in pack['options']:
            name=option['name'];key='option.'+name
            if key in source['en'] or key in source['cn']:continue
            if name in raw:overlay[key]=raw[name];chars.update(raw[name]);records.append({'key':key,'source':name,'translation':raw[name],'origin':'内部选项名补充'})
            elif name in visible[pack['file']]:failures.append((pack['file'],name))
        for screen in pack['screens']:
            key='screen.'+screen
            if screen and key not in source['en'] and key not in source['cn'] and screen in raw:
                overlay[key]=raw[screen];chars.update(raw[screen])
        for key,zh in overlay.items():
            assert key.isascii(),key
            assert not any(ord(c)<32 and c not in '\r\n\t' for c in zh),(pack['file'],key)
        (out/(pack['id']+'.properties')).write_text('\n'.join(k.replace(':','\\:').replace('=','\\=')+'='+prop(v) for k,v in sorted(overlay.items()))+'\n',encoding='utf-8')
        report.append({'file':pack['file'],'id':pack['id'],'supported':True,'options':len(pack['options']),
            'visible_options':len(visible[pack['file']]),'supplemental_entries':len(overlay),
            'sha256':hashlib.sha256((PLAN/'packs'/pack['file']).read_bytes()).hexdigest(),'records':records})
    assert not failures,failures
    (ROOT/'translation_sources/ShaderPacks/charset.txt').write_text(''.join(sorted(chars)),encoding='utf-8')
    review=ROOT/'translation_reviews/shader-bundle-20261002.json'
    review.write_text(json.dumps({'packs':report,'unique_supplemental_texts':len(translated),'source_archive':'3D僵毁-MC光影包（丢进存档文件夹）.zip'},ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('Supported:',sum(p['supported'] for p in report),'overlays:',sum(p.get('supplemental_entries',0) for p in report),'visible options:',sum(p.get('visible_options',0) for p in report),'glyphs:',len(chars))

if __name__=='__main__':main()

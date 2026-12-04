"""Build language overlays for the supplied Viewpoint shader variants."""
import hashlib,json,re,shutil,zipfile
from pathlib import Path
from prepare_shader_catalogs import clean,prop

ROOT=Path(__file__).resolve().parents[1]
PLAN=ROOT.parent/'.planning/2026-10-06-vp-shader-qol-cn'

def main():
    previous=json.loads((ROOT/'translation_reviews/shader-bundle-20261002.json').read_text(encoding='utf-8'))
    rows=json.loads((PLAN/'shader-inventory-new.json').read_text(encoding='utf-8'))
    missing=json.loads((PLAN/'shader-missing-reviewed.json').read_text(encoding='utf-8'))
    assert all(r['status']=='reviewed' for r in missing)
    reviewed={r['source']:r['translation'] for r in missing if r['translation'] is not None}
    known={}
    for pack in previous['packs']:
        for row in pack.get('records',[]):
            if re.search('[\u3400-\u9fff]',row['translation']):known.setdefault(row['source'],row['translation'])
    known.update({r['source']:r['translation'] for r in json.loads((ROOT/'translation_work/shader-options/translation.json').read_text(encoding='utf-8'))})
    raw=json.loads((ROOT/'translation_work/shader-options/raw-label-translations.json').read_text(encoding='utf-8'))
    raw.update(AUTHOR='作者',Debug='调试',Fog_Color='雾颜色',Sky_coefficients='天空散射系数',WIP='开发中')
    borrow={}
    for row in rows:
        for key,value in row['cn'].items():
            if re.search('[\u3400-\u9fff]',value):borrow.setdefault(key,value)
    visible=json.loads((PLAN/'visible-new.json').read_text(encoding='utf-8'))
    catalogs=ROOT/'translation_sources/ShaderPacks/catalogs'
    chars=set((ROOT/'translation_sources/ShaderPacks/charset.txt').read_text(encoding='utf-8'))
    added=[]
    for row in rows:
        display=dict(row['en'])
        for option in row['options']:display.setdefault('option.'+option['name'],option['name'])
        for screen in row['screens']:
            if screen:display.setdefault('screen.'+screen,screen)
        for profile in row['profiles']:display.setdefault('profile.'+profile,profile)
        overlay={};records=[]
        for key,source in display.items():
            own=row['cn'].get(key)
            if own and re.search('[\u3400-\u9fff]',own):value=own;origin='包内中文'
            elif source in known:value=known[source];origin='复用已审校同源文字'
            elif key.startswith(('option.','screen.')) and key.split('.',1)[1] in raw:value=raw[key.split('.',1)[1]];origin='复用已审校内部名称'
            elif row['file'].startswith('Chocapic13_') and key in borrow:value=borrow[key];origin='同源Chocapic包中文'
            elif source in reviewed:value=reviewed[source];origin='新增审校译文'
            else:value=source;origin='保留数值、品牌或未显示的技术标识'
            if origin!='包内中文':overlay[key]=value
            chars.update(clean(value))
            records.append({'key':key,'source':source,'translation':value,'origin':origin})
        for name in visible[row['file']]:
            key='option.'+name
            item=next(r for r in records if r['key']==key)
            assert re.search('[\u3400-\u9fff]',item['translation']) or item['source'] in known, (row['file'],key,item)
        chars.update(''.join(clean(v) for v in row['cn'].values()))
        path=catalogs/(row['id']+'.properties')
        path.write_text('\n'.join(k.replace(':','\\:').replace('=','\\=')+'='+prop(v) for k,v in sorted(overlay.items()))+'\n',encoding='utf-8')
        added.append({'file':row['file'],'id':row['id'],'supported':True,'options':len(row['options']),
                      'visible_options':len(visible[row['file']]),'supplemental_entries':len(overlay),
                      'sha256':row['sha256'],'records':records,'added_in':'1.6.0'})
        with zipfile.ZipFile(PLAN/'packs'/row['file']) as archive:
            notices=[n for n in archive.namelist() if re.search(r'(^|/)(license|licence|copyright)[^/]*\.(txt|md)$',n,re.I)]
            if notices:
                out=ROOT/'translation_sources/ShaderPacks/licenses'/(row['id']+'.txt')
                out.write_text('\n\n'.join(archive.read(n).decode('utf-8-sig') for n in notices),encoding='utf-8')
    (ROOT/'translation_sources/ShaderPacks/charset.txt').write_text(''.join(sorted(chars)),encoding='utf-8')
    report={'packs':previous['packs']+added,'unique_supplemental_texts':previous['unique_supplemental_texts']+len(reviewed),
            'source_archive':previous['source_archive'],'packDirectory':str((PLAN/'packs').relative_to(ROOT.parent)).replace('\\','/'),
            'additionReview':str((PLAN/'shader-missing-reviewed.json').relative_to(ROOT.parent)).replace('\\','/'),
            'added_files':[r['file'] for r in added]}
    assert len({r.get('id') for r in report['packs'] if r['supported']})==23
    (ROOT/'translation_reviews/shader-bundle-20261006.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('新增6包；总支持23包；新增审校文字',len(reviewed))

if __name__=='__main__':main()

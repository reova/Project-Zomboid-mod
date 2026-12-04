"""Immersive Driving 0.19.0 and True Weathers & Lighting 3.11.3 (2026-10-19): strength sliders say "percent", two new lamp options."""
import hashlib,json,re
from pathlib import Path
import prepare_driving_weather as prep
from apply_upstream_20261012 import ROOT,read,dump,rel
from apply_driving_weather_20261014 import OWNED,WIPER_KEYS,placeholders,digits

OLD=ROOT/'translation_reviews/driving-weather-20261014'
NEW=ROOT/'translation_reviews/driving-weather-20261019'
VERSIONS={'ImmersiveDrivingCamera':'0.19.0','ViewpointTrueWeathers':'3.11.3','ViewpointTrueLighting':'3.11.3'}
FRESH={
 'Log lamp changes':'记录灯光变化',
 'Writes to the console once a second how often the set of lamps Viewpoint draws changed (for reporting blinking lamps).':'每秒向控制台写入一次 Viewpoint 所绘制的灯集合发生变化的频率（用于报告灯光闪烁问题）。',
 'Street lamps ahead come first':'优先显示前方路灯',
 'Viewpoint draws 48 lights at a time. On: the lamps down the street you are looking at are drawn, far out, and kept for a few seconds after you look away, so they stay lit while you look around. Off: the nearest lights in every direction, whichever way you face (try this if lamps still blink in a very dense town).':'Viewpoint 每次绘制 48 盏灯。开启：会绘制你所看方向街道上的路灯，包括很远处的，并在你移开视线后保留几秒，因此环顾四周时它们仍保持点亮。关闭：绘制各个方向上最近的灯，无论你面朝哪里（如果在非常密集的城镇里路灯仍然闪烁，可以试试关闭）。',
}

def weather(manifest):
    prep.REVIEW=NEW
    prep.PAGES=[(a,b,c,d,e,f,VERSIONS[a]) for a,b,c,d,e,f,_ in prep.PAGES]
    prep.extract()
    old=read(OLD/'records-reviewed.json');source=read(NEW/'records-source.json');pages=read(NEW/'pages-source.json')
    assert len(old)==178 and len(source)==182
    by_key={(r['page'],r['kind'],r.get('option')):r for r in old if r['kind'] in ('option-name','option-tooltip','combo-value')}
    by_text={(r['page'],r['kind'],r['source']):r for r in old}
    records=[];reused=0;fresh=0
    for r in source:
        prev=by_text.get((r['page'],r['kind'],r['source']))
        if prev is None and r['kind'] in ('option-name','option-tooltip'):
            prev=by_key.get((r['page'],r['kind'],r.get('option')))
            if prev is not None:assert r['source'].replace(' percent','%').replace('(percent)','(%)')==prev['source'],(r['source'],prev['source'])
        if prev is not None:translation=prev['translation'];reused+=1
        else:translation=FRESH[r['source']];fresh+=1
        records.append(dict(r,translation=translation,status='reviewed'))
    assert fresh==len(FRESH)==4 and reused==178
    for row in records:
        assert re.search(r'[㐀-鿿]',row['translation']),row['source']
        assert placeholders.findall(row['source'])==placeholders.findall(row['translation']),row['source']
        assert digits(row['source'])==digits(row['translation']),(row['source'],row['translation'])
    dump(NEW/'records-reviewed.json',records)
    by={}
    for r in records:by.setdefault(r['page'],[]).append(r)
    mappings=read(ROOT/'mod_options_titles.json')
    mappings['titles']=[r for r in mappings['titles'] if not OWNED.intersection(r['modOptionsIds'])]
    for section in ['optionTexts','rowTexts','comboValues']:
        mappings[section]=[r for r in mappings[section] if r['modOptionsId'] not in OWNED]
    for mod_id,page in pages.items():
        rows=by[mod_id];slug=page['slug']
        base={k:page[k] for k in ['modOptionsId','workshopId','sourceFile']}
        base['source']='Workshop '+page['workshopId']+' / '+page['title']+' '+page['version']
        title=next(r for r in rows if r['kind']=='page-title')
        mappings['titles'].append({'modOptionsIds':[mod_id],'sourceNames':[page['title']],'zhCN':title['translation'],'source':base['source']})
        counters={'title':0,'description':0}
        for r in rows:
            if r['kind'] in ('row-title','row-description'):
                kind=r['kind'][4:];counters[kind]+=1
                key='UI_LaoYu_%s_%s_%d'%(slug,'Group' if kind=='title' else 'Description',counters[kind])
                mappings['rowTexts'].append(dict(base,rowType=kind,sourceValue=r['source'],translationKey=key,zhCN=r['translation']))
        for option in page['options']:
            fields={}
            for field,kind in (('name','option-name'),('tooltip','option-tooltip')):
                hit=[r for r in rows if r['kind']==kind and r.get('option')==option['id']]
                if option.get(field):
                    assert len(hit)==1 and hit[0]['source']==option[field],(mod_id,option['id'],field)
                    fields[field]={'sourceValue':option[field],'zhCN':hit[0]['translation']}
            mappings['optionTexts'].append(dict(base,optionId=option['id'],fields=fields))
        for option,items in page['combos'].items():
            values=[r for r in rows if r['kind']=='combo-value' and r.get('option')==option]
            assert [r['source'] for r in values]==items
            mappings['comboValues'].append(dict(base,optionId=option,values=[
                {'sourceValue':r['source'],'zhCN':r['translation'],'translationKey':'UI_LaoYu_%s_Combo_%s_%d'%(slug,option,i+1)} for i,r in enumerate(values)]))
    dump(ROOT/'mod_options_titles.json',mappings)
    wipers={r['source']:r['translation'] for r in by['wipers']};assert set(wipers)==set(WIPER_KEYS)
    assert {WIPER_KEYS[s]:t for s,t in wipers.items()}==read(ROOT/'translation_sources/DrivingWeather/UI.json')
    target=manifest['targets']['ImmersiveDrivingWeather']
    target.update(reviewFile=rel(NEW/'records-reviewed.json'),upstreamVersion='3.11.3')
    print(json.dumps({'options':{k:len(v['options']) for k,v in pages.items()},'records':len(records),'fresh':fresh},ensure_ascii=False))

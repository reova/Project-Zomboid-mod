"""Wire the reviewed Immersive Driving / True Weathers & Lighting text into the package (1.16.0)."""
import hashlib,json,re
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
REVIEW=ROOT/'translation_reviews/driving-weather-20261014'
OWNED={'ImmersiveDrivingCamera','ViewpointTrueWeathers','ViewpointTrueLighting'}
WIPER_KEYS={'Wipers: automatic':'UI_LaoYu_Weather_Wipers_Automatic','Wipers: off':'UI_LaoYu_Weather_Wipers_Off',
            'Wipers: slow':'UI_LaoYu_Weather_Wipers_Slow','Wipers: fast':'UI_LaoYu_Weather_Wipers_Fast'}
placeholders=re.compile(r'%(?:[0-9]+\$)?[-#+ 0,(]*[0-9]*(?:\.[0-9]+)?[sdfg%]')
digits=lambda s:sorted(re.findall(r'\d+(?:[.,]\d+)*',s))

def read(path):return json.loads(path.read_text(encoding='utf-8-sig'))
def dump(path,data):
 path.parent.mkdir(parents=True,exist_ok=True)
 path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def main():
 records=read(REVIEW/'records-reviewed.json');originals=read(REVIEW/'records-source.json');pages=read(REVIEW/'pages-source.json')
 assert len(records)==len(originals)==178
 for row,original in zip(records,originals):
  assert {k:v for k,v in row.items() if k not in {'translation','status'}}=={k:v for k,v in original.items() if k not in {'translation','status'}}
  assert row['status']=='reviewed' and re.search(r'[\u3400-\u9fff]',row['translation']),row['source']
  assert placeholders.findall(row['source'])==placeholders.findall(row['translation']),row['source']
  assert digits(row['source'])==digits(row['translation']),(row['source'],row['translation'])
 for item in read(REVIEW/'upstream-files.json'):
  assert hashlib.sha256(Path(item['file']).read_bytes()).hexdigest()==item['sha256'],item['file']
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
 # wiper messages shown over the player's head: ordinary catalog target
 wipers={r['source']:r['translation'] for r in by['wipers']};assert set(wipers)==set(WIPER_KEYS)
 catalog={WIPER_KEYS[s]:t for s,t in wipers.items()}
 dump(ROOT/'translation_sources/DrivingWeather/UI.json',catalog)
 manifest=read(ROOT/'mod_manifest.json')
 manifest['targets']['ImmersiveDrivingWeather']={'displayName':'沉浸式驾驶与真实天气','sourceDir':'translation_sources/DrivingWeather',
  'reviewFile':'translation_reviews/driving-weather-20261014/records-reviewed.json','workshopId':'3813908957','upstreamVersion':'3.11.1',
  'categories':['UI'],'expectedTotal':len(catalog),'expectedCategoryCounts':{'UI':len(catalog)},'enKeys':sorted(catalog)}
 manifest['mod']['modversion']='1.16.0'
 manifest['mod']['description']='为需要Java批准的模组及Viewpoint扩展提供汉化。覆盖Viewpoint、PZ_Optimization、高级投掷、QOL、屋顶修复、第一人称建造、第三人称相机、Source风格移动、跑酷、开镜瞄准、Viewpoint界面、沉浸式驾驶和真实天气与光照，并补充23个光影包中文。'
 for mod in ('ImmersiveDriving','ViewpointTrueWeathers'):
  if mod not in manifest['mod']['loadModAfter']:manifest['mod']['loadModAfter'].append(mod)
 dump(ROOT/'mod_manifest.json',manifest)
 print(json.dumps({'options':{k:len(v['options']) for k,v in pages.items()},'catalog':len(catalog)},ensure_ascii=False))

if __name__=='__main__':main()

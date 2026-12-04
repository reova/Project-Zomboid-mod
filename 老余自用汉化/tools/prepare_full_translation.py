from pathlib import Path
import json,re,collections
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'reports/full-20260912'
rows=json.loads((D/'missing.json').read_text(encoding='utf-8'));maps=json.loads((D/'maps.json').read_text(encoding='utf-8'))
cn={k for m in maps.values() for k,v in m['CN'].items() if re.search('[\u3400-\u9fff]',v['value'])}
unique={};skip=[]
for r in rows:
 k=r['key'];v=r['value'];why=None
 if k in cn:why='已安装中文来源覆盖'
 elif r['category'].lower() in ('mod','language'):why='模组与语言元数据'
 elif r['modId'] in ('3755889787','Milipack','NewMusicVOCALOID','NewMusicJayChou') and r['category'] in ('UI','ItemName','Recorded_Media'):why='歌曲、专辑和艺人名称'
 elif v.startswith('zDoNotPickMe'):why='隐藏内部占位值'
 elif re.fullmatch(r'[\d.×x]+\s*(?:mmR?|ACP|NATO|Special).*',v) or k.startswith('Sandbox_GoMSpawnRates_Mult_Ammo_'):why='弹药口径'
 elif r['ownCN']==v and re.search(r'[/\\]|<IMAGE:|<SETX:',v):why='资源路径或布局标记'
 if why:skip.append({'key':k,'value':v,'reason':why});continue
 unique.setdefault(k,r)
groups={'settings':[],'interface':[],'items':[]}
for r in unique.values():
 g='settings' if r['category'] in ('Sandbox','Tooltip','Moodles') else 'items' if r['category'] in ('ItemName','Recipes','Moveables','Fluids') else 'interface'
 groups[g].append(r)
for g,rs in groups.items():
 (D/(g+'-source.json')).write_text(json.dumps(rs,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
(D/'excluded.json').write_text(json.dumps(skip,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print({g:{'keys':len(rs),'words':sum(len(r['value'].split()) for r in rs)} for g,rs in groups.items()})

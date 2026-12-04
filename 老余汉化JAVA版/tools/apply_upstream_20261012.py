"""Connect reviewed 2026-10-12 upstream display text (PZO 0f29f52e, QOL, ADS 1.7.5, Parkour, Throwables 1.4.0, Tile Fix 1.3)."""
import hashlib,json,shutil,sys
from pathlib import Path
from build_pzopt import prepare

ROOT=Path(__file__).resolve().parents[1]
SNAP=ROOT/'build/workshop-snapshot-1.13.0'

def read(path):return json.loads(path.read_text(encoding='utf-8-sig'))
def dump(path,value):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def files(root):return [{'file':str(f),'sha256':hashlib.sha256(f.read_bytes()).hexdigest()} for f in sorted(root.rglob('*')) if f.is_file()]
def update_keys(target,catalogs):
    target.update(categories=list(catalogs),expectedCategoryCounts={k:len(v) for k,v in catalogs.items()},
                  expectedTotal=sum(map(len,catalogs.values())),enKeys=sorted(k for v in catalogs.values() for k in v))
def rel(path):return str(path.relative_to(ROOT)).replace('\\','/')

TECH_CLASS='内部类标识，保持原样。'
TECH_KEY='选项内部 key，不是显示文字，保持原样。'
PZO_NEW={
 'pzopt.RainRipples':(None,TECH_CLASS),'pzopt.Wakes':(None,TECH_CLASS),'pzopt.ShortWait':(None,TECH_CLASS),
 'ripplesRain':(None,TECH_KEY),'ripplesWake':(None,TECH_KEY),'ripplesRainPct':(None,TECH_KEY),
 'Puddle ripples (footsteps, raindrops and car wakes)':('水坑涟漪（脚步、雨滴和车辆尾迹）','分区标题；沿用既有“水坑涟漪”用词。'),
 "Anyone walking or running through a puddle, zombies, animals and you, rings it at every step, and car wheels leave trails of rings behind them. The rings are real water: each one a train of waves that spreads and fades (the longer waves run ahead), they cross and add up, and they bend whatever the puddle mirrors (the sky, and with Reflections on the zombies and the buildings). Only puddles big enough to show do it, outdoors, only where someone steps. The rain rings puddles and wet ground with real drop rings instead of the game's grid of half rings (cheaper than the game's own), and cars leave a continuous wake. Nearly free: nothing at all when it is dry or nobody walks in a puddle. Windows, Linux and macOS. Turning it on applies on the next launch, the rest at once.":
  ('你、僵尸和动物走过或跑过水坑时，每一步都会激起涟漪；车轮经过时，会在身后留下一串涟漪。每道涟漪都由一串向外扩散、逐渐消退的真实水波组成（波长较长的波传播得更快），水波彼此交叉、叠加，让水坑中的倒影随之扭曲：包括天空，以及开启“反射”后映出的僵尸和建筑。效果仅出现在室外、足够大而能看清涟漪的水坑中，并且只在有人踩踏的位置产生。下雨时，水坑和潮湿地面上会出现真实的雨滴涟漪，取代原版那种半环网格（比原版自带的绘制更省性能）；车辆则留下连续的尾迹。几乎不增加性能开销：没有积水，或无人经过水坑时，完全不运行。支持 Windows、Linux 和 macOS。开启功能需下次启动生效，其他设置立即生效。','选项说明；保留 OpenGL、平台与生效时机，新增雨滴与尾迹说明。'),
 'Puddle ripples: raindrops':('水坑涟漪：雨滴','选项标签。'),
 'flipbook':('预计算循环（flipbook）','choices 中的可见档位标签；原参数 flipbook 必须保留。'),
 'cells':('逐像素计算（cells）','choices 中的可见档位标签；原参数 cells 必须保留。'),
 'texture':('纹理雨滴（texture）','choices 中的可见档位标签；原参数 texture 必须保留。'),
 "The rings the rain makes on puddles and wet ground. The game's own (stock) draw a grid of half rings that pulse in place; these are real drop rings at random spots, each a small train of waves that spreads and fades, filtered so they never shimmer when zoomed out. cells: worked out per pixel (no textures). texture: drops read from a small texture (Lagarde's technique from Remember Me). flipbook (default): a precomputed loop of the whole rain field (two texture reads): cheaper than the game's own rings. field: drawn once a frame into a small texture the puddles read (needs OpenGL 4.3). sim: the water simulated on the GPU, rings crossing each other for real (needs OpenGL 4.3). none: no rings at all.":
  ('雨水在水坑和潮湿地面上激起的涟漪。原版（stock）绘制的是一格格原地脉动的半环；这里改为随机位置上的真实雨滴涟漪，每个都是一串向外扩散、逐渐消退的小波，并经过滤波，缩小视角时也不会闪烁。逐像素计算（cells）：逐像素直接计算，不使用纹理。纹理雨滴（texture）：从一张小纹理读取雨滴（采用《Remember Me》中 Lagarde 的方法）。预计算循环（flipbook，默认）：预先算好整片雨场的循环动画（两次纹理读取），比原版自带的涟漪更省性能。纹理场（field）：每帧绘入一张小纹理，由水坑读取（需要 OpenGL 4.3）。GPU 模拟（sim）：在 GPU 上模拟水面，涟漪真实地相互交叉（需要 OpenGL 4.3）。无（none）：完全不显示涟漪。','选项说明；档位名称与 choices 标签一致，保留 OpenGL 要求。'),
 'Puddle ripples: raindrop strength (%)':('水坑涟漪：雨滴强度 (%)','选项标签；沿用既有强度写法。'),
 "How strongly the raindrops' rings catch the light.":('雨滴涟漪反光的强烈程度。','选项说明。'),
 'Puddle ripples: car wakes':('水坑涟漪：车辆尾迹','选项标签。'),
 'trail':('轨迹尾迹（trail）','choices 中的可见档位标签；原参数 trail 必须保留。'),
 'kelvin':('开尔文尾迹（kelvin）','choices 中的可见档位标签；对应船只式 V 形尾迹，原参数 kelvin 必须保留。'),
 'particles':('波粒子（particles）','choices 中的可见档位标签；原参数 particles 必须保留。'),
 'rings':('圆环（rings）','choices 中的可见档位标签；原参数 rings 必须保留。'),
 'What a car leaves in the puddles it drives through. trail: two tyre grooves that fill back in and a wave running out of each, a continuous wake however fast you drive. kelvin: the V-shaped wake of a boat. particles: each tyre sheds little waves to both sides as it moves (wave particles). sim: the wheels push the simulated water (the footsteps then run in that simulation too; needs OpenGL 4.3). rings: a ring at the rear wheels every few squares (the first version). trail, kelvin and particles need OpenGL 4.3 (else rings).':
  ('车辆驶过水坑时留下的痕迹。轨迹尾迹（trail）：两道会逐渐被水填回的轮胎沟槽，各自向外扩散一道水波，无论车速多快都是连续的尾迹。开尔文尾迹（kelvin）：船只那样的 V 形尾迹。波粒子（particles）：每个轮胎移动时向两侧释放小波（波粒子）。GPU 模拟（sim）：车轮推动模拟水面（脚步涟漪也随之在该模拟中运行；需要 OpenGL 4.3）。圆环（rings）：每隔几格在后轮处留下一个圆环（最初的版本）。轨迹尾迹、开尔文尾迹和波粒子需要 OpenGL 4.3（否则退回圆环）。','选项说明；档位名称与 choices 标签一致，保留 OpenGL 要求。'),
}

def pzo(manifest):
    target=manifest['targets']['PZ_Optimization'];old=read(ROOT/target['reviewFile'])
    folder=ROOT/'translation_reviews/pzopt-20261012-zh-CN';known={r['source']:r for r in old['records']}
    rows=[];used=set()
    for r in read(folder/'source.json'):
        prev=known.get(r['source'])
        if prev:translation,reason=prev['translation'],prev['reason']
        else:
            translation,reason=PZO_NEW[r['source']];used.add(r['source'])
        rows.append({k:v for k,v in dict(r,translation=translation,reason=reason,status='reviewed').items() if k not in ('known','previous_translation')})
    assert used==set(PZO_NEW),set(PZO_NEW)-used
    dump(folder/'records-reviewed.json',rows)
    for name in ['overlay-reviewed.json','dynamic-reviewed.json']:shutil.copyfile(ROOT/target['reviewDirectory']/name,folder/name)
    dump(folder/'cleanup.json',{'removed_records':read(folder/'removed-source.json'),'retired_records':[],'removed_overlay':[],'retired_overlay':[]})
    target.update(upstreamVersion=read(folder/'inventory.json')['version'],reviewDirectory=rel(folder),reviewFile='translation_reviews/pzopt-20261012.json')
    target['sourceStatistics']=dict(luaLiterals=len(rows),luaDisplay=sum(r['translation'] is not None for r in rows),
        luaTechnical=sum(r['translation'] is None for r in rows),overlayMappings=len(old['overlay']),dynamicTemplates=len(old['dynamic']))
    dump(ROOT/'mod_manifest.json',manifest)
    ui,_=prepare();update_keys(target,{'UI':ui});dump(ROOT/'tests/test_data/pzopt_en_keys.json',sorted(ui))
    print('PZO',len(rows),'literals; UI keys',len(ui))

def main():
    manifest=read(ROOT/'mod_manifest.json')
    assert manifest['mod']['modversion']=='1.12.0'
    steps=sys.argv[1:] or ['pzo']
    for step in steps:
        manifest=read(ROOT/'mod_manifest.json');globals()[step](manifest)
        dump(ROOT/'mod_manifest.json',manifest)

if __name__=='__main__':main()

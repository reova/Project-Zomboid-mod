"""Connect the second 2026-10-14 upstream change: PZ_Optimization f964083c (1.16.0 keeps its version number)."""
import json,sys
from apply_upstream_20261012 import ROOT,read,dump,update_keys,rel,shutil
from apply_upstream_20261014 import TECH_CLASS,TECH_KEY,OPTION

TITLE='分区标题或选项标签。'
CHOICE='choices 中的可见档位标签；原参数必须保留。'
PZO_NEW={
 'Drawing the horde':('绘制尸潮',TITLE),
 'Draw the 3D zombies in batches':('批量绘制 3D 僵尸',OPTION),
 'exact':('精确（exact）',CHOICE),'defer':('延后（defer）',CHOICE),
 'stock: every zombie its own little scene':('原版：每只僵尸单独绘制一个小场景',OPTION),
 'same pixels':('像素一致',OPTION),
 'fastest; zombies drawn after the other moving objects':('最快；僵尸在其他移动物体之后绘制',OPTION),
 "The game draws every 3D zombie on its own: a full GL state save and restore, a shader switch, ~25 settings and a 60-matrix skeleton upload for each of its ~4 models. Batched, the render thread works out the same values, puts them in buffers the GPU reads, and draws a run of zombies with one shader and one draw call per model. In a 450-zombie horde the zombies' GPU time drops from ~6.5 ms to ~1.2 ms a frame. 'exact' keeps the stock drawing order (same pixels, checked pixel by pixel); 'defer' draws all of a frame's 3D zombies at the end of the moving objects, as if the game had listed them last (a semi-transparent edge where a zombie overlaps a flat sprite can blend the other way round). Needs OpenGL 4.3; elsewhere the stock path stays.":
  ('原版逐只绘制 3D 僵尸：每只僵尸的每个模型（约 4 个）都要完整保存并恢复一次 GL 状态、切换一次着色器、设置约 25 项参数，并上传包含 60 个矩阵的骨骼。批量绘制时，渲染线程算出相同的数值，放入 GPU 直接读取的缓冲区，并用同一个着色器、每个模型一次绘制调用，连续画出一批僵尸。在 450 只僵尸的尸潮中，僵尸的 GPU 耗时从每帧约 6.5 毫秒降到约 1.2 毫秒。“精确（exact）”保持原版的绘制顺序（逐像素核对，画面一致）；“延后（defer）”把一帧中所有 3D 僵尸放到移动物体的最后绘制，就像游戏把它们排在最后一样（僵尸与平面精灵重叠处的半透明边缘，混合顺序可能相反）。需要 OpenGL 4.3；其他环境仍使用原版路径。',OPTION),
 'Zombie batches: how the data reaches the GPU':('僵尸批次：数据如何送到 GPU',OPTION),
 'mapped':('映射（mapped）',CHOICE),'subdata':('子数据（subdata）',CHOICE),
 'mapped: buffers the GPU reads straight from (OpenGL 4.4), written once. subdata: a copy per batch through the driver.':
  ('映射（mapped）：GPU 直接读取的缓冲区（OpenGL 4.4），只写一次。子数据（subdata）：每个批次通过驱动复制一份。',OPTION),
 'Skip the empty per-character inventory walk':('跳过空的逐角色物品栏遍历',OPTION),
 "After drawing, every character looked through its whole inventory each frame for items that draw something then; none of the game's items do. ~2,500 zombie inventories a frame on the Louisville horde, 0.05 ms of the frame. Off when Java mods are loaded. Same picture.":
  ('绘制之后，每个角色每帧都会翻一遍整个物品栏，查找此时需要绘制内容的物品；而游戏自带物品没有一件需要。路易斯维尔尸潮中每帧约有 2,500 个僵尸物品栏，耗时 0.05 毫秒。加载了 Java 模组时自动关闭。画面不变。',OPTION),
 'Zombie detail: a fixed number of 3D zombies':('僵尸细节：固定数量的 3D 僵尸',OPTION),
 'follow the frame cap (the setting above)':('跟随帧率上限（上方设置）',OPTION),
 'Instead of following the frame cap, always draw this many of the nearest zombies as 3D models and the rest as flat sprites.':
  ('不再跟随帧率上限，始终把最近的这么多只僵尸画成 3D 模型，其余画成平面精灵。',OPTION),
 'Zombie detail: places a 3D zombie keeps its model':('僵尸细节：3D 僵尸保留模型的名次',OPTION),
 'stock: the nearest win every frame':('原版：每帧都由最近的获得名额',OPTION),
 'A zombie already drawn in 3D keeps its model while it ranks up to this many places past the 3D count; a zombie that is a flat sprite needs a place inside the count. The edge of the 3D group then does not flip between model and sprite while zombies walk or the view turns (it can hold this many more models).':
  ('已经以 3D 绘制的僵尸，只要排名没有超出 3D 数量这么多个名次，就保留其模型；平面精灵僵尸则必须排进该数量之内才会换成模型。这样僵尸走动或视角转动时，3D 群体边缘的僵尸不会在模型和精灵之间来回切换（最多会多保留这么多个模型）。',OPTION),
 'Zombie detail: flat zombies in the light':('僵尸细节：平面僵尸受光照',OPTION),
 'stock: black silhouettes':('原版：黑色剪影',OPTION),
 "The game draws its flat zombie sprites as black silhouettes. With this they take this share of their square's light, closer to the lit 3D zombies beside them.":
  ('游戏把平面僵尸精灵画成黑色剪影。启用后，它们会获得所在方格这一比例的光照，与身旁受光的 3D 僵尸更接近。',OPTION),
 'Zombie detail: crossfade (ms)':('僵尸细节：渐变时长（毫秒）',OPTION),
 'stock: an instant switch':('原版：瞬间切换',OPTION),
 'A zombie switching between its 3D model and the flat sprite fades from one to the other over this long instead of popping. During the fade both are drawn.':
  ('僵尸在 3D 模型和平面精灵之间切换时，会用这么长的时间渐变过渡，而不是突然跳变。渐变期间两者同时绘制。',OPTION),
 'Zombie movement: skip square moves that change nothing':('僵尸移动：跳过不产生变化的方格移动',OPTION),
 "A zombie that ends its move on the square it was already listed on no longer re-checks that square's list in the movement loop. Same lists.":
  ('移动结束时仍停在原先所在方格的僵尸，不再在移动循环中重新检查该方格的列表。列表结果不变。',OPTION),
 'Zombie movement: eligibility checked on other cores':('僵尸移动：资格判断放到其他核心',OPTION),
 "Which zombies may compute their move on the worker threads is decided in each zombie's own task instead of in a pass over every zombie on the game thread. Same zombies.":
  ('哪些僵尸可以在工作线程上计算移动，改为在每只僵尸自己的任务中判断，而不是由游戏线程遍历所有僵尸判断。符合条件的僵尸不变。',OPTION),
 'Zombie movement near cars on other cores':('车辆附近的僵尸移动使用其他核心',OPTION),
 "A zombie whose move comes within reach of a car resolves the car on its worker thread (the game's own collision, under its lock) instead of moving entirely on the game thread. Same moves.":
  ('移动时碰到车辆范围的僵尸，会在其工作线程上处理车辆（使用游戏自带的碰撞，并加锁），而不是整个移动都在游戏线程上完成。移动结果不变。',OPTION),
 'Zombie animation decisions under the movement loop':('在移动循环期间决定僵尸动画',OPTION),
 'A zombie with no target starts its animation-state decision on the worker threads while the game thread is still moving the others; when nothing changes it also runs its animation there. The game thread then finishes every zombie in the stock order. Same states and animations.':
  ('没有目标的僵尸，会在游戏线程仍在移动其他僵尸时，就在工作线程上开始决定动画状态；若没有变化，也在那里运行动画。之后游戏线程按原版顺序完成每只僵尸。状态和动画不变。',OPTION),
 'Zombie movement loop skips finished zombies':('僵尸移动循环跳过已完成的僵尸',OPTION),
 "A calm zombie with no target whose whole movement step needs nothing of the game thread finishes it on its worker, and the game thread's loop passes over it without reading it. Same results.":
  ('没有目标的“平静”僵尸，如果整个移动步骤都不需要游戏线程参与，就在工作线程上完成，游戏线程的循环会直接跳过它而不去读取。结果不变。',OPTION),
 'Zombie crowding: wall answers shared between cores':('僵尸拥挤：各核心共享墙体判断',OPTION),
 'When zombies push each other apart, whether a wall stands between two squares is worked out once per frame and kept on the square for every worker thread; before, each worker asked again. Same answers.':
  ('僵尸互相推开时，两个方格之间是否隔着墙，每帧只计算一次并保存在方格上供所有工作线程使用；此前每个工作线程都要重新询问。答案不变。',OPTION),
 'No per-zombie Lua event when nothing listens':('没有监听时不触发逐僵尸的 Lua 事件',OPTION),
 'Each zombie update raised a Lua event that the worker threads recorded and the game thread replayed; while no Lua function listens to it (none in the base game) it is not recorded. A mod that listens gets it as before.':
  ('每次僵尸更新都会触发一个 Lua 事件，由工作线程记录、游戏线程重放；在没有任何 Lua 函数监听它时（基础游戏中没有），就不再记录。有模组监听时，行为与以前一样。',OPTION),
 'Zombie dice rolls: one random stream per core':('僵尸随机判定：每个核心一条随机数流',OPTION),
 "The zombie work on the worker threads drew every random number (spotting, lunges, groans) from the game's one generator behind a lock, so the cores queued at it. Each worker thread now draws from its own generator of the same kind: the same odds for every roll, but not the same sequence of numbers as the stock game.":
  ('工作线程上的僵尸处理，原本所有随机数（发现目标、扑击、呻吟）都从游戏唯一的随机数生成器中加锁获取，各核心要排队等待。现在每个工作线程使用自己的同类生成器：每次判定的概率不变，但随机数序列与原版游戏不同。',OPTION),
 'UI: changes shown the frame they happen':('界面：变化在发生的当帧显示',OPTION),
 "A window kept from an earlier frame is now checked every frame against exactly what its drawing read the last time (the Lua fields it used, the item names, stats and conditions it asked the game for, the mouse position) and drawn again in the frame any of them changes, instead of after a timer of up to a second. Measured at 240 fps with the ground-truth rig (every window drawn every frame for comparison): items renamed or worn in an open inventory late on 43 % of frames before, 0.4 % now; skill XP arriving 61 % -> 0.7 %; mouse over inventory rows and a 200-item stack 25-29 % -> 0 %.":
  ('沿用前几帧的窗口，现在每帧都会对照它上次绘制时读取的内容（用到的 Lua 字段、向游戏询问的物品名称、数值和状态、鼠标位置）进行检查，其中任何一项变化，就在当帧重新绘制，而不是等待最长一秒的计时器。以 240 帧在“逐帧全绘制”的对照装置上测量：打开的物品栏中，物品被改名或穿戴后显示延迟的帧占比，此前为 43 %，现在为 0.4 %；技能经验到账延迟由 61 % 降到 0.7 %；鼠标划过物品栏行和 200 件物品的堆叠，由 25-29 % 降到 0 %。',OPTION),
 'UI: movement drawn every frame':('界面：运动画面每帧绘制',OPTION),
 'A window whose picture is changing (smooth scrolling, an item being dragged, a fade) is drawn on every frame while it moves instead of 60 times a second. Wheel scrolling through a 200-item stack showed an out-of-date list on 58 % of frames before, 0 % now. Uses only the time the frame has left before the frame cap (see the next setting); never draws less often than before.':
  ('画面正在变化的窗口（平滑滚动、拖动物品、渐变）在移动期间每帧都会绘制，而不是每秒 60 次。用滚轮滚动 200 件物品的堆叠时，此前有 58 % 的帧显示的是过期列表，现在为 0 %。只使用帧率上限之前该帧剩余的时间（见下一项设置）；绘制频率不会比以前更低。',OPTION),
 "UI: extra redraws only in the frame's spare time":('界面：额外重绘只用帧内空闲时间',OPTION),
 'The redraws for mouse movement and animation are done only when they fit in the time the frame has left before the frame cap (measured each frame), so the frame rate does not drop for them; a window that has waited the stock 1/60 s is drawn anyway (never later than before). Uncapped, a fifth of the frame.':
  ('鼠标移动和动画触发的重绘，只在帧率上限之前该帧剩余的时间（每帧测量）足够时才进行，因此帧率不会因此下降；已经等待了原版 1/60 秒的窗口无论如何都会绘制（不会比以前更晚）。不限帧率时，使用一帧的五分之一。',OPTION),
 'UI: dragged windows moved, not redrawn':('界面：拖动的窗口只移动、不重绘',OPTION),
 'While you drag a window that draws the same thing wherever it is, its kept picture is moved to the new place every frame (what a desktop compositor does with a window) instead of running its Lua again; it is still redrawn 60 times a second, so a change during the drag shows at the old rate at the latest.':
  ('拖动一个无论放在哪里画面都相同的窗口时，每帧只把它保存的画面移到新位置（就像桌面合成器处理窗口那样），而不是重新运行它的 Lua；它仍然每秒重绘 60 次，所以拖动期间的变化最迟也按原来的频率显示。',OPTION),
 "Deferred work in the frame cap's spare time":('帧率上限空闲时间内的延后任务',OPTION),
 "With a frame cap, the time left in a frame before the limiter waits is used for queued game-thread jobs: freshly loaded chunks joining the world, far loot rolls and far zombie spawns run one at a time while each one's learned cost still fits, instead of all at once in the frame they arrive. Without a cap nothing changes.":
  ('设置帧率上限后，限帧器等待之前该帧剩余的时间，会用来处理排队的游戏线程任务：刚加载的区块并入世界、远处的战利品生成和远处的僵尸生成，只要各自已知的耗时还放得下，就逐个运行，而不是在它们到达的那一帧一次全部完成。没有帧率上限时不变。',OPTION),
}
for name in ['pzopt.AnimalLosSkip','pzopt.AnimalLosWalk','pzopt.CellObjectSet','pzopt.AnimalPreload','pzopt.AtlasBatch','pzopt.ChunkPace','pzopt.CombinerPool','TextureCombiner',
             'pzopt.ZombAb','pzopt.HordeBatch','pzopt.HordeDraw','pzopt.HordeStateDump','pzopt.MovingProf','pzopt.PoolWarm','IsoObject','pzopt.GcSlack','pzopt.QueryBuf',
             'pzopt.WorkerRand','pzopt.RenderLast','pzopt.ZombieLate']:PZO_NEW[name]=(None,TECH_CLASS)
for name in ['slackWork','postupdateFuse','postupdateClean','postupdateEligibleOnWorker','postupdateVehicleOnWorker','randPerWorker','renderLastFast','separateEdgeCache',
             'postupdateNoopSkip','luaSilentSkip','hordeBatch','hordeBatchUpload','zombieLodFixed3d','zombieLodHysteresis','zombieLodFadeMs','zombieLodSpriteLight',
             'uiVerify','uiAnimate','uiSlack','uiMoveReplay']:PZO_NEW[name]=(None,TECH_KEY)

def pzo(manifest):
    target=manifest['targets']['PZ_Optimization'];old=read(ROOT/target['reviewFile'])
    folder=ROOT/'translation_reviews/pzopt-20261014b-zh-CN';previous=ROOT/target['reviewDirectory']
    assert previous.name=='pzopt-20261014-zh-CN'
    known={r['source']:r for r in old['records']};rows=[];used=set()
    for r in read(folder/'source.json'):
        prev=known.get(r['source'])
        if prev:translation,reason=prev['translation'],prev['reason']
        else:translation,reason=PZO_NEW[r['source']];used.add(r['source'])
        rows.append({k:v for k,v in dict(r,translation=translation,reason=reason,status='reviewed').items() if k not in ('known','previous_translation')})
    assert used==set(PZO_NEW),set(PZO_NEW)^used
    assert read(folder/'removed-source.json')==[]
    dump(folder/'records-reviewed.json',rows)
    for name in ['overlay-reviewed.json','dynamic-reviewed.json']:shutil.copyfile(previous/name,folder/name)
    dump(folder/'cleanup.json',{'removed_records':[],'retired_records':[],'removed_overlay':[],'retired_overlay':[]})
    target.update(upstreamVersion=read(folder/'inventory.json')['version'],reviewDirectory=rel(folder),reviewFile='translation_reviews/pzopt-20261014b.json')
    target['sourceStatistics']=dict(luaLiterals=len(rows),luaDisplay=sum(r['translation'] is not None for r in rows),
        luaTechnical=sum(r['translation'] is None for r in rows),overlayMappings=len(old['overlay']),dynamicTemplates=len(old['dynamic']))
    dump(ROOT/'mod_manifest.json',manifest)
    from build_pzopt import prepare
    ui,_=prepare();update_keys(target,{'UI':ui});dump(ROOT/'tests/test_data/pzopt_en_keys.json',sorted(ui))
    print('PZO',len(rows),'literals; UI keys',len(ui))

def finish(manifest):
    assert manifest['mod']['modversion']=='1.16.0'
    manifest['upstreamAudit']={'date':'2026-10-14','snapshot':'build/workshop-snapshot-1.16.0','report':'reports/upstream-20261014b/inventory.json',
                               'baselineBackup':'backups/before-1.16.0-upstream-20261014b/project.zip'}

def main():
    for step in sys.argv[1:]:
        manifest=read(ROOT/'mod_manifest.json');globals()[step](manifest);dump(ROOT/'mod_manifest.json',manifest)

if __name__=='__main__':main()

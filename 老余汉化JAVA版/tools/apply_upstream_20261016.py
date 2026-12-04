"""Connect the 2026-10-16 upstream changes (1.16.0 keeps its version number): PZO f9344d31, QOL, ADS 1.9.1, Interface 0.10.1, Viewpoint 0.1.6.1."""
import json,re,sys
from pathlib import Path
from apply_upstream_20261012 import ROOT,read,dump,files,update_keys,rel,hashlib,shutil
from apply_upstream_20261013 import options_of,SHOWN
from apply_upstream_20261014 import TECH_CLASS,TECH_KEY,OPTION
from apply_upstream_20261014b import TITLE,CHOICE
from prepare_pzopt import TOKEN,decode
from prepare_ads import key as ads_key

SNAP=ROOT/'build/workshop-snapshot-1.16.0b'
PREV=ROOT/'build/workshop-snapshot-1.16.0'
TECH_ANY='设置键、物品类型、技术值或诊断日志，保持原样。'

# ---------------------------------------------------------------- PZ_Optimization f9344d31
# (exact source or unique prefix) -> (translation, reason)
PZO_DISPLAY=[
 ('Horde first sight','尸潮初次入视',TITLE),
 ("One budget: count the GPU's time too",'统一预算：也计入 GPU 的时间',OPTION),
 ('The adaptive budget above judged','上面的自适应预算只根据游戏线程和渲染线程耗费的时间来判断一帧。启用后，它还会计入帧交给显卡之后 GPU 继续绘制所花的时间（帧队列的 GPU 时间戳），因此 GPU 绘制耗时较长的帧，例如尸潮进入视野时，也会让后续帧的烘焙量减半。只改变区块画面何时烘焙，不改变画面内容。自 2026-10-15 起默认开启。',OPTION),
 ('Threads of the per-frame zombie batches','每帧僵尸批处理使用的线程数（骨骼运算、状态转换判断、光照读取；游戏线程也参与）；超过“核心数 - 1”会被限制到该值。默认为 8；若 CPU 同时有高性能核心和节能核心且核心数多于九个，则默认为除游戏线程外每核心一个，最多 11（在 Ryzen AI 9 HX 370 掌机上：11 个线程处理尸潮帧比 8 个快约 5 %）。',OPTION),
 ('Remember clothing and animation name lookups','记住服装与动画名称的查找结果',OPTION),
 ('Dressing a new zombie looks up dozens','为新僵尸穿衣时，要在不区分大小写的表中查找几十个服装和动画名称，每次查找都要在表里逐字母比较字符串。现在会记住已经问过的确切名称，同一名称再次查找只需一次哈希探测。答案不变：在路易斯维尔尸潮中比对了 3.1 million 次查找，没有一处不同。尸潮出现时占用的游戏线程时间更少。',OPTION),
 ("Player sight: each zombie's checks on other cores",'玩家视线：每只僵尸的检查放到其他核心',OPTION),
 ('Every frame the game checks every zombie, animal and car against your sight','每帧，游戏都要对照你的视线检查每只僵尸、动物和车辆：它有多远、所在方格是否在视野内、是否正在爬窗。这些读取现在在工作线程上进行，然后游戏线程按惯常顺序逐个应用结果（淡入淡出、发现判定、计数器）。没人看得到的僵尸在工作线程上就处理完毕。结果相同，已逐对象核对。自 2026-10-15 起默认开启。',OPTION),
 ('Zombie batches: one vertex setup per mesh layout','僵尸批次：每种网格布局只设置一次顶点',OPTION),
 ('one per mesh, made at its first draw','每个网格一份，在首次绘制时创建',OPTION),
 ('one per layout (default)','每种布局一份（默认）',OPTION),
 ('Batched zombies drew each body and clothing mesh','批量绘制的僵尸原本为每个身体和服装网格各建一份顶点设置，在该网格第一次被绘制时创建；每创建一份，渲染线程就要等显卡驱动约 1 毫秒，在路易斯维尔路线上约 250 次，多集中在尸潮进入视野的那几帧。“format”只为每种顶点布局保留一份设置（该路线上为两份），绘制时再把它指向各网格的缓冲区。像素一致（已逐像素核对）。需要 OpenGL 4.3，与批量绘制相同。',OPTION),
 ("Batch the far zombies' sprites",'批量绘制远处僵尸的精灵',OPTION),
 ('Zombies too far for a 3D model','距离太远而不用 3D 模型的僵尸是预渲染的小精灵，路易斯维尔尸潮中每帧约 1,100 只，原本每只都有自己的状态切换和绘制调用。现在它们会排队成批绘制，顺序和每个精灵自己的状态都与原版一致，使用 GPU 直接读取的顶点缓冲区。像素一致（已逐像素核对）。需要 OpenGL 4.4；否则仍使用原版绘制。',OPTION),
 ('Zombie batches: models and sprites in two groups','僵尸批次：模型与精灵分成两组',OPTION),
 ('a batch ends at the next sprite','一个批次到下一个精灵为止',OPTION),
 ('two groups where nothing overlaps (default)','在互不重叠处分成两组（默认）',OPTION),
 ('In a horde the 3D zombies and the far zombies','尸潮中，3D 僵尸和远处僵尸的精灵在绘制顺序里交替出现，每次切换都会结束一个批次：每帧约 245 个批次。选“window”时，两个其他物体之间的模型和精灵会按两组绘制；只有屏幕矩形互不重叠时，其中一组才可以提前于另一组，因此每个像素的绘制结果与以前完全一致（已逐像素核对）。每帧约 50 个批次；在路易斯维尔路线最密集的几秒里，尸潮的 GPU 时间从每帧约 7 毫秒降到约 4 毫秒。与上面的精灵批量绘制配合使用。',OPTION),
 ('Zombie batches: textures bound 16 at a time','僵尸批次：每 16 张纹理一起绑定',OPTION),
 ('one texture bind before every draw','每次绘制前绑定一次纹理',OPTION),
 ('Each batched zombie model bound its texture','批量绘制的每个僵尸模型，原本在绘制前各自绑定自己的纹理。现在一个批次一次最多绑定 16 张纹理，每次绘制再各自选用，渲染线程的绑定次数约降到十六分之一，绘制之间 GPU 的停顿也更少。像素一致（已逐像素核对）。需要 OpenGL 4.3，与批量绘制相同。',OPTION),
 ("Prepare the horde's drawing while the world loads",'世界加载时就准备好尸潮的绘制',OPTION),
 ('The first zombie drawn in 3D made the render thread','第一只以 3D 绘制的僵尸，会让渲染线程去设置僵尸批次的着色器和缓冲区、远处僵尸的精灵缓冲区和第一批服装图片（一个新的帧缓冲和约 11 张纹理）：在路易斯维尔路线上，尸潮进入视野的那一帧耗时 27 毫秒，第一张服装图片耗时 12-17 毫秒。现在这些在世界的第一帧只做一次，加载期间约 0.2 秒。对象相同、只是更早创建：绘制的内容不变。',OPTION),
 ("Prepare the far zombies' body sprites while you play",'游戏进行时预先准备远处僵尸的身体精灵',OPTION),
 ('Far zombies are drawn as flat sprites made from 128','远处的僵尸以平面精灵绘制，这些精灵由 128 张通用身体图片制作而成，而游戏原本在尸潮首次进入视野的那几帧才去绘制它们。现在改为在世界出现一秒后开始，每帧绘制两张，这样尸潮首次入视时它们已经准备好。图片相同，只是更早制作。',OPTION),
 ('Prepare the outline passes while the world loads','世界加载时准备轮廓描边流程',OPTION),
 ('The first outlined character or object','第一个带轮廓的角色或物体（被高亮的僵尸、鼠标下的物品）会让渲染线程去设置轮廓流程：三个屏幕大小的帧缓冲和它们的着色器，在路易斯维尔路线上那一帧耗时 10-11 毫秒。启用上面的“预先准备”选项后，它们改为在世界的第一帧创建。像素相同；三个帧缓冲从一开始就占用显存。',OPTION),
 ('Zombie batches: palette compare in one step','僵尸批次：调色板一步比较',OPTION),
 ('Zombies whose bone palettes are identical','骨骼调色板相同的僵尸共用一次上传；以前比较时用的是每次读取八个字节的调用，在 JIT 编译完成之前每次都要遍历调用栈（尸潮首次入视时每帧约占用渲染线程 0.6 毫秒）。现在对两段范围做一次内存比较。结果相同（已在 228,114 次比较中核对）。',OPTION),
 ('The game draws its flat zombie sprites as black silhouettes','游戏把平面僵尸精灵画成黑色剪影。启用后，它们会获得所在方格这一比例的光照，更接近身旁受光的 3D 僵尸。没有“僵尸细节随帧率上限调整”（或固定数量）时，只有正在等待 3D 模型的新僵尸会被打光（“新僵尸先以精灵出现”）；远处的精灵仍保持游戏的原样。',OPTION),
 ('Zombie detail: new zombies start as sprites','僵尸细节：新僵尸先以精灵出现',OPTION),
 ('When a horde comes into view, a few hundred zombies','尸潮进入视野时，几百只僵尸会在一秒内换上 3D 模型，而每只都要先在渲染线程上制作它的服装图片，一帧里最多约 90 张（10 毫秒）。启用后，这些图片会按最近的僵尸优先、在下面的预算内分摊到之后的几帧里；仍在等待的僵尸会画成受光的平面精灵（光照比例见“僵尸细节：平面僵尸受光照”），待它的图片做好后，模型会在其上渐变淡入（见上面的渐变）。因“每帧给予的 3D 模型数”而推迟一帧获得 3D 模型的僵尸也会被打光。无论是否启用“僵尸细节随帧率上限调整”都有效；最近 510 只之外的远处平面僵尸，除非该项开启，否则保持游戏原样。自 2026-10-15 起默认开启（它只改变你在短时间内看到的画面：新僵尸会有几帧是精灵）。',OPTION),
 ('Zombie detail: clothing pictures per frame (us)','僵尸细节：每帧制作服装图片的时间（微秒）',OPTION),
 ("The render-thread time a frame may spend on new zombies'",'启用“新僵尸先以精灵出现”时，一帧最多可花在新僵尸首批服装图片上的渲染线程时间（每帧至少制作一张图片）。',OPTION),
 ('Zombie detail: clothing pictures per frame (count)','僵尸细节：每帧制作服装图片的数量',OPTION),
 ('only the time budget above','只受上面的时间预算限制',OPTION),
 ('When new zombies start as sprites, at most this many','启用“新僵尸先以精灵出现”时，每帧最多制作这么多张首批服装图片。每张还要花约 0.2 毫秒的 GPU 时间，而上面的渲染线程预算看不到这部分。',OPTION),
 ('Update schedule: the whole sort on other cores','更新调度：整个排序放到其他核心',OPTION),
 ('With the update schedule computed on other cores, the rest','在更新调度已放到其他核心计算的基础上，这一步的其余部分也移了过去：工作线程同样完成游戏线程原本做的逐对象检查，并从保存的引用读取每只僵尸当前的行为，而不是查表；游戏线程则根据工作线程读到的内容，按惯常顺序归档结果，不必再回头访问每只僵尸。调度结果相同，已逐个列表核对。自 2026-10-15 起默认开启。',OPTION),
 ('Zombie creation queue: new zombies spread over frames','僵尸创建队列：新僵尸分散到多帧',OPTION),
 ('When a chunk next to a horde loads','与尸潮相邻的区块加载时，游戏会在同一帧里让几十只僵尸变成实体，并为每只穿衣、配上动画：一帧要几毫秒。启用后，它们改为从队列中、在每帧很短的时间内创建（设置帧率上限时用该帧的空闲时间），因此会晚几帧出现；你周围 25 格内的僵尸仍立即创建，加载的前 3 秒像游戏原本那样一次全部创建，而且没有僵尸会等得比下面的最长等待更久，所以尸潮不会被削减。只改变僵尸何时出现，不改变出现哪些、出现在哪里。自 2026-10-15 起默认开启。',OPTION),
 ('Horde first sight: 3D models given per frame (us)','尸潮初次入视：每帧给予的 3D 模型预算（微秒）',OPTION),
 ('stock: every zombie at once','原版：所有僵尸一次完成',OPTION),
 ('A zombie that gets its 3D model builds the model','获得 3D 模型的僵尸，会在那一帧里构建模型和它的每一件服装；人群进入视野或视角转动时，很多僵尸会同时这样做（一帧 4 毫秒）。设置预算后，超出预算的僵尸会多保持一帧平面精灵（启用“新僵尸先以精灵出现”时会打光），并在之后的几帧里按最近优先获得模型。自 2026-10-15 起默认开启（500）。',OPTION),
 ('Horde first sight: lighter work in heavy frames','尸潮初次入视：繁忙帧减轻工作量',OPTION),
 ('When a horde first comes into view, dozens of frames','尸潮首次进入视野时，会连续几十帧都来不及完成。若一帧相对其时间槽开始得晚，或紧跟在几乎用满了时间的一帧之后，现在就会少创建一些排队的僵尸，也少给一些僵尸分配 3D 模型；这些工作转移到紧随其后较轻松的帧里。只改变僵尸何时出现，不改变出现哪些、出现在哪里。在设置帧率上限时、对僵尸创建队列和 3D 模型预算起作用（二者自 2026-10-15 起默认开启）。',OPTION),
 ('Horde first sight: a frame this late is heavy (us)','尸潮初次入视：晚于这个时间的帧算繁忙帧（微秒）',OPTION),
 ('A frame that starts more than this many microseconds','在帧率上限下，一帧比其时间槽晚开始超过这么多微秒，就算作繁忙帧。',OPTION),
 ('Horde first sight: a frame after this much work is heavy (%)','尸潮初次入视：前一帧工作量超过这个比例则算繁忙帧（%）',OPTION),
 ('A frame whose previous frame worked','若某帧的前一帧工作时间超过帧率上限每帧时间的这个比例，该帧算作繁忙帧。',OPTION),
 ('Horde first sight: zombie creation in a heavy frame (us)','尸潮初次入视：繁忙帧中创建僵尸的时间（微秒）',OPTION),
 ('The time a heavy frame may spend creating queued zombies.','繁忙帧中可用于创建排队僵尸的时间。',OPTION),
 ('Horde first sight: 3D models given in a heavy frame (us)','尸潮初次入视：繁忙帧中给予 3D 模型的时间（微秒）',OPTION),
 ('The time a heavy frame may spend giving zombies their 3D model.','繁忙帧中可用于给僵尸分配 3D 模型的时间。',OPTION),
 ('Horde first sight: 3D models only every Nth heavy frame','尸潮初次入视：每第 N 个繁忙帧才给予 3D 模型',OPTION),
 ('every heavy frame','每个繁忙帧都给予',OPTION),
 ('In a run of heavy frames only every Nth one','在连续的繁忙帧中，只有每第 N 帧会给僵尸分配 3D 模型；其余帧里它们多保持一帧平面精灵。',OPTION),
 ("Zombie creation queue: use the frame's spare time (us kept free)",'僵尸创建队列：利用该帧空闲时间（预留的微秒数）',OPTION),
 ('a fixed time a frame','每帧固定时间',OPTION),
 ('At a frame cap, queued zombies are created in the time','设置帧率上限时，排队僵尸会利用上一帧在到达上限前未用完的时间（减去这个余量）来创建，而不是每帧固定一段时间。仅在启用僵尸创建队列时有效。',OPTION),
 ('Zombie creation queue: zombies a heavy frame creates at least','僵尸创建队列：繁忙帧至少创建的僵尸数',OPTION),
 ('default: none unless they waited too long','默认：除非等得太久，否则不创建',OPTION),
 ('the earlier rule','沿用此前的规则',OPTION),
 ('A heavy frame creates at least this many queued zombies.','繁忙帧至少创建这么多只排队的僵尸。仅在启用僵尸创建队列时有效。',OPTION),
 ('Zombie creation queue: longest wait (ms)','僵尸创建队列：最长等待（毫秒）',OPTION),
 ('A queued zombie waits at most this long','排队的僵尸最多等这么久，因此慢机器每帧那一点时间也不会削减尸潮。仅在启用僵尸创建队列时有效。',OPTION),
 ('Zombie creation queue: time a frame for zombies that waited too long (us)','僵尸创建队列：等得太久的僵尸每帧可用时间（微秒）',OPTION),
 ('all at once','一次全部创建',OPTION),
 ('The queued zombies past the longest wait','等待超过最长等待的排队僵尸，会在每帧这么多时间内创建，而不是全部挤在一帧里（等待达到最长等待的三倍后则一次全部创建）。仅在启用僵尸创建队列时有效。',OPTION),
 ("Frame queue: every frame on the cap's beat (adds input delay)",'帧队列：每一帧都按上限的节拍输出（增加输入延迟）',OPTION),
 ('With a frame cap, every frame is held back','设置帧率上限时，每一帧都会被扣留到它所显示的游戏时刻之后的固定时间点才输出，时间足够长，几乎每一帧到那时都已就绪（取最近 2 秒的第 99 百分位，含 GPU 时间）。这样，更新或绘制耗时比平时更长的帧也能按节拍到达屏幕，而不是迟到，前后的帧会吸收这段耗时。代价是输入延迟：在 120 fps 上限下，你的操作约晚 3-7 毫秒到达屏幕（以 120 km/h 驾驶时：从帧开始到屏幕的平均时间由 10.9 增加到 14.2 毫秒），尸潮较大时更多。以 120 km/h 驾驶、120 fps 上限时，9 毫秒内的帧由 92 % 升到 97.5 %，计入 GPU 时间（见下）后为 99.5 %。仅在你玩设置了帧率上限的世界时生效：不限帧率、菜单、暂停菜单、加载界面、固定刷新率显示器上开启垂直同步（垂直同步本身就决定了节拍）、macOS、或使用即时输入休眠时都不生效。生效期间取代“均匀帧输出”。关闭 = 与以前一样的显示调度。',OPTION),
 ("Frame queue: count the GPU's drawing time",'帧队列：计入 GPU 绘制时间',OPTION),
 ("The frame queue's holding time also covers",'帧队列的扣留时间还包含游戏交出帧之后 GPU 仍在绘制的时间（几帧后用 GPU 时间戳测得）。没有它，GPU 工作耗时较长的帧虽然按节拍交换，显示却偏晚。120 上限下的路易斯维尔尸潮：9 毫秒内的帧 96.6 → 98.7 %，代价是多 3-5 毫秒输入延迟。',OPTION),
 ('Frame queue: shortest holding time (% of a frame)','帧队列：最短扣留时间（占一帧的百分比）',OPTION),
 ('follow the recent frame times (the earlier default)','跟随最近的帧时间（此前的默认）',OPTION),
 ('default: fixed, as long as the longest','默认：固定，与最长扣留时间相同',OPTION),
 ('The frame queue holds each frame for a time between this and the longest','帧队列扣留每一帧的时间介于这个值和下面的最长扣留时间之间（占帧率上限每帧时间的百分比），随最慢的最近帧而变。最短扣留时间为 260、最长也为 260 时（自 2026-10-15 起的默认），扣留时间固定为 2.6 帧，在 120 fps 上限下为 21.7 毫秒：慢帧之后它不必再增长，而此前慢帧之后的那些帧正是因此来晚的。路易斯维尔尸潮、120 上限：9 毫秒内的帧比自适应扣留时间多约 0.4 个百分点，平均多约 2.5 毫秒输入延迟。更低 = 输入延迟更小、迟到帧更多。适用于“固定扣留时间的起始帧率（fps）”设置及以上的帧率上限；低于它时，使用低上限的最短扣留时间。',OPTION),
 ('Frame queue: longest holding time (% of a frame)','帧队列：最长扣留时间（占一帧的百分比）',OPTION),
 ('The longest the frame queue holds a frame','帧队列扣留一帧的最长时间，占帧率上限每帧时间的百分比。超过约 2.5 帧后，游戏线程会开始等待空闲的帧槽。',OPTION),
 ('Frame queue: fixed holding time from (fps)','帧队列：固定扣留时间的起始帧率（fps）',OPTION),
 ('at every frame cap','所有帧率上限下都固定',OPTION),
 ('The shortest holding time above (2.6 frames by default','上面的最短扣留时间（默认 2.6 帧，即固定扣留时间）只在帧率上限不低于这个 fps 时适用。2.6 帧在 120 fps 上限下是 21.7 毫秒，但在 60 时是 43 毫秒，在 30 时是 87 毫秒，这样的延迟你能感觉到；低于该上限时，队列改为跟随最近最慢的帧，从下面的低上限最短扣留时间开始（60 fps 时 10 毫秒，30 时 20 毫秒），并在加载、菜单或上限变更后从那里重新开始，几秒内稳定下来（见下面的低上限各项）。',OPTION),
 ('Frame queue: shortest holding time at low caps (% of a frame)','帧队列：低上限下的最短扣留时间（占一帧的百分比）',OPTION),
 ('default: follow the recent frame times','默认：跟随最近的帧时间',OPTION),
 ('Below the cap set in "fixed holding time from (fps)", the frame queue holds each frame for at least','低于“固定扣留时间的起始帧率（fps）”设定的上限时，帧队列至少把每帧扣留帧率上限每帧时间的这个比例，其余时间则取决于最近最慢的帧所需，直到最长扣留时间为止。更低 = 输入延迟更小、迟到帧更多。',OPTION),
 ('Frame queue at low caps: start from the shortest holding time (ms of steady frames)','低上限下的帧队列：从最短扣留时间开始（稳定帧的毫秒数）',OPTION),
 ('learn from the first frame (round 11','从第一帧开始学习（第 11 轮：加载期间的突发把它设成了最长）',OPTION),
 ('Below the cap set in "fixed holding time from (fps)": after a world loads','低于“固定扣留时间的起始帧率（fps）”设定的上限时：世界加载、菜单或暂停菜单关闭、或上限变更之后，帧队列从最短扣留时间开始，只有当帧在其节拍一帧之内就绪并持续这么久（最多 10 秒）后才开始从帧中学习。没有它，世界最初几秒的慢帧会把扣留时间设到最长（60 fps 上限时 43 毫秒，30 时 87 毫秒），而且要 20 秒到一分钟以上才降下来：输入延迟因此增加那么多。',OPTION),
 ('Frame queue at low caps: how fast the holding time falls','低上限下的帧队列：扣留时间下降的速度（每秒占一帧的百分比）',OPTION),
 ('1 ms a second, as at high caps','每秒 1 毫秒，与高上限时相同',OPTION),
 ('Below the cap set in "fixed holding time from (fps)", after a burst','低于“固定扣留时间的起始帧率（fps）”设定的上限时，一阵慢帧之后，扣留时间每秒最多下降帧率上限每帧时间的这个比例：25 % 在 60 fps 时是每秒 4.2 毫秒，在 30 时是 8.3 毫秒（高上限固定的每秒 1 毫秒，在 30 时要一分多钟）。更低 = 突发之后更稳定、输入延迟更大。',OPTION),
 ('Frame queue at low caps: safety margin (% of a frame)','低上限下的帧队列：安全余量（占一帧的百分比）',OPTION),
 ('Below the cap set in "fixed holding time from (fps)", the holding time is the slowest','低于“固定扣留时间的起始帧率（fps）”设定的上限时，扣留时间等于最近最慢帧的时间加上帧率上限每帧时间的这个比例（20 %：60 fps 时 3.3 毫秒，30 时 6.7 毫秒）。扣留时间在几秒内降下来后，这个余量让比最近稍慢的帧仍能按节拍到达：在路易斯维尔尸潮路线回放中，20 % 的迟到帧不比旧的缓慢下降的扣留时间更多，而旧方案在 30 fps 上限下一直停在 50-87 毫秒。更低 = 输入延迟更小、迟到帧更多。',OPTION),
 ("Priority of the game's helper threads (Mac)",'游戏辅助线程的优先级（Mac）',OPTION),
 ('work the player waits for: keeps its cores when other programs are busy','需要玩家等待的工作：其他程序繁忙时仍保有核心',OPTION),
 ('background work: the efficient cores first','后台工作：优先使用能效核心，让位于其他程序',OPTION),
 ("the game and render threads' own class",'游戏线程和渲染线程自己的等级',OPTION),
 ('The helper threads that update and draw the zombies','每帧与游戏线程一起更新和绘制僵尸的辅助线程。macOS 把它们放在后台的“utility”等级：当旁边有虚拟机、编译或 Spotlight 在忙时，它们会失去核心，游戏线程每帧都要等它们（在 MacBook Pro M1 Pro 上，旁边有四个核心繁忙时的路易斯维尔尸潮：35 fps）。设为 user-initiated 时它们能跟上（55 fps，与旁边没有其他程序时相同）。对 Windows 和 Linux 无影响。下次启动生效。',OPTION),
 ("Java's optimizing compiler leaves out the branches",'Java 的优化编译器会省略方法在被分析期间从未走过的分支；游戏之后一旦走到其中一个（新的街道、不同的僵尸状态），已编译的代码就会被丢弃并重新编译。走过世界 100 秒的路程会这样发生约 2,000 次，并让一个编译线程整段路程都在忙（16,600 次编译）。开启后编译器保留每个分支：编译器的 CPU 时间减半，游戏运行速度不变。自 2026-10-15 起它还会阻止编译器按方法见过的类型做赌注（-XX:-UseTypeSpeculation）：在路易斯维尔路线上约有 45 次这样的赌注失败，其中一次发生在尸潮初次入视时玩家的视线检查里。写入游戏的启动器文件，下次启动生效；卸载程序会把它去掉。',OPTION),
 ('auto: 5 ms with the tuned settings below','自动：使用下面调优设置时为 5 毫秒，否则为 G1 自己的 200 毫秒',OPTION),
 ('The longest pause G1 aims for. Auto (0','G1 力求达到的最长暂停时间。自动（0，默认）在启用“G1针对稳定帧调优”时是 5 毫秒，不启用时是 G1 自己的 200 毫秒目标。使用 200 毫秒时，尸潮中的暂停有 50-75 毫秒；使用 5 毫秒和调优设置时通常为 3-5 毫秒。下次启动生效。',OPTION),
 ('G1 tuned for steady frames','G1针对稳定帧调优',OPTION),
 ('With G1 (the default collector)','使用 G1（默认回收器）时，下次启动还会加上在路易斯维尔尸潮上测得的设置：很小的年轻代，频繁回收、暂停很短；存活的对象直接移入老年代，而不是来回复制；老年代分成许多小步骤清理；并给已编译的代码更大的空间，使它不再引发额外的回收周期。在相同堆大小下，暂停时间从 7-12 毫秒降到通常 3-5 毫秒。只在测试过的 Java 版本上写入游戏的启动器文件，而且你自己设置了其中任何 G1 选项时会略过；卸载程序会把它们去掉。下次启动生效。',OPTION),
 ("Garbage collection in the frame cap's spare time",'帧率上限空闲时间内的垃圾回收',OPTION),
 ('With a frame cap, the collection of short-lived objects','设置帧率上限时，原本会落在某一帧中间的短寿命对象回收（几毫秒的暂停），会在上限之前有空闲时间的那一帧结尾提前几帧启动，因此不会再让某一帧来晚。它用一次性内存填满年轻代的剩余部分，以便在那一刻启动回收；游戏本身不受影响。在 120 fps 的路易斯维尔尸潮上，计划好的回收让帧损失 1-3 毫秒，而不是 10-14。需要 G1（默认）；没有上限时不会有变化。',OPTION),
 ('Spare-time garbage collection under the frame queue','帧队列下的空闲时间垃圾回收',OPTION),
 ('default: in the spare time, only while','默认：在空闲时间内，仅当被扣留帧的交换离得足够远时',OPTION),
 ('the spare-time rule as without the queue','与没有队列时的空闲时间规则相同',OPTION),
 ('from its own thread right after a held swap','在一次被扣留的交换之后，由它自己的线程运行',OPTION),
 ('from its own thread inside a long hold','在一次长时间扣留之中，由它自己的线程运行',OPTION),
 ('Where the collection above runs while the frame queue holds frames','帧队列扣留帧时，上面的回收在哪里运行。在游戏线程的空闲时间里，它可能与扣留的末尾重叠，使那一帧来晚（在一次路易斯维尔测试中 28 次回收里有 8 次）；slack 会等到某一帧的交换留出足够空间才进行回收：35 次回收中 35 次都没有迟到帧。',OPTION),
 ('Chunk joining: border recalc without repeats','区块并入：边界重算不再重复',OPTION),
 ('When a loaded chunk joins the world, its border squares','已加载的区块并入世界时，它的边界方格会对照邻居重新计算（碰撞、寻路、视线）。在这一遍里，游戏会把每个方格的地块属性重新计算约十五次，把它的可步行邻居连接重新计算几十次；现在各算一次，结果相同。这一遍的耗时约减半。',OPTION),
 ('Tile property lookups by id','按 id 查找地块属性',OPTION),
 ("Questions like 'does this tile carry a fuel amount'",'“这个地块是否带有燃料量”之类的问题，原本每次都要在表里按名称查找属性；现在为每种属性类型保存答案的 id。答案相同，区块并入和绘制的工作更少。',OPTION),
 ('Chunk joining: cost estimate','区块并入：耗时估算',OPTION),
 ('until 2026-10-15','到 2026-10-15 为止',OPTION),
 ('How the spare-time scheduler guesses','空闲时间调度器如何估计下一个区块的并入是否放得进一帧剩下的时间。chunk：整个并入过程的滚动平均值。square：为每个方格学习的耗时，一个很重的区块会让它长期偏悲观，于是区块等待之后又一次性在一帧里并入好几个。',OPTION),
 ('Chunk joining: longest wait for spare time (frames)','区块并入：等待空闲时间的最长帧数',OPTION),
 ('600 frames, until 2026-10-15','600 帧，到 2026-10-15 为止',OPTION),
 ("A loaded chunk that does not fit a frame's spare time",'放不进一帧空闲时间的已加载区块，在这么多帧之后仍会并入，选在较轻松的一帧，因此队列不会堵在某个很重的区块后面。世界加载或传送时保持原版的数量。',OPTION),
 ('Chunk joining: an overdue chunk joins in the next spare time','区块并入：逾期的区块在下一次空闲时间并入',OPTION),
 ('A chunk past its longest wait joins','超过最长等待的区块在下一帧的空闲时间并入，无论是否为较轻松的帧（仍然每帧只并入一个这样的区块）。',OPTION),
 ('Chunk joining: time a frame may spend on a backlog (us)','区块并入：一帧处理积压的时间（微秒）',OPTION),
 ('stock: the whole count','原版：全部数量',OPTION),
 ('When chunks queue up while you move','移动时区块排起队，一帧只会并入它们直到用掉这么多时间（至少一个）；其余的在之后几帧的空闲时间里并入。以前每个这样的帧都要超过 4 毫秒。世界加载或传送时保持原版的数量。',OPTION),
 ('Warm-start cache: save it without lambda linking','热启动缓存：不用 lambda 链接保存（让它真正生效）',OPTION),
 ("With the game's Java (Zulu 25.0.1)",'在游戏使用的 Java（Zulu 25.0.1）上，热启动缓存从未写出：Java 在录制启动结束保存缓存时崩溃（每第二次退出后游戏文件夹里都有一个 hs_err 文件），所以下次启动找不到缓存，又重新录制，如此循环。不使用 Java 预链接的 lambda 调用（-XX:-AOTInvokeDynamicLinking）保存后，缓存可以写出，并保留已加载的类和所有方法的剖析信息。需要开启热启动缓存。写入游戏的启动器文件，下次启动生效；卸载程序会把它去掉。',OPTION),
]
PZO_CHOICES={'mesh':'按网格（mesh）','format':'按布局（format）','window':'分组（window）','swap':'交换后（swap）','hold':'扣留中（hold）',
             'slack':'空闲时间（slack）','chunk':'区块（chunk）','square':'方格（square）',
             'user-initiated':'用户发起（user-initiated）','utility':'后台（utility）','user-interactive':'用户交互（user-interactive）'}

def pzo(manifest):
    target=manifest['targets']['PZ_Optimization'];old=read(ROOT/target['reviewFile'])
    folder=ROOT/'translation_reviews/pzopt-20261016-zh-CN';previous=ROOT/target['reviewDirectory']
    assert previous.name=='pzopt-20261014b-zh-CN'
    known={r['source']:r for r in old['records']};rows=[];used=set()
    source=read(folder/'source.json');fresh=[r['source'] for r in source if r['source'] not in known]
    def lookup(text):
        exact=[i for i,e in enumerate(PZO_DISPLAY) if e[0]==text]
        if exact:return exact[0]
        hits=[i for i,e in enumerate(PZO_DISPLAY) if text.startswith(e[0])]
        assert len(hits)==1,(text[:80],hits)
        return hits[0]
    new={}
    for text in fresh:
        if text in PZO_CHOICES:new[text]=(PZO_CHOICES[text],CHOICE);continue
        if text.startswith('pzopt.') or text=='ZombieGroupManager':new[text]=(None,TECH_CLASS);continue
        if re.fullmatch(r'[a-z][A-Za-z0-9]*',text):new[text]=(None,TECH_KEY);continue
        i=lookup(text);assert i not in used,(text[:80],i);used.add(i)
        new[text]=(PZO_DISPLAY[i][1],PZO_DISPLAY[i][2])
    assert used==set(range(len(PZO_DISPLAY))),[PZO_DISPLAY[i][0] for i in set(range(len(PZO_DISPLAY)))-used]
    for r in source:
        prev=known.get(r['source'])
        if prev:translation,reason=prev['translation'],prev['reason']
        else:translation,reason=new[r['source']]
        rows.append({k:v for k,v in dict(r,translation=translation,reason=reason,status='reviewed').items() if k not in ('known','previous_translation')})
    bad=[]
    for r in rows:
        if r['source'] in new and r['translation'] is not None:
            a=sorted(re.findall(r'\d+(?:[.,]\d+)*',r['source']));b=sorted(re.findall(r'\d+(?:[.,]\d+)*',r['translation']))
            if a!=b:bad.append((r['id'],r['source'][:50],list((__import__('collections').Counter(a)-__import__('collections').Counter(b)).elements()),list((__import__('collections').Counter(b)-__import__('collections').Counter(a)).elements())))
    assert not bad,str(bad)
    removed=read(folder/'removed-source.json');assert [r['id'] for r in removed]==[758,2757,1121,2519,2520],[r['id'] for r in removed]
    dump(folder/'records-reviewed.json',rows)
    for name in ['overlay-reviewed.json','dynamic-reviewed.json']:shutil.copyfile(previous/name,folder/name)
    dump(folder/'cleanup.json',{'removed_records':removed,'retired_records':[],'removed_overlay':[],'retired_overlay':[]})
    target.update(upstreamVersion=read(folder/'inventory.json')['version'],reviewDirectory=rel(folder),reviewFile='translation_reviews/pzopt-20261016.json')
    target['sourceStatistics']=dict(luaLiterals=len(rows),luaDisplay=sum(r['translation'] is not None for r in rows),
        luaTechnical=sum(r['translation'] is None for r in rows),overlayMappings=len(old['overlay']),dynamicTemplates=len(old['dynamic']))
    dump(ROOT/'mod_manifest.json',manifest)
    from build_pzopt import prepare
    ui,_=prepare();update_keys(target,{'UI':ui});dump(ROOT/'tests/test_data/pzopt_en_keys.json',sorted(ui))
    print('PZO',len(rows),'literals; display',target['sourceStatistics']['luaDisplay'],'new display',sum(v[0] is not None for v in new.values()),'UI keys',len(ui))

# ---------------------------------------------------------------- Project Viewpoint QOL
QOL_ZH={
 'Scroll to zoom the camera in third person; fully zoomed in switches to first person. Works on foot and in vehicles.':
  '第三人称下滚动滚轮拉近或拉远相机；拉到最近时切换至第一人称。步行和乘车时都有效。',
 'In third person, scroll the mouse wheel to move the camera in and out. Zooming all the way in switches seamlessly to first person. Works on foot and in vehicles.':
  '第三人称下，滚动滚轮拉近或拉远相机；拉到最近时会平滑切换至第一人称。步行和乘车时都有效。',
 'Disable extra camera effects':'禁用额外镜头效果',
 "Removes Viewpoint's reaction camera moves: the bite push-in and wobble, the knockdown dip, the death cam and the climb/getup shifts. Viewpoint's own Camera motion setting still covers shake and weapon kick.":
  '移除 Viewpoint 的反应式镜头动作：被咬时的推近和晃动、被扑倒时的下沉、死亡镜头，以及攀爬／起身时的位移。晃动和武器后坐仍由 Viewpoint 自己的“镜头运动”设置控制。',
}
QOL_STALE=['Scroll to zoom the camera in third person; fully zoomed in switches to first person.',
           'In third person, scroll the mouse wheel to move the camera in and out. Zooming all the way in switches seamlessly to first person.']
def literals(root):
    result={}
    for path in sorted(Path(root).rglob('*.lua')):
        text=path.read_text('utf-8-sig')
        for m in TOKEN.finditer(text):
            if not m.group().startswith('--'):
                value=decode(m.group())
                if re.search('[A-Za-z]',value):result.setdefault(value,[]).append((path,text.count('\n',0,m.start())+1))
    return result

def qol(manifest):
    target=manifest['targets']['ProjectViewpointQOL'];old=(ROOT/target['reviewFile']).parent;new=ROOT/'translation_reviews/viewpoint-qol-20261016'
    assert old.name=='viewpoint-qol-20261014'
    rows=read(old/'records-reviewed.json');ui=read(ROOT/target['sourceDir']/'UI.json');native=read(old/'native-reviewed.json')
    scan=literals(SNAP/'3811256204'/'mods/ProjectViewpointQOL');was=literals(PREV/'3811256204'/'mods/ProjectViewpointQOL')
    before={r['source'] for r in rows}
    fresh=sorted(set(scan)-set(was));assert set(was)-set(scan)==set(QOL_STALE),set(was)-set(scan)
    assert len(fresh)==12 and not set(fresh)&before,fresh
    for s in QOL_STALE:
        stale=[r for r in rows if r['source']==s];assert len(stale)==1
        ui.pop(f"UI_LaoYu_QOL_{stale[0]['id']:04d}")
        native.pop(s,None)
    rows=[r for r in rows if r['source'] not in QOL_STALE]
    opt=(SNAP/'3811256204/mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua').read_text('utf-8-sig')
    table={decode(m.group()) for line in opt.splitlines() if re.match(r'\s*\{\s*"[A-Za-z]+",\s*"QOL/',line) for m in TOKEN.finditer(line)}
    nextid=max(r['id'] for r in rows)+1
    for s in fresh:
        zh=QOL_ZH.get(s)
        loc=[{'file':str(p.relative_to(SNAP/'3811256204/mods/ProjectViewpointQOL')),'line':n,'context':''} for p,n in scan[s][:2]]
        row=dict(id=nextid,source=s,locations=loc,translation=zh,status='reviewed',reason=SHOWN if zh else TECH_ANY,native=False)
        if zh:
            name='UI_LaoYu_QOL_'+f'{nextid:04d}';ui[name]=zh
            if s in table:row['native']=True;native[s]=name
        rows.append(row);nextid+=1
    assert set(QOL_ZH)<={r['source'] for r in rows}
    dump(new/'records-reviewed.json',rows);dump(new/'native-reviewed.json',native)
    options=options_of(opt,'TickBox|KeyBind|Slider')
    titles=[decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)',opt)]
    prev=read(old/'options-reviewed.json')
    assert titles==prev['titles']
    assert sorted(o['id'] for o in options)==sorted([o['id'] for o in prev['options']]+['disableCameraEffects'])
    dump(new/'options-reviewed.json',{'options':options,'titles':titles})
    bysrc={r['source']:r['translation'] for r in rows if r['translation'] is not None}
    mappings=read(ROOT/'mod_options_titles.json')
    mappings['optionTexts']=[r for r in mappings['optionTexts'] if r['modOptionsId']!='ProjectViewpointQOL']
    base={'modOptionsId':'ProjectViewpointQOL','workshopId':'3811256204','source':'Workshop 3811256204 / Project Viewpoint QOL',
          'sourceFile':'mods/ProjectViewpointQOL/42/media/lua/client/ProjectViewpointQOL_Options.lua'}
    for option in options:
        fields={k:{'sourceValue':option[k],'zhCN':bysrc[option[k]]} for k in ('name','tooltip') if option[k]}
        mappings['optionTexts'].append(dict(base,optionId=option['id'],fields=fields))
    dump(ROOT/'mod_options_titles.json',mappings)
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    dump(new/'upstream-files.json',files(SNAP/'3811256204'))
    target.update(reviewFile=rel(new/'records-reviewed.json'),upstreamVersion='workshop-20261016')
    print('QOL options',len(options),'UI keys',len(ui),'native',len(native),'rows',len(rows))

# ---------------------------------------------------------------- Recoil & ADS 1.9.1
ADS_ID='3812612054'
ADS_REST_NAME='Weapon rest and bipods'
ADS_REST_TIP_LUA='Rest the handguard on a table, counter, low wall, fence or window sill with the sights up, or go prone (Advanced Movement), and the sway settles; with a deployed bipod it all but stops and the recoil is halved.'
ADS_BIPOD_NAME='Deploy bipods automatically'
ADS_BIPOD_TIP_LUA="Bipods go down by the gun pack's own action when you go prone or rest the gun, and fold when you walk off."
ADS_ZH={
 ADS_REST_NAME:'武器依托与两脚架',
 ADS_REST_TIP_LUA:'瞄具抬起时把护木架在桌子、柜台、矮墙、围栏或窗台上，或者趴下（高级移动），晃动就会平稳下来；展开两脚架时晃动几乎消失，后坐力减半。',
 ADS_BIPOD_NAME:'自动部署两脚架',
 ADS_BIPOD_TIP_LUA:'趴下或把枪架稳时，两脚架会通过枪械包自带的动作放下；走开时会收起。',
}
ADS_WINDOW_REST_PREFIX="Rest the gun's handguard on a table"
ADS_WINDOW_BIPOD_PREFIX='Guns with a bipod'
ADS_WINDOW_ZH={
 ADS_WINDOW_REST_PREFIX:'瞄具抬起时把枪的护木架在桌子、柜台、矮墙、围栏或窗台上，或者趴下（Viewpoint 高级移动），晃动就会平稳下来；展开两脚架时晃动几乎消失，后坐力减半。表面检测需要开启“武器实体碰撞”。',
 ADS_WINDOW_BIPOD_PREFIX:'带两脚架的枪（Guns of Marz、Gael’s Gun Store、VFE M60）会在你趴下或把枪架在物体上时，通过枪械包自带的动作放下两脚架，走开时收起。也可以用“选项→按键”中的“两脚架”键手动切换。',
}
ADS_CATALOG={'window sill':'窗台','low wall / fence':'矮墙／围栏','PRONE':'俯卧','RESTED':'依托','BIPOD':'两脚架'}
ADS_BINDING_NEW={'UI_optionscreen_binding_ProjectViewpointADS:Bipod':'两脚架（部署／收起）'}
def ads(manifest):
    target=manifest['targets']['ProjectViewpointADS'];old=read(ROOT/target['reviewFile']);folder=ROOT/'translation_reviews/viewpoint-ads-20261016'
    assert target['reviewFile'].endswith('viewpoint-ads-20261014/records-reviewed.json')
    english=read(SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/lua/shared/Translate/EN/UI.json');ui=read(ROOT/target['sourceDir']/'UI.json')
    assert set(english)-set(ui)==set(ADS_BINDING_NEW),set(english)-set(ui)
    jar=read(ROOT/'reports/upstream-20261016/3812612054/ProjectViewpointADS.jar-strings.json')['added']
    window={}
    for prefix in ADS_WINDOW_ZH:
        hits=[s for s in jar if s.startswith(prefix)];assert len(hits)==1,prefix;window[hits[0]]=ADS_WINDOW_ZH[prefix]
    for s in ('window sill','low wall / fence'):assert s in jar,s
    lua=literals(SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/lua')
    for s in ('PRONE','RESTED','BIPOD'):assert s in lua,s
    rows=[dict(r) for r in old]
    def modoption(option,field,source):
        return dict(key=f'UI_LaoYu_ModOptionsText_ProjectViewpointADS_{option}_{field}',source=source,delivery='modoptions',translation=ADS_ZH[source],status='reviewed')
    add=[modoption('rest','Name',ADS_REST_NAME),modoption('rest','Tooltip',ADS_REST_TIP_LUA),
         modoption('bipodAuto','Name',ADS_BIPOD_NAME),modoption('bipodAuto','Tooltip',ADS_BIPOD_TIP_LUA)]
    for source,zh in list(window.items())+list(ADS_CATALOG.items()):
        add.append(dict(key=ads_key(source),source=source,delivery='catalog',translation=zh,status='reviewed'))
    have={r['key'] for r in rows};assert not have&{r['key'] for r in add}
    rows+=add;assert len({r['key'] for r in rows})==len(rows)
    dump(folder/'records-reviewed.json',rows)
    dump(folder/'cleanup.json',{'added_records':[r['key'] for r in add],'keybinding_labels':ADS_BINDING_NEW})
    text=(SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/lua/client/PVADS/PVADS_Options.lua').read_text('utf-8-sig')
    masked=TOKEN.sub(lambda m:' '*len(m.group()),text)
    settings=read(ROOT/'translation_reviews/viewpoint-ads-20261014/options-source.json');previous={o['id']:o for o in settings['options']}
    options=[]
    for match in re.finditer(r'opts:add(TickBox|KeyBind|Slider|ComboBox)\(',text):
        depth=1
        for end in range(match.end(),len(masked)):
            if masked[end]=='(':depth+=1
            if masked[end]==')':depth-=1
            if depth==0:break
        strings=[decode(m.group()) for m in TOKEN.finditer(text[match.end():end]) if not m.group().startswith('--')]
        options.append({'id':strings[0],'kind':match.group(1),'name':strings[1],'tooltip':strings[2] if len(strings)>2 else None,'call':text[match.start():end+1]})
    assert set(previous)|{'rest','bipodAuto'}=={o['id'] for o in options},set(previous)^{o['id'] for o in options}
    settings['options']=options
    dump(folder/'options-source.json',settings)
    ui.update({r['key']:r['translation'] for r in rows if r['delivery']=='catalog'});ui.update(ADS_BINDING_NEW)
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    mappings=read(ROOT/'mod_options_titles.json')
    base=[r for r in mappings['optionTexts'] if r['modOptionsId']=='ProjectViewpointADS' and r['optionId']=='steady'][0]
    base={k:v for k,v in base.items() if k not in('optionId','fields')}
    for id,name,tip in [('rest',ADS_REST_NAME,ADS_REST_TIP_LUA),('bipodAuto',ADS_BIPOD_NAME,ADS_BIPOD_TIP_LUA)]:
        mappings['optionTexts'].append(dict(base,optionId=id,fields={'name':{'sourceValue':name,'zhCN':ADS_ZH[name]},'tooltip':{'sourceValue':tip,'zhCN':ADS_ZH[tip]}}))
    dump(ROOT/'mod_options_titles.json',mappings)
    jarfile=SNAP/ADS_ID/'mods/ProjectViewpointADS/42/media/java/client/ProjectViewpointADS.jar'
    target.update(upstreamVersion='1.9.1',reviewFile=rel(folder/'records-reviewed.json'),upstreamJar=str(jarfile))
    dump(folder/'upstream-files.json',files(SNAP/ADS_ID))
    print('ADS rows',len(rows),'catalog keys',len(ui))

# ---------------------------------------------------------------- Viewpoint Interface 0.10.1
UI_ID='3812616893'
UI_ZONE_NAME='Safehouse and safe zone borders'
UI_ZONE_TIP=("On servers, a line on the ground at the edge of your safehouse (green) and non-PvP zones (blue) within 30 tiles; staff also see other safehouses (red). "
             "Replaces the isometric zone fill, which cannot be drawn in first or third person.")
UI_ZONE_ZH=('安全屋与安全区边界','在服务器上，会在你的安全屋（绿色）和 30 格范围内非 PvP 区域（蓝色）的边缘地面上画一条线；管理人员还能看到其他安全屋（红色）。取代等距视角的区域填色，那种填色在第一人称和第三人称下无法绘制。')
def interface(manifest):
    target=manifest['targets']['ViewpointUI'];old=ROOT/'translation_reviews/viewpoint-interface-20261014';new=ROOT/'translation_reviews/viewpoint-interface-20261016'
    assert target['reviewFile'].startswith('translation_reviews/viewpoint-interface-20261014/')
    rows=read(old/'literal-reviewed.json');source=read(old/'literal-source.json');by={r['source']:r for r in rows}
    mod=SNAP/UI_ID/'mods/ViewpointUI/42'
    scan={}
    for path in sorted((mod/'media/lua').rglob('*.lua')):
        text=path.read_text('utf-8-sig');tokens=[m for m in TOKEN.finditer(text) if not m.group().startswith('--')];i=0
        while i<len(tokens):
            token=tokens[i];value=decode(token.group());end=token.end()
            while i+1<len(tokens) and re.fullmatch(r'\s*\.\.\s*',text[end:tokens[i+1].start()]):
                i+=1;value+=decode(tokens[i].group());end=tokens[i].end()
            i+=1
            if not re.search('[A-Za-z]',value):continue
            context=text[text.rfind('\n',0,token.start())+1:text.find('\n',end)].strip()[:300]
            scan.setdefault(value,[]).append({'file':'media/lua/'+path.relative_to(mod/'media/lua').as_posix(),'line':text.count('\n',0,token.start())+1,'context':context})
    translations={UI_ZONE_NAME:UI_ZONE_ZH[0],UI_ZONE_TIP:UI_ZONE_ZH[1]}
    state={'id':max(r['id'] for r in rows)+1};added=[]
    for text,locations in scan.items():
        if text in by:continue
        zh=translations.get(text)
        if zh is not None:reason=SHOWN
        elif re.match(r'^(IGUI|UI|ContextMenu)_\w*$',text):reason='游戏自带翻译键，保持原样。'
        else:reason='内部标识、日志、代码模式或资源路径，非界面显示文字，保持原样。'
        row=dict(id=state['id'],key=f"UI_LaoYu_VPInterface_{state['id']:04d}",source=text,locations=locations,translation=zh,status='reviewed',reason=reason)
        rows.append(row);source.append({k:v for k,v in row.items() if k not in('translation','status','reason')});by[text]=row;state['id']+=1;added.append(row)
    assert set(translations)<=set(by) and all(by[t]['translation'] for t in translations)
    dump(new/'literal-reviewed.json',rows);dump(new/'literal-source.json',source)
    for name in ['gear-slots-reviewed.json','translation.md','01-analysis.md','02-prompt.md','text-fields-reviewed.json','text-fields-source.json']:shutil.copyfile(old/name,new/name)
    text=(mod/'media/lua/client/ViewpointUI/Settings.lua').read_text('utf-8-sig')
    options=options_of(text,'TickBox|KeyBind|Slider|ComboBox')
    previous=read(old/'options-source.json')
    assert {o['id'] for o in previous['options']}|{'zoneLines'}=={o['id'] for o in options}
    settings=dict(previous,options=[{k:o[k] for k in('id','kind','name','tooltip')} for o in options])
    dump(new/'options-source.json',settings);dump(new/'upstream-files.json',files(SNAP/UI_ID))
    mappings=read(ROOT/'mod_options_titles.json')
    option=[o for o in options if o['id']=='zoneLines'][0];assert option['name']==UI_ZONE_NAME and option['tooltip']==UI_ZONE_TIP
    base=[r for r in mappings['optionTexts'] if r['modOptionsId']=='VPInterface'][0];base={k:v for k,v in base.items() if k not in('optionId','fields')}
    base['source']='Workshop 3812616893 / Viewpoint Interface 0.10.1'
    for r in mappings['optionTexts']+mappings['titles']+mappings['rowTexts']:
        if 'VPInterface' in (r.get('modOptionsIds') or [r.get('modOptionsId')]):r['source']='Workshop 3812616893 / Viewpoint Interface 0.10.1'
    mappings['optionTexts'].append(dict(base,optionId='zoneLines',fields={'name':{'sourceValue':UI_ZONE_NAME,'zhCN':UI_ZONE_ZH[0]},'tooltip':{'sourceValue':UI_ZONE_TIP,'zhCN':UI_ZONE_ZH[1]}}))
    dump(ROOT/'mod_options_titles.json',mappings)
    ui=read(ROOT/target['sourceDir']/'UI.json')
    for r in added:
        if r['translation'] is not None:ui[r['key']]=r['translation']
    dump(ROOT/target['sourceDir']/'UI.json',ui);update_keys(target,{'UI':ui})
    jar=SNAP/UI_ID/'mods/ViewpointUI/42/media/java/client/ViewpointUI.jar'
    target.update(upstreamVersion='0.10.1',reviewFile=rel(new/'literal-reviewed.json'),upstreamJar=str(jar))
    print('Interface rows',len(rows),'added',len(added),'display',sum(r['translation'] is not None for r in rows),'catalog',len(ui),'options',len(options))

# ---------------------------------------------------------------- Viewpoint 0.1.6.1
VP_ADDED=['vertex','geometry','fragment','tessellation control','tessellation evaluation','compute','uShadowCascades','uFarShadowMap','localTime']
def viewpoint(manifest):
    # 0.1.6.1 adds shader-stage names, uniform names and two [Viewpoint] log lines to its JAR; nothing it draws on screen changed.
    target=manifest['targets']['Viewpoint'];old=ROOT/target['reviewFile'];new=ROOT/'translation_reviews/viewpoint-0.1.6.1-20261016'
    assert old.parent.name=='viewpoint-0.1.6-20261011'
    review=read(old)
    added=read(ROOT/'reports/upstream-20261016/3809306528/Viewpoint.jar-strings.json')['added']
    assert set(VP_ADDED)<=set(added) and len(added)==11
    known={r['source'] for r in review['records']}
    assert not [s for s in added if s in known and s not in VP_ADDED]
    review.update(version='0.1.6.1',compatibleVersions=['0.1.6','0.1.6.1'],jarStringsAddedWithoutDisplayText=sorted(added))
    dump(new/'review.json',review)
    target.update(upstreamVersion='0.1.6.1',reviewFile=rel(new/'review.json'))
    print('Viewpoint 0.1.6.1: records',len(review['records']))

def finish(manifest):
    assert manifest['mod']['modversion']=='1.16.0'
    manifest['upstreamAudit']={'date':'2026-10-16','snapshot':'build/workshop-snapshot-1.16.0b','report':'reports/upstream-20261016/inventory.json',
                               'baselineBackup':'backups/before-1.16.0b-upstream-20261016/project.zip'}
    print('manifest keeps 1.16.0')

def main():
    for step in sys.argv[1:]:
        manifest=read(ROOT/'mod_manifest.json');globals()[step](manifest);dump(ROOT/'mod_manifest.json',manifest)

if __name__=='__main__':main()

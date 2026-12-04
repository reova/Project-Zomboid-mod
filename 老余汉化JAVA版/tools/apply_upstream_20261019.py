"""Connect the 2026-10-19 upstream changes (1.17.0): PZO d1bbdcf, QOL, ImmersiveDriving, TrueWeathers, Interface."""
import json,re,sys,collections
from pathlib import Path
from apply_upstream_20261012 import ROOT,read,dump,files,update_keys,rel,hashlib,shutil
from apply_upstream_20261014 import TECH_CLASS,TECH_KEY,OPTION
from apply_upstream_20261014b import TITLE,CHOICE

SNAP=ROOT/'build/workshop-snapshot-1.17.0'
PREV=ROOT/'build/workshop-snapshot-1.16.0b'
TECH_LOG='日志、协议字段、资源路径或内部标识，保持原样。'
VISIBLE='可见界面文本或拼接片段。'

# ---------------------------------------------------------------- PZ_Optimization d1bbdcf
# source id (inside translation_reviews/pzopt-20261019-zh-CN/source.json) -> translation
PZO_ID={
 2985:'受上限限制',
 3110:'基准测试已停止',3111:'游戏将以正常模式重新启动……',3112:'游戏将关闭；请重新启动以进入正常游戏。',
 3113:'基准测试第 %s／%s 轮：%s（%s）',3114:'冷却中：%d 秒',3115:'正在加载基准测试世界……',
 3116:'正在等待其他程序空闲：CPU 占用 %s %%（%s 秒）',3117:'按 Esc、点击鼠标或（B）可停止基准测试',
 3119:'基准测试  %s/%s  %s  -  %s，第 %s 轮  -  %s',3120:'约剩 %d 分钟',3121:'约剩 %d 秒',3122:'   整次运行 ',
 3124:'与原版游戏对比（关闭 PZ Optimization）',
 3125:'每个场景也会在关闭 PZ Optimization 的情况下运行，按 A-B-B-A 顺序排列，报告由此显示这台电脑启用它后快了多少。本次运行时长翻倍；原版轮次启动更慢。',
 3127:'测试期间不限制帧率',
 3128:'场景运行期间关闭帧率限制和垂直同步，使分数反映电脑的实际能力，而不是帧率上限。关闭时：保留你自己的帧率上限（被上限卡住的一轮只会报告一个边界，而不是具体数值）。',
 3130:'先运行一轮预热（不计时）',
 3131:'先运行一轮不计时的预热，让缓存、着色器和文件系统在开始测量前先热起来。',
 3133:'定时演示：镜头按帧锁定（步行路线）',
 3134:'步行路线按帧而不是按秒推进：每次运行绘制的画面完全相同，代价是不再遵循游戏的实时行为。用于比较两块显卡或两个驱动。',
 3136:'每轮结束时截图',
 3137:'每轮结束时用游戏自带的截图功能截图，并与本次结果一起保存，用来核对场景画面是否正常。',
 3138:'测试期间显示基准测试信息行',
 3139:'测试期间在屏幕顶部显示一小行：场景、轮次、进度和剩余时间。',
 3141:' 轮)',3142:'基准测试选项',3143:'PZ Optimization 设置（任一次运行中与默认值不同的项）',3144:'游戏设置',3145:'模组',3146:'电脑',
 3151:'优化后',
 3152:'无数据',3157:'未选择场景',3171:'无法启动',3180:'分数',3183:'分数',3185:' 1 % 低值',
 3188:'两次运行均无',3189:'无记录',3190:'两次运行相同',
 3204:'平均 %s fps（+- %s，置信度 95 %%），1 %% 低值 %s，0.1 %% 低值 %s，p99 %s ms，卡顿 %s 次，分数 %s',
 3205:'帧时间分配：GPU %s %%，游戏线程 %s %%，渲染线程 %s %%，显示 %s %%',
 3206:'对比原版游戏：',3207:'对比上次运行：',3208:'对方电脑：',3209:' fps，1 % 低值 ',
 3215:'无发现。',3219:'帧时间（ms）',3221:'每轮 Fps',3222:'百分位对应的 ms',3223:'（最大 %.0f）',3224:'按 ms 划分的时间占比',
 3233:'上限 ',3235:'这不是有效的基准测试分享码。',3236:'分数 ',
 3244:'本次启动已关闭检查（Java 模组：关闭）：未读取任何模组。',3245:'本次启动已检查：',3246:'（.jar）已读取。 ',
 3247:' 已关闭，使模组与其作者测试过的代码一致。',3248:'没有关闭任何设置。',3249:'当前使用：',3250:'未修改任何内容',
 3251:'已测试',3252:'已列出',3253:' 项关闭',3254:'修改',
 3255:' - 有可用更新',3256:'正在更新…… ',3257:'正在更新……正在安装',3258:'重启以完成更新',3259:'更新失败',
 3260:'更新',3261:'有可用更新',3262:'正在更新…… 100 %',
 3263:'（本机的 Steam 创意工坊副本）',3264:' 已安装：游戏重启后加载',3265:'：更新失败',3266:'：检查更新失败',3268:'：已是最新',
 3270:'：正在检查是否有更新版本……',3271:'：本次启动未检查更新',
 3273:'打开更新说明和“立即更新”。在你按下之前不会安装任何内容；存档和设置保持不变。',
 3274:'每次启动时，游戏会询问是否存在适用于当前游戏版本的更新构建（GitHub 发布版、Steam 创意工坊副本）。有更新时，这张卡片和主菜单项会亮起。',
 3281:' 已启用',3282:'开启',3283:'有可用更新：',3284:'更新失败',3285:'检查失败',3286:'已是最新',3287:'正在检查更新',3288:'本次启动未检查',
 3289:'立即生效，无需重启。',3297:'模组兼容性：',
 3298:'优化',3299:'增强',3300:'性能分析',3301:'基准测试',3302:'模组兼容性检查',
 3303:'配置',3304:'场景、轮数、与原版的对比，以及本次运行的选项；“开始”按钮在此页。',
 3305:'历史结果',3306:'这台电脑上的每次运行及其分数、基线和结果文件夹。',
 3307:'对比',3308:'并排比较两次运行（默认为最新的两次，除非在“历史结果”中另选）：分数、PZ Optimization 设置、游戏设置、模组、电脑。',
 3309:'报告',3310:'某次运行的报告（默认为最新一次，除非在“历史结果”中打开了其他）：各场景分数、图表、发现和分享码。',
 3311:'基准测试',3312:'更新',3313:'模组兼容性检查',3314:'搜索：',
 3316:' 它的总开关、各个分类（各有自己的开关）以及其中的每一项设置，都在这里更改并立即保存。',
 3317:'用内置的自动播放场景测量这台电脑：步行、以 120 km/h 驾驶、路易斯维尔的尸潮。包括帧时间、卡顿、与原版的对比、历史结果和可分享的报告。',
 3318:'PZ Optimization 自带整个游戏类；Java 模组（ZombieBuddy 模组、-javaagent）会修改相同类的方法。检查会列出每个模组文件、它修改了什么，以及因此关闭了哪些设置。',
 3320:'隐藏演示片段',3321:'显示演示片段',3324:'显示的设置',3325:'页面列出哪些设置。 ',
 3326:' <LINE> <LINE> 搜索和问题排查始终显示所有匹配项；总开关在所有视图中都会显示。保持到游戏关闭为止。',
 3329:'在设置详情顶部并排播放一段原版游戏和一段开启该设置的短片。关闭可节省片段占用的内存（此画面打开时最多约 100 MB 显存；关闭画面后释放）。立即生效并被记住。',
 3331:'播放演示片段',3335:'应用',3337:'应用“',3338:'”？这会一次更改多项设置（立即保存）。',3339:'帮助',
 3340:'驾驶时卡顿、尸潮中帧率低、加载慢、输入延迟……选择你注意到的现象：为什么会发生，以及无论设置位于何处，哪些设置有帮助。',
 3342:'把所有与构建默认值不同的设置（优化、增强、性能分析，及其总开关和分类开关）以 key=value 文本复制到剪贴板，并保存到 Zomboid/pzopt/settings-export.ini。“导入设置”可读回这些设置，在此处或另一台电脑上都行。',
 3343:'导出',3345:'导入设置',
 3346:'用导出的文本设置每一项：把它粘贴到框中（先取剪贴板内容；剪贴板里没有设置时取 Zomboid/pzopt/settings-export.ini）。文本中未列出的设置恢复为构建默认值；由 pzopt.properties 或 -D 固定的设置保持不变。立即保存。',
 3347:'导入……',3348:'卸载 PZ Optimization',
 3349:' <LINE> <LINE> <RGB:1,0.85,0.45> 当前不可用：',3350:'卸载',
 3351:' <LINE> <LINE> <RGB:0.66,0.66,0.70> 配置键：',
 3352:' <LINE> <RGB:1,0.85,0.45> 由 ',3353:' 固定，以它为准：请在那里更改。',
 3354:' <LINE> <RGB:1,0.85,0.45> 已切换为',3355:'：游戏重启后生效。',
 3356:'总开关：关闭后，所有 ',
 3357:' 设置均与原版游戏一致，无论其自身选项如何（选项仍会保存，重新开启时生效）。',
 3358:'将 ',3359:' 的所有设置恢复为本机上的构建默认值，并打开其开关。立即保存。',
 3360:'重置',3361:'将 ',3362:' 的所有设置重置为构建默认值？',3363:' 已恢复默认值。',
 3367:' 项更多，见“',3368:'”视图',
 3371:'已显示',3372:'已隐藏',
 3373:'立即显示或隐藏性能浮层，效果与按 ',3374:' 相同：显示帧时间、利用率以及游戏线程正在做什么。',
 3375:' <LINE> <LINE> <RGB:1,0.85,0.45> 浮层的测量已关闭（“启用性能分析”／“为浮层测量帧”）：显示浮层会打开测量并保存该状态，这些设置也是如此。',
 3377:' <LINE> 下次启动：',3378:'    当前使用：',3379:'    默认值：',3380:' <LINE> 配置键：',
 3381:' <LINE> <RGB:1,0.85,0.45> 模组兼容性已将其关闭：',3382:'（以你在此处的选择为准）。',
 3384:'。  Java：',3385:'仅由 pzopt.Config 读取',
 3387:' <LINE> <RGB:0.66,0.66,0.70> 所在页面：',
 3388:'曲线',3389:'值',3390:'颜色',3391:'NVIDIA DLSS 文件',3392:'下载 DLSS 文件（NVIDIA 的库和 pzopt 适配层）？',
 3394:' 项更多（',3395:' 项设置属于 ',3396:'，在“',3397:'”视图中被隐藏。按 A 或“显示全部”切换到 ',
 3398:'），直到游戏关闭；视图在主页上设置。',3399:'显示全部',3400:'此处没有设置。',
 3403:'打开所在页面',3404:'请在搜索框中输入（手柄用 L3）。',3405:' 项更多：输入更多词语以缩小范围。',
 3406:'<RGB:1,0.6,0.5> 请至少选择一个场景。',3407:'<RGB:0.9,0.9,0.6> %d 轮，约 %d 分钟',
 3408:'我们自己的测试路线在专为基准测试新建的世界中运行；不会触碰你的存档。每一轮游戏都会重启，因此每一轮的起点相同：在报告出现之前请让游戏窗口保持在最前面。 <LINE> ',
 3410:'轮数',3411:'1 轮',3412:' 轮',3413:'轮间间隔',3414:'不冷却',3415:' 秒冷却',3416:'名称（可选）',3417:'开始基准测试',
 3418:'开始基准测试？这会保存你的游戏并退出当前会话；每一轮游戏都会重启，结束时显示报告。',
 3419:'开始基准测试？每一轮游戏都会重启，结束时显示报告。',
 3420:'历史结果',3421:'场景',3423:' <LINE> <LINE> <RGB:0.6,0.8,1> 测试内容：',3424:'选项',
 3426:'还没有结果：请先运行基准测试（配置页）。',3427:'  [基线]',3428:'未记录设置和模组（较早的运行）',
 3429:'分数 ',3430:'无场景结果',
 3432:' <LINE> <LINE> <RGB:0.9,0.9,0.6> 这是基线：“对比”会把其他运行与它并排放置。',
 3433:'打开',3434:'对比',3435:'清除基线',3436:'设为基线',3437:'显示结果文件夹',3438:'在文件管理器中打开结果文件夹？',
 3439:'需要两次运行：请运行两次基准测试（配置页），然后在这里或“历史结果”中对比。',
 3440:'<RGB:0.66,0.66,0.70> 基线：<RGB:1,1,1> <SPACE> ',
 3441:' <LINE> <RGB:0.66,0.66,0.70> 本次运行：<RGB:1,1,1> <SPACE> ',
 3442:'仅显示差异',
 3444:' <LINE> <LINE> <RGB:0.66,0.66,0.70> 基线：<RGB:1,1,1> ',
 3445:' <LINE> <RGB:0.66,0.66,0.70> 变化：<RGB:1,1,1> <SPACE> ',
 3446:' <LINE> <LINE> <RGB:1,0.85,0.35> 两次运行不一致。',
 3447:'还没有运行记录：请先运行基准测试（配置页）。',
 3448:'打开完整报告',3449:'在网页浏览器中打开完整报告？',3450:'已复制',3451:'复制分享码',3453:'对比分享码',3454:'再次运行',
 3455:'原版分数 ',3464:'帧率稳定性 ',3465:' %  （最慢一轮／最快一轮；97 % 及以上为稳定）',
 3466:' <LINE> <RGB:0.7,0.85,1> 游戏线程：',3467:'这次运行没有场景结果。',3470:'没有更新说明。',
 3472:'已安装的构建',3473:'可用版本',3475:'来源',3476:'Steam 创意工坊副本',3477:'GitHub 发布版',3478:'更新说明',
 3480:' 个 jar',3481:'重启游戏',3482:'现在重启游戏以使该选择生效？',3484:'选择',
 3485:'最高性能（默认）：检查并列出 Java 模组，但不关闭任何设置；模组绘制的窗口像游戏自己的窗口一样复用。最高兼容性：关闭 Java 模组所修改的设置，使模组与其作者测试过的代码一致；模组绘制的窗口按游戏原有频率重绘。你在选项页为这两项设置选择的值仍然优先。 <LINE> <LINE> <RGB:0.66,0.66,0.70> 下次启动：<RGB:1,1,1> <SPACE> ',
 3486:' <RGB:0.66,0.66,0.70>    正在运行：<RGB:1,1,1> <SPACE> ',3487:' 在本安装中固定。',
 3488:' <LINE> <RGB:1,0.85,0.45> 重启后生效。',3489:'本次启动的 Java 文件',
 3495:'   （按 A 或点击：更改）',3501:'重启以应用 ',3502:'立即重启',
 3510:' <LINE> <LINE> <RGB:0.66,0.66,0.70> 演示片段：',3512:'搜索（L3）',3513:'搜索设置（Ctrl+F）',
 3518:'粘贴导出的设置（未列出的设置恢复为默认值；立即保存）：',
 3520:' 下列设置将在游戏再次启动时生效；它们已经保存：',3521:'这些设置将在游戏再次启动时生效；它们已经保存：',
 3522:'重启以应用',3523:'稍后',3526:'无法在此保存多人游戏：请先退出到主菜单。',
 3528:'这是测试运行的世界：它会在运行需要时重启。',
 3529:'现在重启游戏？',3530:'将',3531:'将',3532:'在游戏再次启动时生效。',
 3537:'粘贴基准测试分享码（PZOB1:...）',
 3546:'关闭帮助',3547:'立即重启',3548:'选择',3549:'打开',3550:'上一级',3551:'移动',3552:'详情',3553:'下一个值',
 3554:'切换',3555:'返回',3556:'更改',3557:'选择颜色',3558:'列表',3559:'分区',3560:'页面',3561:'滚动',3562:'侧栏',3563:'重启(',
 3564:'方向键、左摇杆',3565:'移动（按住摇杆会重复）',3566:'打开、切换、按下',3567:'返回上一级：详情、列表、侧栏、关闭',
 3569:'该行的第二个操作（默认、对比、仅显示差异、复制分享码……）',
 3571:'该行的主要操作（应用预设、开始基准测试、打开、立即更新……），会重启、安装或一次更改多项设置时会先询问',
 3573:'侧栏的上一个／下一个分区',3575:'在列表或文本中向上／向下翻一页',3576:'右摇杆',3577:'滚动详情文字',
 3578:'视图键（Back）',3579:'在侧栏和页面之间切换焦点',3580:'菜单键（Start）',3581:'关闭菜单（每项更改都会即时保存）',
 3583:'搜索所有设置（屏幕键盘）',3585:'本帮助',3586:'手柄',
 3603:'正在检查是否存在适用于当前游戏版本的更新构建。',
 3604:'这已是适用于当前游戏版本的最新 PZ Optimization 构建。无需安装。',
 3605:'<RGB:1,0.6,0.6> 检查更新失败：',3606:' <RGB:1,1,1> <LINE> <LINE> 游戏会在下次启动时再次检查。',
 3607:'本次启动未检查更新：设置（PZ Optimization 选项卡）中的“在主菜单提供新版本更新”已关闭。',
 3608:'本次启动未执行更新检查。',3609:'打开创意工坊页面',3610:'打开发布页面',3611:'立即更新',
 3612:'现在安装更新？已更改的文件会被替换；完成后游戏会询问是否重启。',
 3613:'这份副本不是通过 install.sh / install.ps1 安装的（游戏文件夹中没有 pzopt-installed.txt），因此无法替换自己的文件。 ',
 3614:'在网页浏览器中打开该页面？',3615:'正在下载已更改的文件…… ',3617:'现在重启游戏以加载更新？',
 3619:' 失败；如果文件替换失败，请再次运行安装程序（install.sh / install.ps1，先使用 --uninstall）。',
 3637:'HDR 输出开关',3638:'逐像素光照和体素光照开关',3639:'反射、车窗玻璃和镜子开关',
 3640:' 已启用（分类开关）',3641:'关闭 = ',
 3642:' 中的一切都关闭，与原版游戏相同，无论下面的设置如何（它们会保留，重新开启时生效）。开启 = 下面的设置生效，前提是增强总开关也已开启。立即生效',
 3643:' 在下次启动后生效。',3644:'关闭 = ',
 3645:' 中的每项优化从下次启动起走原版游戏的代码路径，无论下面的设置如何（它们会保留，重新开启时生效）。开启 = 下面的设置生效。其他分类共享的工作线程数、崩溃保护、模组兼容性和更新保持原来的设置。',
 3646:'尸潮进入视野时，一秒内会有几百只僵尸换上它们的 3D 模型，每只都要先在渲染线程上生成服装贴图，一帧里最多约 90 只（10 毫秒）。开启后，这些贴图会分摊到之后的几帧，距离最近的僵尸优先，且不超过下面的预算；仍在等待的僵尸暂时不绘制（与游戏在贴图未就绪时的做法相同），最多等待四分之一秒（必要时每帧生成更多贴图）。已经带着服装绘制过的僵尸（被击中、帽子掉落、被杀死、被拖拽）永远不用等待。若开启“僵尸细节随帧率上限调整”，等待中的僵尸会改为显示该选项的平面精灵，其模型在上面淡入。自 2026-10-15 起默认开启（它只改变你在片刻内看到的画面：尸潮中的新僵尸会晚几帧出现）。',
 3647:'一次设置下面两项设置（也可在主菜单：PZ OPTIMIZATION > 模组兼容性检查）。性能优先（默认）：检查并列出 Java 模组，但不关闭任何设置；模组绘制的窗口像游戏自己的窗口一样复用。兼容优先：关闭 Java 模组所修改的设置，使模组与其作者测试过的代码一致；模组绘制的窗口按游戏原有频率重绘。你在下面为这两项设置选择的值仍然优先。下次启动生效。',
 3648:'PZ Optimization 自带整个游戏类；Java 模组（ZombieBuddy 模组，或 PZMulticore 之类的 -javaagent）会修改相同类的方法。启动时会读取各模组的 jar：如果某个 jar 修改了我们改过的方法，位于该方法中的设置会被关闭，使模组与其作者测试过的代码一致。与我们一起测试过的模组保留全部设置。你在此选项卡上的选择仍然优先。报告 = 只列出它们（Zomboid/pzopt/mod-compat.txt、控制台以及主菜单的 PZ OPTIMIZATION > 模组兼容性检查）；关闭 = 不检查。默认跟随“模组”设置：性能优先（报告）或兼容优先（自动）。下次启动生效。',
 3649:'每次启动时，主菜单会向 GitHub 发布版查询一次（向 api.github.com 发出一次请求），看是否存在适用于当前游戏版本的更新构建。有更新时，主菜单的 PZ OPTIMIZATION 项会在下方显示“有可用更新”，其界面中的“更新”条目也一样：它的对话框会下载 zip、替换已安装的文件，并询问是否重启，以便下次启动加载更新。未经点击不会下载任何内容。下次启动生效。',
 3652:'光束：打开的门会遮挡光线',
 3653:'打开的门会挡在门洞的光线里：光束及其在地板上的日照光斑会失去被门遮住的部分，玻璃门则让一部分光线透过。',
 3655:'光束：门的摆动时间（ms）',3656:'立即',
 3657:'门打开时，光线会在这段时间内随门缝变宽而扫入，门关上时同样地被切断（0：光线随门同时出现和消失）。',
 3659:'光束：光束中的人影',
 3660:'站在光束中的玩家、其他人和僵尸会把自己的影子投射到被照亮的灰尘和地板上的日照光斑上。',
 3662:'光束：门扬起的灰尘（%）',
 3663:'开门会扬起光束中的灰尘：更浓的旋涡随气流飘入，并在几秒内落定。',
 3665:'光束：夜间溢出的灯光',
 3666:'夜间，亮着灯的房间的光线会穿过敞开的门窗溢入雾和雨中，形状由开口决定。',
 3668:'光束：溢出亮度（%）',3669:'从亮灯房间溢出的光线有多亮。',
 3671:'光束：日照地板反弹的光线（%）',
 3672:'光束投在地板上的日照光斑，会把一点光线反弹到周围的墙壁和家具上。与游戏自己的房间光照相比很不明显，所以默认关闭。',
 3674:'光束：门廊屋檐下的阳光',
 3675:'关闭（默认）：门廊屋顶或上层楼板下的窗户或门洞不会让光线进入。开启：阳光会按屋檐边缘的高度从屋檐下照入，因此低矮的清晨或傍晚太阳能照进门廊下，而高高的正午太阳不能。下次启动生效。',
 3676:'体素光照（需要逐像素光照）',
 3677:'街灯、屋内灯和房间灯光会穿过世界的墙壁、窗户、门洞、围栏、地板和树冠进行追踪：它们会投下真实的阴影（围栏、楼梯、建筑转角），光线会通过窗户进入房间，朝向灯的墙面会接收更多光线，天空光会从窗户和门洞照亮房间，而不是一律把室内变暗。每个区块画面都有自己的光照层，只在光源或建筑变化时重新计算，所以静止场景不会增加任何开销。需要支持 OpenGL 4.3 的显卡（不支持 macOS）。下次启动生效。',
 3679:'体素光照：手电筒阴影',
 3680:'你携带的手电筒同样会投下墙壁、围栏、地板和树冠的阴影（只在手电筒移动时重新追踪）。',
 3682:'体素光照：室内日光',
 3683:'泛光（flood）',3684:'级联（cascades）',3685:'锥形（cones）',
 3686:'天空光如何照进房间。泛光（Flood）：从开阔的天空经窗户和门洞扩散（开销最低）。级联（Cascades）：从每个方格向天空发射光线，并在相邻方格间共享（窗外天空的光来自窗户朝向的方向；建筑变化时约 1 毫秒）。锥形（Cones）：同样的做法，但每条光线都单独追踪（建筑变化时约 2 毫秒）。',
 3688:'体素光照：反弹光',
 3689:'被照亮的地板和墙壁会稍微照亮周围：灯下的光池会填满四周，亮着的窗户会把暖光溢到室外。',
 3690:'凌晨 01:00 的停车场，街灯和房间灯亮着，镜头向东平移：原版与体素光照对比（灯光和房间灯光会穿过墙壁、窗户和围栏被追踪）',
 3691:'下午 15:00 的 Riverside 消防站，缩放 1：阳光随着车库门的开合从门中照入',
 3692:'下午 17:00 的商店门口，缩放 1，玩家刚好在门内：门相关设置关闭与开启对比（光线跟随门的摆动，打开的门挡住它那一份光，玩家的影子落在光束中，灰尘被扬起）',
 3693:'晚上 23:00 浓雾中的罗斯伍德房屋，灯亮着，缩放 1：房间的灯光从窗户和正在打开的门溢入雾中',
 3694:'体素光照开启',3695:'光束关闭',3696:'光束开启',3697:'门设置关闭',3698:'门设置开启',3699:'溢光关闭',3700:'溢光开启',
 3701:'。相同的存档、路线和时间，帧已对齐；没有计数器。',
 3705:'光照 ',3707:'界面 ',3708:'纹理压缩 ',3709:'（下次启动）',3710:'垂直同步 ',3711:'帧率上限 ',
 3713:'打开“优化”总开关及其所有分类开关，并把每项优化设置恢复为本机上的构建默认值。“增强”和“性能分析”不变。 ',
 3714:'关闭“优化”总开关：游戏在所有地方运行原版代码，就像没有安装这些覆盖一样。设置会保留，待你重新开启时使用；性能分析和性能浮层不受影响。 ',
 3715:' 已更改：每项优化都处于构建默认值。',3716:'优化已关闭：下次启动运行的是原版游戏代码。',3717:'优化原本就是关闭的。',
 3718:'；显示选项：',3720:'。已保存；优化将在下次启动时生效。',
 3721:' 由 pzopt.properties 或 -D 固定，保持原样：',3722:' 不是 true／false 值，已设为默认值：',
 3723:' 不是此版本的设置，已忽略：',3724:'没有移除任何内容：',
}
# sources whose reviewed reason differs from the generic visible text
PZO_REASON={2985:OPTION,3283:OPTION,3282:OPTION,3683:CHOICE,3684:CHOICE,3685:CHOICE}

def slots(text):
    text=text.replace('%%','')
    return collections.Counter(re.findall(r'%(?:[0-9]+\$)?[-+0]*[0-9]*(?:\.[0-9]+)?[sdfi]|<[A-Z0-9]+(?::[0-9.,]+)?>|\x01|\d+(?:[.,]\d+)*',text))

def pzo(manifest):
    target=manifest['targets']['PZ_Optimization'];old=read(ROOT/target['reviewFile'])
    folder=ROOT/'translation_reviews/pzopt-20261019-zh-CN';previous=ROOT/target['reviewDirectory']
    assert previous.name=='pzopt-20261016-zh-CN'
    known={r['source']:r for r in old['records']};rows=[];fresh=[]
    source=read(folder/'source.json')
    used=set()
    for r in source:
        prev=known.get(r['source'])
        if prev:translation,reason=prev['translation'],prev['reason']
        elif r['id'] in PZO_ID:
            translation=PZO_ID[r['id']];reason=PZO_REASON.get(r['id'],VISIBLE);used.add(r['id']);fresh.append(r)
        elif r['source'].startswith('pzopt.') or re.fullmatch(r'[a-z][A-Za-z0-9]*',r['source']):
            translation,reason=None,TECH_KEY;fresh.append(r)
        else:
            translation,reason=None,TECH_LOG;fresh.append(r)
        rows.append({k:v for k,v in dict(r,translation=translation,reason=reason,status='reviewed').items() if k not in ('known','previous_translation')})
    assert used==set(PZO_ID),sorted(set(PZO_ID)-used)
    bad=[]
    for r in rows:
        if r['id'] in PZO_ID and not slots(r['source'])==slots(r['translation']):
            bad.append((r['id'],r['source'][:50],dict(slots(r['source'])-slots(r['translation'])),dict(slots(r['translation'])-slots(r['source']))))
    assert not bad,'\n'.join(map(str,bad))
    removed=read(folder/'removed-source.json')
    dump(folder/'records-reviewed.json',rows)
    for name in ['overlay-reviewed.json','dynamic-reviewed.json']:shutil.copyfile(previous/name,folder/name)
    dump(folder/'cleanup.json',{'removed_records':removed,'retired_records':[],'removed_overlay':[],'retired_overlay':[]})
    target.update(upstreamVersion=read(folder/'inventory.json')['version'],reviewDirectory=rel(folder),reviewFile='translation_reviews/pzopt-20261019.json')
    target['sourceStatistics']=dict(luaLiterals=len(rows),luaDisplay=sum(r['translation'] is not None for r in rows),
        luaTechnical=sum(r['translation'] is None for r in rows),overlayMappings=len(old['overlay']),dynamicTemplates=len(old['dynamic']))
    dump(ROOT/'mod_manifest.json',manifest)
    from build_pzopt import prepare
    ui,_=prepare();update_keys(target,{'UI':ui});dump(ROOT/'tests/test_data/pzopt_en_keys.json',sorted(ui))
    print('PZO',len(rows),'literals; display',target['sourceStatistics']['luaDisplay'],'new display',len(used),'UI keys',len(ui))

# ---------------------------------------------------------------- Project Viewpoint QOL
from apply_upstream_20261013 import options_of,SHOWN
from apply_upstream_20261016 import literals
from prepare_pzopt import TOKEN,decode
QOL_ZH={
 'Item Action Key':'物品操作键',
 'One key for all item actions on the highlighted item: equip, read, eat/drink, first aid, ammo. The action follows what you are looking at; split them individually in Mod Options.':
  '用同一个按键对高亮物品执行所有物品操作：装备、阅读、吃喝、急救、弹药。具体操作取决于你正在看的物品；可在模组选项中逐项拆开设置。',
}
QOL_STALE=['Apply first aid. Shares the Item Action key (G) by default; rebind to split.','Consume the highlighted item.',
           'Equip the highlighted container item.','Read the highlighted literature.',
           'Unpack ammo or load magazines. Shares the Item Action key (G) by default; rebind to split.']
QOL_TECH='设置键、物品类型、技术值或诊断日志，保持原样。'

def qol(manifest):
    target=manifest['targets']['ProjectViewpointQOL'];old=(ROOT/target['reviewFile']).parent;new=ROOT/'translation_reviews/viewpoint-qol-20261019'
    assert old.name=='viewpoint-qol-20261016'
    rows=read(old/'records-reviewed.json');ui=read(ROOT/target['sourceDir']/'UI.json');native=read(old/'native-reviewed.json')
    scan=literals(SNAP/'3811256204'/'mods/ProjectViewpointQOL');was=literals(PREV/'3811256204'/'mods/ProjectViewpointQOL')
    before={r['source'] for r in rows}
    fresh=sorted(set(scan)-set(was));assert set(was)-set(scan)==set(QOL_STALE),set(was)-set(scan)
    assert len(fresh)==5 and not set(fresh)&before,fresh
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
        row=dict(id=nextid,source=s,locations=loc,translation=zh,status='reviewed',reason=SHOWN if zh else QOL_TECH,native=False)
        if zh:
            name='UI_LaoYu_QOL_'+f'{nextid:04d}';ui[name]=zh
            if s in table:row['native']=True;native[s]=name
        rows.append(row);nextid+=1
    assert set(QOL_ZH)<={r['source'] for r in rows}
    dump(new/'records-reviewed.json',rows);dump(new/'native-reviewed.json',native)
    options=options_of(opt,'TickBox|KeyBind|Slider')
    titles=[decode(m.group(1)) for m in re.finditer(r'page:addTitle\(("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')\)',opt)]
    prev=read(old/'options-reviewed.json')
    assert titles==prev['titles'] and sorted(o['id'] for o in options)==sorted(o['id'] for o in prev['options'])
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
    target.update(reviewFile=rel(new/'records-reviewed.json'),upstreamVersion='workshop-20261019')
    print('QOL options',len(options),'UI keys',len(ui),'native',len(native),'rows',len(rows))

from apply_upstream_20261019_iface import interface
from apply_upstream_20261019_weather import weather

def finish(manifest):
    assert manifest['mod']['modversion']=='1.17.0'
    manifest['upstreamAudit']={'date':'2026-10-19','snapshot':'build/workshop-snapshot-1.17.0','report':'reports/upstream-20261019/inventory.json',
                               'baselineBackup':'backups/before-1.17.0-upstream-20261019/project.zip'}
    print('manifest keeps 1.17.0')

def main():
    for step in sys.argv[1:]:
        manifest=read(ROOT/'mod_manifest.json');globals()[step](manifest);dump(ROOT/'mod_manifest.json',manifest)

if __name__=='__main__':main()

> 历史记录：此内容已在 1.6.2 完整拆分至“老余汉化JAVA版”。普通版现已移除 Java 补丁与 Viewpoint 汉化。

# 1.6.1 — Project Viewpoint 补充汉化

2026-09-30。目标：[Project Viewpoint](https://steamcommunity.com/sharedfiles/filedetails/?id=3809306528)，Mod ID `Viewpoint`，已下载版本 0.1.3；目标模组要求游戏 42.21 与 ZombieBuddy 2.3.0 以上。

新增 483 个生产键（472 条 Java 显示映射、2 条帧率设置文字、1 个模组选项标题及 8 个名称/说明字段），整包 4833 键。

补充 Delete 打开的独立设置窗口：图形预设、着色器包、四个内置着色器包的选项与提示、鼠标与视角、地面与远景、内存与纹理过滤、拾取菜单、游戏修正及调试。包含预览统计、录制状态、传送与尸群状态、性能叠加显示。

游戏设置新增的“菜单帧率”“与游戏内相同”已翻译；“模组选项”中的拾取菜单开关、拾取/执行、全部拾取、打开拾取窗口等按键名称和说明已翻译。

Java 文本在 Viewpoint 的 ImGui/TextManager 显示与测量调用处翻译，原模组文件不变。保留设置键、持久化值、下拉选项顺序和数字；可译控件在中英文下共用由原文派生的隐藏标识，语言切换时控件 ID 保持稳定。仅在简体中文下显示译文；切回英文恢复原文。独立窗口合并随包附带的 Noto Sans SC 字体，性能显示采用游戏已有中文字体。

启用原模组和老余自用汉化后，完全退出并重新启动游戏。若 ZombieBuddy 弹出新的 Java 模组审批，包名为 `laoyu.viewpoint`，文件为 `LaoYuViewpointCN.jar`；该补丁按 ZombieBuddy 正常流程加载，不启用预加载、不改写审批规则。未安装 ZombieBuddy 时，原有 Lua/JSON 汉化仍可使用。未另行安装本地副本，也未修改 Viewpoint 订阅文件。

来源与审阅：`translation_reviews/viewpoint-0.1.3.json`；译文：`translation_sources/Viewpoint/UI.json`。运行 `build.py --live-target Viewpoint` 会一起构建 Java 补丁和标准翻译。Java 构建需要 JDK、fontTools、本机 ASM 9.9 以及 Noto Sans SC TrueType 字体；可在 `tools/build_viewpoint.py` 中用参数指定依赖路径。

验证包含原生翻译解析、实际 Viewpoint 类的 JVM 校验、ImGui 原生字体图集、占位符、四个内置着色器包元数据、菜单内部标识、原始选项值、语言切换和 Lua 帧率菜单行为。上传暂存目录与源码产物同步。尚未逐页实机遍历游戏画面，未发布 Steam。

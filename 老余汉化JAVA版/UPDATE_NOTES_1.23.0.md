# 老余汉化JAVA版 1.23.0

```text
[h1]1.23.0 更新说明[/h1]
[list]
[*]适配 Project Viewpoint 0.1.7 正式版（此前为 0.1.7-rc4 测试版的预汉化）：新增“门只能开关时隐藏其菜单”“物品栏按键打开原版界面”“拾取菜单大小与水平／垂直偏移”“游戏界面分步之间更新”等设置，以及重写后的垃圾物品、鼠标操作、强调色与面板不透明度说明。
[*]0.1.7 正式版自带 54 个物品栏屏幕与手柄提示的语言键，现已提供对应简体中文。
[*]跟进 Immersive Driving：新增“道路振动”设置组（启用、振动强度、起振速度）。
[*]跟进 Project Viewpoint Parkour：新增自带跳跃与射击游戏式地面移动的沙盒选项（普通跳跃高度、跑酷跳跃高度、地面移动、地面加速度、地面摩擦、空中控制、最高速度），并更新“跳跃／向上攀爬／蹬墙跳”按键的名称与说明。
[*]核对 Project Viewpoint QOL、Controller Support、Right Click Fix、Source Movement、Tile Fix 的最新上游版本，没有新增玩家可见文字。
[/list]
更新后请完全退出并重新启动游戏。
```

## 其他说明

- 版本号由1.22.1升为1.23.0（1.22.2未发布，其内容并入本版）。1.22.1的内容见`UPDATE_NOTES_1.22.1.md`。
- 整包7471个语言键（上一版7374个）：Viewpoint 21条显示文字与54个原生键，Parkour 沙盒15个，Immersive Driving 7个。
- 创意工坊上游同步：本次冻结了 `build/workshop-snapshot-1.23.0`，与上一版快照的差异见 `reports/upstream-20261116b`。Viewpoint 正式版升到 0.1.7，旧的 Options 与 PadDialog 脚本已被上游移除（原译文保留）；QOL 与 Controller Support 的改动只涉及日志和版本检测（现支持 Viewpoint 0.1.6.2／0.1.7）。
- 测试版 rc4 与 0.1.6.2 仍保持兼容。
- 未发布创意工坊，未进行实机页面截图复核。

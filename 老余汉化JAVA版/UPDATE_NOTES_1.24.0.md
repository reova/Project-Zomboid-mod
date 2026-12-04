# 老余汉化JAVA版 1.24.0

```text
[h1]1.24.0 更新说明[/h1]
[list]
[*]补齐 Project Viewpoint 0.1.7 内置光影包的设置文字：新增的“阴郁”（Somber）光影包（墨线、卡通着色、暗处视觉、色温、暗角、胶片颗粒等），以及默认、光影库、鲜明三个光影包改写后的说明（接触阴影、环境光遮蔽、室内光束、积雪、抗锯齿、昼夜跟随等距视角时间等）。
[*]跟进 Project Viewpoint QOL 与 Controller Support：物品动作、急救、弹药等快捷键的默认键改为 N，相关设置说明同步更新。
[*]跟进 DeadWorks Vehicle Framework 1.0.5：新增“车顶上方被挡住”的提示。
[*]跟进 Viewpoint Rolling Hills 0.2.35：设置页移到 Viewpoint 附加模组下的“Northwake Interactive/起伏丘陵”。
[*]核对 Nomad RV 0.9.3、Dale RV 0.2.3，没有新增玩家可见文字。
[/list]
更新后请完全退出并重新启动游戏。
```

## 其他说明

- 版本号由1.23.0升为1.24.0。1.23.0的内容见`UPDATE_NOTES_1.23.0.md`。
- 整包7542个语言键（上一版7471个）：Viewpoint 内置光影包66条；DeadWorks 新增1个原生键；QOL 系列8句说明按新版原文更新；Legacy 0.1.6 仍是旧措辞，为其单独保留3处旧译文（新增4个键）。
- 创意工坊上游同步：本次冻结了 `build/workshop-snapshot-1.24.0`，与上一版快照的差异见 `reports/upstream-20261128`。
- 测试调整：Viewpoint 0.1.7 的加载回归每次约100秒，并会写同一个临时字体文件，两个 ZombieBuddy 版本改为依次运行；rc4 预览测试改为检查 rc4 自己的类；性能对照按 0.1.7 重测（`reports/performance-20261128`）。
- 3D RVs 条目已不再附带旧版 GridRV、GridRV Host 与 Dale's Chieftain RV（原译文保留）；QOL 条目已不再附带 Legacy 0.1.6 子模组（原译文保留）。回归测试所需的这些旧文件从上一版快照沿用。
- Rolling Hills 自己的附加模组子菜单（含“Back to Add-ons”按钮）由该模组直接绘制，不经过本汉化的显示层，可能仍显示英文。
- 未发布创意工坊，未进行实机页面截图复核。

# GoM 刷新率扩展（新版主体） / GoM Spawn Rate Extension (New GoM)

面向 2026-08-20 后新版 Guns of Marz 的兼容分支。该分支现已并入原 `GoMSpawnRates` Workshop 条目，不再作为独立工坊项目发布。

- Mod ID：`GoMSpawnRatesGunsOfMarz`
- 前置 Mod ID：`GunsOfMarz`
- 版本：`2.0.0`
- Project Zomboid：Build 42.16+
- 沙盒倍率：48 项，范围 `0–10`，默认 `1`

旧版 `GoMSpawnRates` 仍服务于旧主体 `MarzGuns`。两个扩展不要同时启用；本分支已在 `mod.info` 中声明与旧扩展、旧主体不兼容。

## 新版适配内容

新版 GoM 不再把大多数枪械和配件直接写入战利品表，而是先放入 Spawner 占位物，再在物品创建时从候选表解析。本扩展 2.0 同时处理以下路径：

1. 容器、车辆、背包中的 GoM 世界 Spawner 权重；
2. 混合 Spawner 内的实际枪械/配件候选；
3. Spawner 随枪附赠的弹匣和弹药数量；
4. `AttachmentPointsTable` 中的可选随枪附件概率；
5. 新版默认开启的原版武器、弹药和附件替换。

新增分类已覆盖 Remington 700、Model 70、Mini-14、Camp Carbine、TOZ-34、VP70M、三种 Mini-14 弹匣、Model 70/Remington 700 枪带和原版替换涉及的单发弹药。枪带增加独立倍率。

新版主体已把四种特殊 5.56 弹改为仅制作，并停止刷新爆炸物、M203、维修包和快速装弹器，因此 2.0 不再显示这些没有实际刷新入口的旧倍率。

## 倍率语义

- `1`：严格走 GoM 原函数，保持主体原行为（默认）。
- `0`：禁止该类别的新常规战利品；Spawner 附赠物和原版替换也会被阻止。
- `0–1`：按比例降低刷新或替换概率。
- `>1`：提高世界 Spawner 权重，并提高混合候选权重；附赠物按期望数量增加。
- 原版替换是一件原版物品换一件 GoM 物品，因此主替换最多仍为一换一。倍率大于 1 时不会凭空复制主物品，只会让该类别在混合替换池中更常被选中。

同一 Spawner 的枪械和附赠弹药是一个组合：提高枪械倍率会让这个组合出现得更多，再叠加弹药倍率后，附赠弹药数量会进一步变化。

## 作用边界

- 只影响完整重启后新生成或补充的容器、车辆和背包战利品。
- 不会追溯删除已经生成、已经保存或玩家持有的物品。
- GoM 的僵尸背景主武器选择与附赠物继续走主体原回调，不修改 `AttachedWeaponDefinitions` 或 `ComputeSpawnerItem`。但 GoM 的普通武器和僵尸武器共用全局可选附件表，因此“随枪附件/弹匣”倍率也会作用于僵尸枪上的可选附件。
- 多人游戏由服务器沙盒设置决定；修改后完整重启服务器，并在未探索区域或补充后的容器验证。

## 安装与发布目录

本目录是新版分支的开发源。分支验证可运行：

```powershell
.\build-gom-spawn-rates.ps1 -SkipInstall -SkipWorkshop
```

正式安装、合并和 Workshop 发布必须运行 `..\GoMSpawnRates\build-gom-spawn-rates.ps1`。它会把本分支安装到 `C:\Users\<用户名>\Zomboid\mods\GoMSpawnRatesGunsOfMarz`，并合并进原上传目录 `C:\Users\<用户名>\Zomboid\Workshop\GoMSpawnRates`（Workshop ID `3782515299`）。直接运行本分支脚本时已禁止独立 Workshop 输出。

## 构建验证

完整双分支构建请在原项目目录运行：

```powershell
..\GoMSpawnRates\build-gom-spawn-rates.ps1
```

聚合构建会先调用本分支检查双层 `mod.info`、48 项沙盒设置、中英文翻译键、新版 GoM 候选分类覆盖、公开 API、游戏同款 Kahlua 语法和行为测试，再验证旧分支并生成统一发布包。

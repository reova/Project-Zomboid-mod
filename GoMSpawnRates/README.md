# GoM 刷新率扩展 / GoM Spawn Rate Extension

本项目在同一个 Steam Workshop 条目中提供 Guns of Marz 新旧主体的两个可选分支。

| GoM 主体 | 启用的刷新分支 | PZ Mod ID | 沙盒倍率 |
|---|---|---|---:|
| 新版/当前版 | GoM 刷新率扩展（新版主体） | `GoMSpawnRatesGunsOfMarz` | 48 |
| 旧版 | GoM 刷新率扩展 | `GoMSpawnRates` | 55 |

新版主体 ID 是 `GunsOfMarz`，旧版主体 ID 是 `MarzGuns`。两套主体与两套刷新分支均互斥，只启用对应的一组。

## 倍率语义

- 范围 `0–10`，默认 `1`。
- `0` 禁止该类别之后生成的常规战利品。
- `1` 保持所选 GoM 主体的原始行为。
- `0–1` 降低相对刷新率，`>1` 提高相对刷新率。
- 只影响完整重启后新生成或补充的容器、车辆与背包战利品，不追溯修改已生成物品。

## 新版分支

`GoMSpawnRatesGunsOfMarz` 适配新版世界 Spawner、混合候选、随枪弹匣/弹药、可选随枪附件，以及默认开启的原版武器、弹药和附件替换。覆盖新版新增枪械、Mini-14 弹匣和枪带；僵尸主武器选择仍使用 GoM 原回调。

## 旧版分支

`GoMSpawnRates` 适配旧版 `MarzGuns` 的 Procedural、Vehicle、Suburbs、BagsAndContainers 直接分布项，并缩放随枪可选附件与弹匣概率。

## 发布结构

唯一 Workshop 上传目录：

`C:\Users\<用户名>\Zomboid\Workshop\GoMSpawnRates`

该目录保留原 Workshop ID `3782515299`，结构如下：

```text
GoMSpawnRates/
├─ workshop.txt
├─ preview.png
└─ Contents/mods/
   ├─ GoMSpawnRates/
   └─ GoMSpawnRatesGunsOfMarz/
```

本地测试安装仍使用两个独立 Mod 目录：

- `C:\Users\<用户名>\Zomboid\mods\GoMSpawnRates`
- `C:\Users\<用户名>\Zomboid\mods\GoMSpawnRatesGunsOfMarz`

## 构建与验证

在本目录运行：

```powershell
.\build-gom-spawn-rates.ps1
```

构建器会分别运行旧版和新版的分类覆盖、Kahlua 语法与行为测试，然后生成双分支发布包，同步两个本地安装目录与唯一 Workshop 上传目录，并复核 Mod ID、依赖、互斥声明、发布 ID、描述长度、封面和逐文件 SHA-256。

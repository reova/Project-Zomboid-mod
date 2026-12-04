# 老余自用汉化 1.3.4 更新说明（对比 1.2.3）

## 更新概览

| 项目 | 1.2.3 | 1.3.4 | 增量 |
|---|---:|---:|---:|
| 支持目标 | 24 | 37 | +13 |
| 标准翻译文本 | 513 | 1552 | +1039 |
| 模组选项私有文本 | 44 | 115 | +71 |
| 生产文本总数 | 557 | 1667 | +1110 |
| 自定义人物装备槽位 | — | 56 | +56 |

## 主要更新内容

### 新增及扩充模组汉化

- 完整扩充 PZLinux 的沙盒设置与游戏内新增文本。
- 新增 Whose Key Is This? 的沙盒设置、模组设置及游戏内文本汉化。
- 补齐 Ammo Maker Options、Ammo Maker Loot 两个沙盒设置菜单名及相关文本。
- 新增 PZ Pulse 的模组设置、选项、说明、本地网页状态仪表板，以及复制仪表板地址后的提示弹窗汉化。
- 新增 Map Improvements、TooltipLib、Seed Season Indicator、Gunpart Tooltip、Modern Status 等模组的设置页面汉化。

### 自定义人物界面

补齐 56 个装备槽位名称，覆盖 Pack Mule、Nik's Random Clothing、Armor Makes Sense、Bladesmith System、Invisible/Dark Weapon Slings、Better Belts B42、Brita's Armor Pack 与 TABAS，解决自定义人物界面直接显示 `UI_ClothingType_...` 键名的问题。

### 模组选项与硬编码界面

- 当前包含 44 条“选项 → 模组选项”左侧标题映射、34 组选项字段、7 组标题/说明行和 9 组下拉值映射。
- 补齐 Cyes Push Doors、TooltipLib、More Car Features（含仅调试页面）、Gunworks、Gunpart Tooltip、Item Details、Modern Status、Pain Sense、Exercise With Gear Again、Seed Season Indicator 与 Moodles In Lua 等设置页的英文残留。
- Moodles In Lua 已覆盖纹理包设置页的标题、边框纹理包、心情图标纹理包、默认选项和说明文本。

### 兼容性与稳定性

- 继续遵守“统一模组汉化和栀子汉化已翻译内容不重复汉化”的原则；补丁只处理未覆盖或仍显示英文的文本。
- 运行时补丁仅在简体中文环境生效，并按目标内部 ID 与原始英文精确匹配。
- 修复部分目标自带中文文件仍残留英文、模组选项运行时加载顺序及语言恢复问题。

## 版本演进

- **1.3.0**：完成 PZLinux、Whose Key Is This?、Ammo Maker 与 PZ Pulse 的主要汉化；支持目标增至 26 个，生产文本增至 1517 条。
- **1.3.1**：新增 45 个自定义人物装备槽位；支持目标增至 30 个，生产文本增至 1562 条。
- **1.3.2**：集中补齐地图改进、工具提示库、推门、播种季节提示、更多车辆功能、枪械工坊、物品详情、现代状态栏、痛觉感知、穿戴装备锻炼等模组选项；生产文本增至 1648 条。
- **1.3.3**：新增 Better Belts B42、Brita's Armor Pack 与 TABAS 的 11 个装备槽位；生产文本增至 1659 条。
- **1.3.4**：完整补齐 Moodles In Lua 的纹理包设置页面；生产文本增至 1667 条。

更新后建议完全退出并重新启动一次游戏，以刷新模组选项与界面文本缓存。

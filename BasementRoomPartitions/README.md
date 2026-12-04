# 地下室隔墙自动分房补丁

独立增强补丁，适用于 APAROSA 的 Basement Building（工坊 `3806513504`，Mod ID `aparosa_BasementDig`，本机验证接口版本 1.6.0）。不修改原模组文件。

## 功能

- 地下室内部用原版或建筑工艺模组修建完整隔墙后，自动划分独立的游戏房间。
- 门框、窗框作为房间边界；开关门窗不会把两个房间反复合并。
- 拆掉隔墙并打通通路后合并房间，未封闭的隔墙不会凭空分房。
- 保留地下室范围、楼层、扩建记录及电网/无电网属性；灯光开关归属各自房间。
- 重建的地下室房间初始僵尸数设为零，不清除已经存在或自行走进来的僵尸。
- 联机由服务器计算划分，单独同步并保存；客户端使用服务器划分。

## 安装

游戏内必需依赖为 `aparosa_BasementDig`（原地下室模组）和 `ZombieBuddy`。ZombieBuddy 选择 2.3.4 / 2.x 或 3.0.0 / 3.x 中的一个版本，并安装对应运行时。`42/mod.info` 与 `common/mod.info` 均声明了这两个依赖；建筑工艺为可选模组。

1. 压缩包为创意工坊暂存结构，将其中的 `BasementRoomPartitions` 文件夹放进 `%USERPROFILE%\Zomboid\Workshop`。本机已移动到该位置。
2. 启用原地下室模组、ZombieBuddy 和「地下室隔墙自动分房补丁 / Basement Auto Room Divider」。ZombieBuddy 须已安装运行时。
3. 完全退出游戏后重新启动。Java 模组不能仅靠退回主菜单热加载。
4. 可加到现有存档；进入已有地下室并等待几秒，完整加载后会重新按隔墙划分。

联机服务器和所有客户端都需要安装并启用补丁及 ZombieBuddy。服务器 Mod 列表新增 `BasementRoomPartitions`；这是本地模组，没有工坊 ID。原地下室模组继续正常启用。

暂存目录包含 `workshop.txt`、`preview.png`、中英文说明和 `Contents/mods/BasementRoomPartitions`。可在游戏创意工坊上传界面选择「BasementRoomPartitions」继续上传；暂存包尚未发布，所以没有填写工坊 ID。

本地测试时，将暂存目录的 `Contents/mods/BasementRoomPartitions` 作为模组文件夹放到 `%USERPROFILE%\Zomboid\mods`。发布后可通过订阅安装。

## ZombieBuddy 版本适配

1.0.2 包含两个分别编译的 JAR，由 ZombieBuddy 按版本自动选择，无需手动替换文件：

| ZombieBuddy | 自动加载 |
| --- | --- |
| 2.3.4 至 2.x | `BasementRoomPartitions-zb2.jar` |
| 3.0.0-beta1、3.0.0 正式版及 3.x | `BasementRoomPartitions-zb3.jar` |

遵循[官方多 JAR 配置规则](https://github.com/zed-0xff/ZombieBuddy/blob/master/doc/ModdingGuide.md#multiple-jars-per-mod-supporting-several-zombiebuddy-api-versions)：无编号配置留给 2.x，编号候选留给 3.x，版本区间不重叠。两个 JAR 均同时用于单人、客户端与专用服务器。

构建需要分别提供 ZombieBuddy 2.3.4 和 3.x API JAR，可使用 `build.ps1 -StableZombieBuddyJar <路径> -ModernZombieBuddyJar <路径>`。本机分别使用 2.3.4 和 3.0.0-beta1 依赖编译；除分别运行行为测试外，还用两个实际加载器验证选择，并用 3.x 加载器核验正式版版本号 `3.0.0` 的路由。

更新暂存目录可运行 `install.ps1`，默认写入 `%USERPROFILE%\Zomboid\Workshop\BasementRoomPartitions`，保留已有工坊 ID 和可见性设置。启动日志与诊断信息会显示当前加载的 API 版本。

## 范围与限制

- 分房采用原版区域系统的墙体/门框边界属性，因此建筑工艺中具备正常墙体属性的建筑可参与划分。纯装饰墙、家具不视作隔墙。
- 按每层的平面区域划分，不把上下楼层合成一个房间。
- 自动合并至少要打开一条没有墙或门框阻挡的通路；仅打开门仍保留两个房间。
- 只有整个地下室的格子都已加载，服务器才会重新计算；部分加载时保留上次保存的划分，不用缺失地图猜测通路。极大地下室需注意此限制。
- 单个地下室处理上限为 65,536 格；超过上限会记录错误并保留原模组行为。
- 原模组扩建或恢复房间后，补丁会延迟重新划分；装修后通常数秒内完成。大量地下室时按批扫描。
- 房间用途名称继续沿用原模组，不会自动命名为厨房、卧室等原版地图房间类型。
- 停用补丁并重启后，由原模组重新注册整块地下室。墙体、家具和原地下室记录仍保留。

## 验证

构建运行 `build.ps1`。包含确定性分房、拆墙合并、L 形区域、不连通区域、随机拓扑覆盖、本机游戏房间接口、64 位房间生成记录迁移、晚加入客户端房间编号顺序，以及使用游戏自带 Kahlua 解释器运行的 Lua 生命周期测试。

尚需游戏内验证：建筑工艺完整隔墙/门框、拆墙、存档重进、扩建、电灯开关与两人联机。当前构建没有自动启动或修改玩家存档。

日志前缀为 `[BasementRoomPartitions]`；调试控制台可调用 `BasementRoomPartitions.Native.getDiagnostics()` 查看记录数量和错误。

`BasementRoomPartitions.Native.describeAt(x, y, z)` 返回指定格子的房间 ID、面积、建筑房间数和初始僵尸数。可用来比较隔墙两侧是否属于不同房间。
## 1.0.2 修复

修复单人读档时补丁提前恢复划分、导致原模组报告 `canAddRoomRectangle=false` / `reapply: 0 / 1` 的加载顺序问题。现在等待原模组完成基础房间恢复，再恢复隔墙划分。已补充首次进档、再次进档、客户端和专用服务器的脚本回归测试；修复后的实际读档日志还需再次确认。

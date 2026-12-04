# Trailer Stay Attached - Build 42.20 Fix（拖挂车防脱离 + 防飞起修复）

适用于 Project Zomboid **Build 42.20** 的独立修复 Mod。

## 解决的问题

**问题一：碰撞导致拖挂车自动脱离**

在 42.20 中，当玩家驾驶车辆牵引拖挂车（Trailer）并与僵尸、栅栏/树木等障碍物
或建筑发生碰撞时，拖挂车会从牵引车上**自动脱离**，同时播放金属断裂声。

原因是游戏物理引擎在拖车钩约束上检测到超过阈值的冲击力（两车都直立时阈值约
1500，任一侧倾斜时约 500）时，会主动断开拖挂约束。该判定仅在一个
“约束刚变更后的 2000 毫秒窗口”内会被忽略。

**问题二：行驶中拖挂车被甩飞/抛起**

42.20 中还有一个已知问题：行驶过程中拖挂车会被物理引擎抛起、甩离牵引车，
在空中乱飞，导致整辆车失控。社区中已有多起相关反馈（The Indie Stone
论坛 topic 94113），42.20 仍然存在。

## 修复方式

Mod 在客户端持续跟踪处于连接状态的车辆对：

- **防脱离**：只要牵引车或拖挂车有人在驾驶、或其中一辆仍在移动，就周期性
  刷新两车的“约束最近变更时间”，使碰撞冲击力判定始终落在游戏自带的
  2000 毫秒忽略窗口内，碰撞时不再触发脱离。
- **防飞起**：每个周期比对牵引车挂车钩与拖车挂接点之间的距离。当拖车被
  甩离（水平或垂直偏移超过约 3 米）时，调用游戏原生的
  `BaseVehicle.positionTrailer()` 把它吸回挂车钩位置并重建物理约束，拖车
  随即恢复稳定跟随；拉回前会先启用原版挂车用的 2 秒软约束窗口，吸回过程
  平缓、不会拽动主车；拉回操作有冷却时间，不会每帧瞬移。
- **自动重挂**：极端碰撞下若原版“翻覆判定”仍触发脱钩，只要当时正在行驶
  且车辆未真正翻覆，mod 会通过与原版挂车相同的指令自动重新挂接（有次数
  上限，不会刷屏）。手动解挂（驾驶员已下车）不会触发重挂。
- **防折叠卡死/甩飞**：倒车拐弯时拖车甩到侧面，mod 不做任何强行姿态修正
  （强制旋转会与物理约束对抗，导致两车锁死甚至崩溃）。折叠超过 45° 时自动
  减轻主车转向输入，阻止折角继续加深，倒车直线行驶即可自然回正；若拖车仍
  被甩飞，防飞起会以软约束把它吸回；若原版判定脱钩，则等车头摆正后自动重挂。

以下原版行为**不受影响**：

- 从车辆径向菜单手动解挂拖车（正常生效）；
- 拖车翻覆/严重倾斜时自动脱离的安全机制（`checkTrailerVerticalAlignment`，
  属独立逻辑，仍按原版工作）；
- 防飞起逻辑会避开严重倾斜状态，不会把翻覆的拖车强行拽回；
- 拖车的载货、牲畜、车辆属性等均无改动。

## 安装

把压缩包中的 `TrailerStayAttachedB4220Fix` 文件夹解压到：

`C:\Users\<用户名>\Zomboid\mods\`

确认存在：

`...\mods\TrailerStayAttachedB4220Fix\42\mod.info`

然后在游戏主菜单“模组”中启用 **Trailer Stay Attached - Build 42.20 Fix**
即可，支持加入现有存档。

## 创意工坊

- 工坊页面：[Trailer Stay Attached - Build 42.20 Fix](https://steamcommunity.com/sharedfiles/filedetails/?id=3778421476)
- 工坊 ID：`3778421476`
- 后续更新时，`Workshop/TrailerStayAttachedB4220Fix/workshop.txt` 中的
  `id=3778421476` 会让游戏上传器更新同一工坊物品，而不会重复发布。

## 已知限制

- **倒车折叠抖动**：倒车拐弯时若拖车折叠到与主车车身重叠，仍会出现原版
  物理引擎的碰撞抖动。游戏没有开放“禁用两车碰撞”的接口，mod 只能在折叠
  加深时减轻转向输入，无法完全消除这一原版物理表现；慢速倒车拐弯时最明显。

## 多人游戏说明

该修复在客户端本地生效（物理冲击判定由模拟车辆的那台客户端执行），因此
**联机时每位玩家（至少是开车的那位）都需要启用此 Mod**。服务器本身无需
额外配置；未启用此 Mod 的玩家作为驾驶员时，仍可能触发原版脱离。

## 技术说明（可选阅读）

- 涉及的游戏内部逻辑：`zombie.core.physics.Bullet.onVehicleConstraintImpulse`、
  `zombie.vehicles.BaseVehicle.constraintChanged`、
  `zombie.vehicles.BaseVehicle.positionTrailer`、
  `zombie.vehicles.BaseVehicle.checkTrailerVerticalAlignment`。
- Mod 仅调用游戏公开的 Lua API：`getCell():getVehicles()`、
  `vehicle:getVehicleTowedBy()` / `getVehicleTowing()` / `getDriver()` /
  `getCurrentSpeedKmHour()` / `isLocalPhysicSim()` / `constraintChanged()` /
  `getTimestampMs()`。
  防飞起逻辑额外使用 `getTowAttachmentSelf()` / `getTowingWorldPos()` /
  `getTowedByWorldPos()` / `getUpVectorDot()` / `positionTrailer()`；自动重挂
  使用 `sendClientCommand(player, "vehicle", "attachTrailer", ...)`。
- 不修改任何游戏文件，不改车辆脚本，不影响存档。

## 构建与测试

工作区内附带了针对本 Mod 逻辑的 Lua 测试（`tests/test_trailer_fix.lua`），
使用 `tools/LuaTestRunner.java`（配合游戏自带的 Kahlua 虚拟机）即可运行。

# Floor by Floor Spawn（逐层刷僵尸）

适用于 Project Zomboid **Build 42.20+** 的独立修复 Mod，单人游戏和联机服务器
均可使用。

当前版本：**1.1.0**。该版本以玩家实际所在楼层为中心，同时生成当前层、上两层和
下两层，兼容从底层上楼和从顶楼下行，并阻止隔层视野或主动排队房间扩张窗口。

## 解决的问题

原版游戏只会在玩家**第一次看到**某个房间时生成该房间的僵尸，而且只会生成在
玩家所在楼层**上下 1 层以内**的房间（`VirtualZombieManager.shouldSpawnZombiesOnLevel`）。

因此对于有 3 楼及以上的建筑：

- 玩家在 1~2 楼时，3 楼以上的房间不会生成僵尸；
- 这些僵尸因为“还不存在”，也不会被楼下的声音吸引下来；
- 玩家第一次爬上 3 楼时，所有没生成的房间会**一次性冒出大量新刷新的僵尸**。

## 修复方式

本 Mod 改为**围绕玩家生成最多 5 层的滑动窗口**：

1. **当前层上下各覆盖两层**：玩家实际位于某一层的房间时，当前层、上两层和
   下两层会通过游戏自己的 `IsoCell.roomSpotted()` 排队，由
   原版的 `ProcessSpottedRooms` 流程标记 `doneSpawn` 并生成僵尸。僵尸数量完全
   遵循沙盒人口设置。
2. **上楼和下楼都提前生成**：从底层向上时会提前生成上两层；在“世界之巅”等
   地图从顶楼向下时会提前生成下两层，不会到达楼层后才突然刷出僵尸。
3. **不会连锁刷新整栋高楼**：楼层窗口只由服务端读取到的玩家真实位置推进。
   `OnSeeNewRoom` 不参与模组推进，因此隔层视野和模组主动排队产生的合成事件都
   不能把窗口扩张到整栋建筑。
4. **不会重复生成**：`doneSpawn` 与每个 chunk 的“已生成房间”标记都是原版
   持久化状态，重进存档也不会重复刷怪。
5. **大型建筑的补漏**：对体量特别大、已排队楼层远端 chunk 尚未加载的建筑，
   Mod 会以低频率巡查，等这些 chunk 加载后直接用原版的
   `addIndoorZombiesToChunk` 补生成，绕开“必须靠近该楼层”的限制（仅补已排队
   楼层的部分，不会提前生成未到达的楼层）。
6. 之后楼上的僵尸可以被楼下的声音正常吸引下来（因为它们已经存在了）。

以下原版行为**不受影响**：

- 僵尸生成数量、装备、难度等仍由沙盒设置决定；
- 未进入视野的房间仍保持“未探索”状态（小地图不会提前点亮整栋楼）；
- 不影响玩家出生点、尸潮、车辆或其他 Mod。

## 安装

把压缩包中的 `FloorByFloorSpawn` 文件夹解压到：

`C:\Users\<用户名>\Zomboid\mods\`

确认存在：

`...\mods\FloorByFloorSpawn\42\mod.info`

然后在游戏主菜单“模组”中启用 **Floor by Floor Spawn** 即可，支持加入现有存档。
该 Mod 是服务端逻辑，单人游戏直接生效；联机时服务器启用即可，客户端无需安装。

## 工作原理（技术说明，可选阅读）

- 原版楼层门控：`VirtualZombieManager.shouldSpawnZombiesOnLevel(level)` 只允许
  玩家所在楼层 ±1 的房间生成；
- 本 Mod 调用原版公开 API：`Events.OnTick`、
  `getOnlinePlayers()`、`getSpecificPlayer(0)`、
  `cell:roomSpotted(isoRoom)`、`VirtualZombieManager.instance:addIndoorZombiesToChunk(chunk, isoRoom)`、
  `chunk:isSpawnedRoom(roomId)` / `chunk:addSpawnedRoom(roomId)`；
- 不修改任何游戏文件，不修改地图，不影响存档。
- `Events.OnSeeNewRoom` 不用于楼层推进，避免高楼垂直视野和合成事件误触发。

## 构建与测试

工作区内附带了针对本 Mod 逻辑的 Lua 测试（`tests/test_floor_by_floor_spawn.lua`），
使用 `tools/LuaTestRunner.java`（配合游戏自带的 Kahlua 虚拟机）即可运行。

打包：

```powershell
.\build-floor-by-floor-spawn.ps1
```

生成 `FloorByFloorSpawn-B42.zip`。

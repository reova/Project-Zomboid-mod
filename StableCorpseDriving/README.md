# Stable Corpse Driving / 碾压尸体稳定驾驶

适用于 Project Zomboid Build 42.20+ 的轻量模组。

## 功能

高速行驶碾压僵尸尸体时，车辆不会再被“抛起来”而短暂失控，方向盘、油门、刹车始终有效。

- 只降低尸体被碾时的“上抛冲量”，**不移动、不删除尸体**，碰撞判定、撞击声和车辆正常受损（轮胎等）都保留。
- 真实的碰撞（撞墙、撞树、撞活僵尸）完全不受影响，车辆依然可能翻车、损坏。
- 仪表盘不再因为碾尸体造成的轻微部件磨损而整块闪烁；只有部件被摧毁或严重损伤时才会闪红。
- 支持单人和多人（主机/专服）。

## 原理

原版在车轮碾过尸体时，会给该轮子施加一个向上的冲量。冲量大小由尸体
`modData.corpseSize` 决定（僵尸尸体没有该字段时默认按 1.0 计算）。高速或同格多具尸体时，
冲量叠加会把车抬离地面，造成短暂无法操控。

本模组把僵尸尸体的 `corpseSize` 调小（默认 0.1），使上抛冲量几乎消失，车身保持贴地；
碰撞本身仍然发生。仪表盘闪烁则是把原版的“任意部件掉 10 点耐久就整板闪红”改为
“掉 60 点以上或部件被摧毁才闪红”。

## 安装

将压缩包内的 `StableCorpseDriving` 文件夹解压到：

`C:\Users\<用户名>\Zomboid\mods\`

然后在游戏“模组”菜单中启用 `Stable Corpse Driving`。

## 可选调整

`common/media/lua/shared/StableCorpseDriving_Corpse.lua` 顶部：

- `CORPSE_BUMP_SCALE = 0.1` —— 改成 `0` 完全无颠簸；改大一点则保留更多颠簸感。

`common/media/lua/client/StableCorpseDriving_Dashboard.lua` 顶部：

- `FLASH_MIN_DAMAGE = 60` —— 仪表盘闪红的部件单次损伤阈值。

## English

Vehicles no longer lose control when driving over zombie corpses at speed.
The vanilla corpse "launch" impulse is reduced via the corpse's
`corpseSize` mod data (zombie corpses default to 1.0; this mod sets 0.1).
Corpses are never moved or removed, collisions/damage/sounds remain, and
real crashes (walls, trees, live zombies) behave exactly as vanilla. The
dashboard only flashes red for severe damage or a destroyed part instead of
blinking on every minor run-over scratch.

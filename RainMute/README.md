# Rain Sound Mute - B42.20

这是一个 Project Zomboid Build 42.20+ 客户端模组。它只静音原版雨声，不替换雨声、不修改天气系统。

当前版本 `1.0.0`。

## 功能

- “选项 → 模组 → 雨声静音”中只有一个下拉框，两个选项：
  - **原始雨声**：完全恢复原版雨声。
  - **静音雨声**：完全静音原版雨声层（包括雨滴表面声）。
- 只改变雨声；不改变降雨概率、雨量玩法、淋湿、积水、农作物、画面、雷声、风声、鸟叫或其他环境音。
- 设置由游戏的 ModOptions 系统保存，对所有存档生效。
- 禁用本模组后原版行为自然恢复。

## 为什么需要一个小的 Java 桥

Build 42.20 的原版雨声由 `AmbientStreamManager` 直接通过 FMOD Studio 事件实例播放。纯 Lua 无法：

- 访问 `rainAmbient` 循环列表（Java 实例字段对 Lua 不可见，反射辅助仅在 debug 模式开放）；
- 调用 FMOD 的 Java 原生包装（`javafmod` 不暴露给 Lua）；
- 用声音脚本覆盖 FMOD bank 事件（原版雨声不在 `media/scripts` 的 sound 定义中）。

因此本模组带一个极小的 ZombieBuddy Java 类，只暴露 `setMuted(true/false)` 与每帧 `enforce()` 两个操作，静音逻辑与之前经游戏实测验证的 RainVolumeControl 相同。

## 依赖

- Project Zomboid 42.20+
- ZombieBuddy 2.3.2+

首次启用时请批准 Java 模组提示并重启游戏。

发布 JAR 使用 ZombieBuddy 官方 ZBS Ed25519 格式签名。签名文件 `RainMute.jar.zbs` 必须与 JAR 放在同一目录；作者公钥已经发布到对应 Steam 资料页。详见 `SIGNING.md`。

## 构建

运行 `build.ps1`。脚本会编译 Java 17 JAR、运行 Java/Lua 测试、检查清单与翻译 JSON，使用官方 ZombieBuddy 工具签名并生成 ZIP。本地调试可以传入 `-SkipSigning`。

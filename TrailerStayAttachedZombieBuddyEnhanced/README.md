# Trailer Stay Attached - ZombieBuddy Enhanced

> 创意工坊封面固定使用 `Workshop/preview.png`。不得用旧版封面覆盖；构建时会校验其 SHA-256。

这是一个与原版 `TrailerStayAttachedB4220Fix` 完全独立的 Build 42.20 增强版 Mod。

## 功能

- 在 Java/Bullet 约束层阻止碰撞冲击触发自动脱钩。
- 将原版拖车约 ±90° 的水平折叠范围限制为 ±45°，在拖车车身撞到主车前阻止继续折叠。
- 使用较软的水平角限制，减轻到达最大折角时的突然弹跳。
- 碰撞造成的瞬间倾斜拥有 500ms 容错；持续翻覆后仍按原版脱离。
- 手动解挂、挂接命令、车辆数据、货物和存档格式均保持原版。
- 不再每帧扫描车辆，不瞬移拖车，不覆盖转向输入，也不自动重新挂接。

## 版本记录

- 1.1.1：同一 Mod 同时包含稳定版与 Beta 补丁，框架按版本自动选择一份加载。已验证 ZombieBuddy 2.3.4 和 3.0.0-beta1。按作者要求，当前发布包已移除两份 JAR 的签名。

- 1.1.0：适配 ZombieBuddy 3.0.0-beta1 的 annotations.Patch 和补丁转换流程；保留原有拖车逻辑及一次性 ERP 优化，重新签署完整发布 JAR。

- 1.0.3：将 Project Zomboid Mod 元数据作者设为“老余”。ZombieBuddy 的可信作者栏仍由其官方签名作者名单控制，在官方登记合并前会显示 SteamID64。
- 1.0.2：按照 ZombieBuddy 官方 ZBS 规范使用作者 Ed25519 密钥签署最终 JAR，并随 JAR 分发匹配的 `.jar.zbs` 文件。签名用于验证作者身份和文件完整性，不代表代码安全审核。
- 1.0.1：挂接完成后的 yaw ERP 现在每个物理约束只写入一次；失败时才重试，避免主车和拖车在每帧重复调用原生 Bullet 接口。

## 要求

- Project Zomboid Build 42.20+
- ZombieBuddy 稳定版 2.x（最低 2.3.2，已验证 2.3.4），或 Beta 3.0.0-beta1。
- 启动游戏前必须按 ZombieBuddy 的说明安装 Java Agent，并在首次加载时批准本 Mod 的 Java 代码。

本 Mod 的 Java 代码可以和其他 ZombieBuddy Advice 补丁叠加。它不修改游戏 JAR，也不修改 `PZBullet64.dll`。

当前发布包不带签名，需要 ZombieBuddy 允许加载未签名 Mod。历史签名资料见 `SIGNING.md`；作者密钥保留在项目之外。

## 安装与测试

将 `Contents/mods/TrailerStayAttachedZombieBuddyEnhanced` 放入游戏识别的 Mods 目录，启用：

- `ZombieBuddy`
- `TrailerStayAttachedZombieBuddyEnhanced`

不要同时启用旧的 `TrailerStayAttachedB4220Fix`，否则旧版 Lua 补偿仍会运行，影响对增强版约束的测试。

建议依次验证：

1. 正常挂接与手动解挂。
2. 正向行驶碰撞僵尸、护栏和建筑，不应脱钩。
3. 慢速倒车持续打满方向，折角应在约 45° 停止，拖车不应与主车重叠抖动。
4. 稍快倒车拐弯，拖车不应甩飞。
5. 将拖车真正翻覆并保持超过半秒，仍应自动脱离。
6. 多人游戏由不同玩家分别取得车辆物理控制权后重复测试。

## 构建

运行 `build-enhanced.ps1`。脚本使用本机 JDK 以 Java 17 字节码编译并执行测试，默认跳过签名并移除旧的 `.jar.zbs`，最后生成 ZIP。只有显式传入 `-SkipSigning:$false` 才会重新签名。

通过 `-StableFramework` 和 `-BetaFramework` 指定两版框架 JAR。构建从同一份物理逻辑生成稳定版和 Beta 字节码，分别执行逻辑、补丁转换和元数据自动选择测试。

## 诊断

游戏日志应包含：

```text
[TrailerStayAttached_ZB_Enhanced] Java v1.1.1 loaded
[TrailerStayAttached_ZB_Enhanced] v1.1.1 active
```

Lua 中可通过 `TrailerStayAttachedZB.JavaStatus` 查询约束重建数、冲击拦截数、倾斜容错次数和最后一个 Java 错误。

# 始终小雨声 — 独立加载器 1.3.0

不依赖 ZombieBuddy、ByteBuddy 或其他模组框架，无需联网。适用于本机已核对的 B42.20 游戏类和游戏自带 Java 25。

所有有雨状态的原版音频 RainIntensity 乘以 0.20；停雨为 0。不修改真实天气、淋湿、积水和画面。保留原版室内外声音处理，风声音频 WindIntensity 有风时按原强度乘以 0.20，无风为 0；雷声和 Storm 参数保持原样。

## 安装与卸载

1. 完全退出游戏，解压整个压缩包。
2. 双击 Install.cmd，默认游戏目录为 E:\Steam\steamapps\common\ProjectZomboid。
3. 正常从 Steam 或原有 Windows 启动入口进入游戏即可。不需要在模组列表勾选任何雨声模组。
4. 卸载时退出游戏，双击 Uninstall.cmd。

其他安装位置：在 PowerShell 执行 `./Install-LightRain.ps1 -GameRoot "你的游戏目录"`；卸载在同一命令末尾加 `-Uninstall`。

安装器加入 LightRainLoader.jar 启动参数，覆盖主 EXE 配置及标准、显示控制台、OpenGL 调试 BAT。自动保留修改前配置；卸载只移除本加载器，不移除现有 PZMini 或其他 Java Agent。不要同时启用旧 RainVolumeControl/RainMute；本机迁移已移走旧雨声模组。

## 验证与限制

日志出现 `[LightRainLoader] 1.3.0 installed` 表示加载器启动；三条 `Patched` 和 `All rain and wind audio paths ready` 表示雨声及风声三条通路已处理。

仅在内存中处理三处音频方法，不改 projectzomboid.jar。游戏类校验不匹配时自动停用并输出 DISABLED，不盲目适配未来版本。Steam 更新可能重置启动参数，届时重新运行安装器。升级后的游戏类需要重新核对再构建。

20% 指传给 FMOD 的雨/风强度参数比例，不保证主观响度严格为原来的20%；共享这些参数的环境音也可能变化。运行测试覆盖真实游戏类，JNI边界使用测试替身，不等同于游戏内试听。

## 构建

使用 JDK 25 运行 build.ps1。加载器只使用 Java 标准 API，编译不引用任何 ZombieBuddy 文件。baseline.properties 固定记录已验证的游戏类哈希。

## 1.3.0 更新

雨声、风声的音频强度由固定最小值改为原值×0.20，小雨到热带风暴均保留原来的强弱变化。雷声和真实天气保持不变，新听感尚需游戏内试听。

## 从工坊订阅安装

双模式工坊包内的 `mods/AlwaysLightRainZB/Standalone` 包含本安装器。安装本地版后不要启用游戏内的ZombieBuddy模组条目。切换到ZombieBuddy方式前先运行Uninstall.cmd。取消订阅不会卸载本地加载器。误用两种方式时，组合包1.3.0的ZombieBuddy版会检测运行状态并让实际生效的独立版优先。

旧版本升级：重新运行 Install.cmd 将游戏目录中的独立加载器更新为1.3.0；只订阅更新不会替换已经本地安装的JAR。

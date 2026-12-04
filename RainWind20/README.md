# 始终小雨声与轻风 — 双模式包 1.4.0

始终小雨声与轻风 — 两种方式任选一种

方式A：本地安装（Windows，不需要ZombieBuddy）
1. 订阅后找到 Steam\steamapps\workshop\content\108600\本条目数字ID\mods\RainWind20\Standalone。
2. 退出游戏，双击 Install.cmd。若未自动找到游戏目录，在弹窗中选择包含 projectzomboid.jar 的目录。
3. 正常启动游戏。不要在游戏模组列表中启用“雨声与风声20%（ZombieBuddy方式）”，也不需要安装ZombieBuddy。
4. 取消订阅不会卸载本地加载器。取消订阅前，请先退出游戏并运行同文件夹里的 Uninstall.cmd。

方式B：ZombieBuddy
1. 订阅并安装ZombieBuddy 2.x 稳定版（2.3.2+）或 3.0 Beta（3.0.0-beta1+）及其Java Agent。
2. 在游戏模组列表启用ZombieBuddy和“雨声与风声20%（ZombieBuddy方式）”。无需运行Standalone安装器。
3. 按Java模组提示批准并完全退出后重启游戏。

切换方式
本地安装 → ZombieBuddy：退出游戏，先运行Standalone/Uninstall.cmd，再启用方式B。
ZombieBuddy → 本地安装：在模组列表停用本模组，退出游戏，再运行Standalone/Install.cmd。

防止重复处理
误用两种方式时，若独立加载器实际运行正常，ZombieBuddy版本自动跳过声音处理；若独立加载器因校验失败未生效，ZombieBuddy版本继续处理。仅存在JAR文件不会误触发跳过。仍建议按上面的步骤只选一种方式。

效果：有雨/有风时对应音频强度均乘以0.20；无雨/无风仍为0。雷声、真实风力、降雨和风暴不修改。

构建：先生成 LightRainLoader/dist，再运行本项目 build.ps1。构建会复制独立版文件，验证文件哈希、三种模式互斥和注入。
工坊上传目录：Workshop/RainWind20。不要把ZombieBuddy设为整个工坊条目的强制依赖，它仅是方式B的依赖；游戏模组条目的require保留以保证方式B正常加载。
未自动上传；独立版仅支持当前安装器覆盖的Windows启动入口。版本1.4.0为组合包/互斥升级，内附独立引擎1.3.0。

## 1.4.0 名称迁移

Mod ID 已由 AlwaysLightRainZB 改为 RainWind20，英文名称为 Rain & Wind 20%。原存档/模组预设需要停用旧ID并启用新ID。雨声风声20%和双模式行为保持不变。内置独立引擎版本仍为1.3.0。

## 稳定版与 Beta 适配

同一包支持 ZombieBuddy 2.x 稳定版和 3.0 Beta。稳定版读取 RainWind20.jar；Beta根据版本自动选择 RainWind20Beta.jar。两者逻辑来自同一份源码，仅补丁注解接口不同。不要同时安装两个ZombieBuddy框架；选择其中一种即可。Mod ID保持RainWind20。雨声风声×0.20、雷声不改、双模式互斥保持不变。


兼容性实测：ZombieBuddy 2.3.4与3.0.0-beta1分别验证补丁、版本选择及独立加载器互斥。其他未来版本需按接口变化复核。

当前发行包不附带数字签名或签名清单。声音逻辑、稳定版/Beta兼容和双模式防重复机制保持不变。

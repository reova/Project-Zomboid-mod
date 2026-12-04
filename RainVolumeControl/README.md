# 始终小雨声 2.0.0

重做的 B42.20 客户端雨声模组，保留 Mod ID `RainVolumeControlB4220`。

- 有雨时，原版音频 RainIntensity 固定为 **0.01**；无雨为 0。
- 小雨、中雨、大雨及风暴均传入相同的极轻雨音频强度。
- 真实天气、降雨量、淋湿、积水、种植和雨滴画面不变。
- 原版室内外衰减保留；没有替换录音、音量滑块、静音轮询或额外雨声循环。
- 风声、雷声的独立参数不修改；风暴仍可能听到较强风声和雷声。

## 安装

完全退出游戏，将 `Contents/mods/RainVolumeControl` 放入用户的 `Zomboid/mods`，启用“始终小雨声”和 ZombieBuddy。ZombieBuddy 的 Java Agent 必须已安装，按其提示批准模组并重启。不要同时启用旧 RainMute、其他雨声覆盖模组或重复的旧版本。

## 实现与限制

同时注入原版 `ParameterRainIntensity.calculateCurrentValue` 和 `javafmod.FMOD_Studio_EventInstance_SetParameterByName`，只映射 RainIntensity。前者控制全局参数，后者覆盖旧式雨声循环的直接写入；不修改 ClimateManager。

本机原版声音库中的雨量是连续 0–1 参数，没有可查询的“最小小雨档”。0.01 是本版选择的固定极轻雨值，不是已经证实的原版最低可听阈值。共享 RainIntensity 的其他雨天环境音也可能跟随轻雨状态。尚需游戏内试听确认听感；编译和注入测试不能替代试听。

进存档时日志会输出 `[LightRain]`。可通过 `LightRain.Native.getDiagnostics()` 查看两条通路命中计数。

## 构建

运行 `./build.ps1` 编译、运行边界值与跨包注入测试、验证实际游戏类可注入、解析清单并打包。默认签名，可用 `-SkipSigning` 生成本地调试包。脚本不会发布到创意工坊或修改启用列表。

# ZombieBuddyCN

作者：老余

ZombieBuddy 独立简体中文汉化 Mod。一个汉化包同时支持：

- ZombieBuddy 2.3.4 稳定版（Steam 创意工坊 3619862853）
- ZombieBuddy 3.0.0-beta1（Steam 创意工坊 3812624292）

两个框架版本的 Mod ID 相同且不能共存，请只安装、启用其中一个。

## 覆盖内容

1. **设置界面**：水印不透明度、抑制沙盒选项日志、自动修复模组加载顺序、修复审批对话框光标，以及 3.0 的 macOS Retina 显示缩放修复（`Translate/CN` 覆盖）。
2. **“ZombieBuddy 未安装”提示窗口**（Windows/Unix 安装引导）。
3. **Java 模组审批界面**：
   - ImGui（B42 客户端默认）：进程内汉化，并自动合并内置中文字形（Noto Sans SC 子集）。
   - TinyFD（B42.15+ 进程内）：汉化，系统字体渲染。
   - Swing 子进程（B41 / 窗口未就绪回退）：父进程把本模组 JAR 以 `-javaagent` 附加到子进程，子进程内汉化 `SwingApprovalMain`。
   - 控制台（无头服务器）：汉化。
   - 1.1.2 修复 3.0 内存类加载器无法直接读取内置字体的问题；通过框架已加载 Mod 的资源表取得字体，并构建、验证中文字体图集。
4. **左上角水印**：`ZombieBuddy vX 已加载`、`N 个活跃 Java 模组`、`（预加载）`、新版本提示。
5. **加载提示**：`正在等待 Java 模组审批…`、`正在加载模组`，以及预加载状态行。

## 工作原理（签名 + 官方预加载）

本项目使用 ZombieBuddy **官方 ZBS 签名**与 **`javaPreload`** 机制：

- `mod.info` 声明 `javaPreload=true`，JAR 清单声明 `ZB-Preload: true`，并由官方
  `zb-gradle-plugin` 的 `signJarZBS` 生成 `.jar.zbs`（Ed25519，`ZBS:<SteamID64>:<jar-sha256>`）。
- 首次启动：ZombieBuddy 在（英文）审批窗口显示本模组；条目带有 **[Preload]**
  徽标（表示该模组声明了预加载且签名有效）。玩家只需选择 **Allow/允许**，
  ZombieBuddy **官方逻辑**即自动写入 `~/.zombie_buddy/config.json` 登记预加载；
  审批界面没有“Preload 勾选框”，勾选 **Save decisions** 仅用于避免下次重复审批，
  不是预加载成立的条件。
- 第二次及以后启动：本模组 JAR 在 ZombieBuddy 代理启动阶段（早于任何审批 UI）
  被预加载；`PreMain` 安装一个**只改显示文本**的 ClassFileTransformer，
  使审批界面、加载提示与水印从启动起即为中文，包括之后出现的其他 Java 模组的确认界面。

不修改原 ZombieBuddy.jar、不手改 `~/.zombie_buddy`、不改动任何审批/签名/加载
安全逻辑（`allow/deny`、ZBS 校验、政策、封禁判断全部保持原样），不增加额外
JVM 启动参数。

## 安装

1. 按官方说明安装并启用 **ZombieBuddy 2.3.4 稳定版或 3.0 Beta，二选一**；不要同时安装两个框架版本。
2. 将 `ZombieBuddyCN` 文件夹放入 `%USERPROFILE%\Zomboid\mods\`（或 Steam 创意工坊方式）。
3. 在游戏模组管理器中启用 `ZombieBuddyCN`（自动位于 ZombieBuddy 之后）。
4. 启动游戏。

## 首次 / 后续启动行为

| 启动次序 | 行为 |
| --- | --- |
| 第 1 次 | 英文审批窗口出现；条目带 **[Preload]** 徽标。只需选择 **Allow/允许**，ZombieBuddy 官方逻辑自动登记预加载（建议勾选 Save decisions 以避免下次重复审批，但非预加载条件）。本次会话审批界面仍为英文（不可规避），水印/加载提示在本模组 MAIN 阶段加载后转为中文。 |
| 第 2 次及以后 | 预加载在审批 UI 之前生效：审批界面（含其他 Java 模组）、水印、加载提示均为中文。 |
| 停用 | 在游戏中按住 Shift 强制显示审批窗口，对 ZombieBuddyCN 选择 **No/拒绝**；官方逻辑随即移除预加载登记，无需手改配置。 |

## 构建与测试

```powershell
.\build.ps1
```

流程：按 2.3.4 与 3.0.0-beta1 的英文资源并集校验 CN 翻译 → 分别以两版真实
ZombieBuddy JAR 运行 `runTests`（含 ZombieBuddy 自身 ZBS 验证器、真实
Instrumentation 自附机、子进程 JVM 汉化、真实 imgui-native 中文字体图集、
mod.info/预加载/清单校验）→ 以最低
支持版本 2.3.4 重新构建并执行官方 `signJarZBS` → 独立 OpenSSL Ed25519 验签 →
确认两版上游 JAR 均未修改 → 生成映射文档并打包。

签名凭据只通过 `~/.gradle/gradle.properties`（`zbsSteamID64` /
`zbsPrivateKeyFile`）由官方插件引用；本仓库不包含、不输出任何私钥材料。

## 已知限制

- 第一次启动的本模组自身审批窗口必然是英文（这是预加载机制的固有次序）。
- 3.0 仍处于 Beta；当前明确测试版本为 3.0.0-beta1，后续 Beta 更新需重新验证。
- ZombieBuddy 2.3.4 与 3.0 Beta 不能共存，本汉化只兼容用户当前选择的一个框架版本。
- Steam API 返回的封禁原因等动态文本为 Valve 英文数据，未翻译。
- 日志类输出（`Logger.*`）保持英文以便排查；仅用户可见 UI 文本被汉化。
- ImGui 中文字形使用随包子集字体（GB2312 一级常用字 + 译文用字）；生僻字可能缺字。
- Swing 子进程汉化依赖父进程注入 `-javaagent`；若本模组 JAR 缺失或注入失败，
  子进程自动回退英文审批界面（安全降级，审批语义不变）。

## 许可证与致谢

- 原模组 ZombieBuddy 由 Andrey “Zed” Zaikin 开发，MIT 许可（见 `LICENSE`/`NOTICE.md`）。
- 本模组为独立汉化实现；对原字符串常量与方法名的引用遵循 MIT 署名要求。
- 内置字体 Noto Sans SC 采用 SIL OFL 1.1 许可。

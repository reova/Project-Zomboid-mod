# Viewpoint - ZombieBuddy 3.0 Compatibility

独立兼容修复模组，版本 1.0.0。针对 **ZombieBuddy 3.0.0-beta1 / beta3** 的 Viewpoint 类加载与内置资源问题。当前实物验证对象为 Viewpoint 0.1.6。

## 安装和启用

1. 将 `Contents/mods/ViewpointZB3Compatibility` 放入 `%USERPROFILE%/Zomboid/mods/`，或执行 `install.ps1`。
2. 在模组列表或对应存档的模组设置中启用 **Viewpoint - ZombieBuddy 3.0 Compatibility / 兼容修复**。
3. 确认加载顺序：**ZombieBuddy → 本修复 → Viewpoint → Viewpoint 扩展**。当前 Beta 的实际 Java 加载遵循启用列表，不能仅依赖模组声明。安装脚本会备份并调整 `mods/default.txt` 中已启用的本修复，使其位于 Viewpoint 前；首次启用或使用其他模组配置时，请检查实际顺序。
4. 完全退出并重新启动游戏。首次 Java 模组审批时，对本修复选择允许。

本模组依赖 ZombieBuddy，Viewpoint 按原安装方式启用。单人及客户端使用；不提供服务端入口。停用或卸载后，完全重启即可恢复原始加载行为。

## 修复内容

- `NoClassDefFoundError: viewpoint/platform/Caches$Cache`：按父类和接口依赖排序后注入，避免该异常中断后续加载。
- Viewpoint JAR 内的着色器、兼容清单、`pack.properties` 等资源：把 ZombieBuddy 已审批并转换后的类和资源放入会话临时 JAR，注册到同一个系统类加载器。
- 保持 Viewpoint 与扩展访问同一份类和静态状态。只处理包含 `viewpoint.platform.Caches$Cache` 的核心 Viewpoint JAR；其他模组继续执行框架原来的注入方法。

不会替换游戏或工坊里的 `ZombieBuddy.jar`、`Viewpoint.jar`，不增加启动参数，不手改审批配置或存档。运行时只重转换 `ModJarInjector.injectMerged` 的 Viewpoint 分支。官方签名、审批和版本检查仍由原框架执行。

## 版本保护

只对 `3.0.0-beta1` 和 `3.0.0-beta3` 安装运行时补丁（两者的 `ModJarInjector.class` SHA256 相同；beta2 未验证，不启用），并校验官方核心类的原始 SHA256 与运行时目标方法的指令。其他版本或不同的加载器实现会跳过修复并记录原因。框架更新后需要重新验证，不要仅扩大版本范围。

安装成功日志：`[ViewpointZB3Compatibility] Active`。
Viewpoint 成功走修复路径后：`[ViewpointZB3Compatibility] Loaded ... Viewpoint classes ...`。
若仍出现 `Caches$Cache`，请先确认本修复在 Java 加载列表中先于 `viewpoint`，以及是否在审批窗口允许。

## 验证与构建

执行 `build.ps1`，使用游戏自带 Java 运行时、官方未修改的 Beta 核心及当前 Viewpoint JAR，在独立 JVM 中验证：

- 官方转换管线加载本修复 JAR，再调用普通模组 Main 入口，重复安装不会重复注册。
- 不安装补丁时稳定复现 `Caches$Cache` 失败。
- 安装后 4,919 个转换后类全部可加载；313 个非签名资源逐字节一致。
- 重复 Viewpoint 注入保持同一类加载器；后续 BasementRoomPartitions 模组继续正常注入。
- 官方核心文件哈希不变。

测试日志位于 `build/baseline.log` 和 `build/fixed.log`。这些是实际框架管线的隔离验证，不代表已验证进存档后的全部渲染和玩法；安装后还需完全重启进行游戏内确认。

## 第三方许可

运行时依赖 ZombieBuddy 及其提供的 Byte Buddy / ASM。ZombieBuddy 的 MIT 许可保留于 `licenses/ZombieBuddy.txt`；本包不另行分发官方核心、Viewpoint 或第三方库。

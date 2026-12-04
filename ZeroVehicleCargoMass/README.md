# Zero Vehicle Cargo Mass / 车辆货物零载重

这是一个面向 Project Zomboid Build 42.20+ 的车辆物理修复模组。

1.1.1（2026-10-07）：同时支持 ZombieBuddy 稳定版 2.x 与 BETA 3.0.0-beta1。发布包内含两份补丁，由前置版本自动选择，无需手动替换文件。车辆减重规则与诊断功能不变。

1.0.2（2026-09-07）：增加低噪声重量诊断日志。有货车辆首次计算或重量发生变化时，日志会记录基础重量、安装部件重量、被排除的货物重量、最终物理重量和未安装本模组时的对照重量；卸空时再记录一次。诊断异常不会关闭减重功能。

1.0.1（2026-09-07）：修复生成车辆或加载含车辆区块时，由补丁辅助类访问权限导致的 `IllegalAccessError` 闪退。新增实际执行已注入游戏车辆方法的回归测试。升级后需要完全退出并重新启动游戏，以重新加载 Java 补丁。

它让车辆所有容器内的货物不再增加车辆的物理质量，同时完整保留容器自身的容量限制与界面重量显示。

例如，后备箱容量为 300，装入重量 200 的货物后：

- 后备箱仍显示并限制为 `200 / 300`；
- 这 200 重量对车辆物理质量的贡献为 0；
- 发动机、轮胎、车门等已安装车辆零部件仍保留原本重量；
- 车辆基础质量、容量、耐久、动力和其他属性不变。

## 实现范围

模组精确替换 `BaseVehicle.updateTotalMass()` 的货物汇总步骤：物理质量计算只累计已安装零部件本身的重量。诊断器会只读调用容器的 `getCapacityWeight()` 来报告被排除的货物重量，但不会把该值加入物理质量，也不会修改容器。

因此它会自动覆盖原版车辆和其他模组车辆的全部 `VehiclePart` 容器，包括后备箱、座位、手套箱、拖车货箱以及模组自行增加的车辆容器。

## 前置要求

- Project Zomboid Build 42.20+
- ZombieBuddy 稳定版 2.3.2+（2.x），或 BETA 3.0.0-beta1（创意工坊 ID：3812624292）；二选一。
- 必须安装并启用 ZombieBuddy 的 Java Agent；只订阅 Workshop 前置模组并不足以加载 Java 补丁

当前发布包不附带 `.jar.zbs` 签名。请在 ZombieBuddy 中允许未签名模组，并按提示批准加载。

## 安装

1. 完全退出游戏。
2. 解压 `ZeroVehicleCargoMass-B42.20.zip`。
3. 把其中的 `ZeroVehicleCargoMass` 文件夹放入用户 `Zomboid/mods` 目录。
4. 确认 ZombieBuddy 的 Java Agent 已安装到实际使用的启动方式。
5. 启用 `Zero Vehicle Cargo Mass / 车辆货物零载重` 后重新启动游戏。

正确安装后，必须直接存在 `Zomboid/mods/ZeroVehicleCargoMass/42/mod.info` 和 `Zomboid/mods/ZeroVehicleCargoMass/common/mod.info`。

2026-09-07 已修正本地安装 ZIP 的多余嵌套。旧 ZIP 中应选择内层 `Contents/mods/ZeroVehicleCargoMass`，不能把含 `Contents` 的外层发布目录直接作为本地模组安装。源码的 `Contents/mods` 结构用于 Workshop；新版安装 ZIP 则直接提供 `42` 和 `common`。

多人游戏中，服务器与所有客户端都应安装并启用本模组和 ZombieBuddy；专用服务器也必须在它自己的 Java 启动参数中加载 ZombieBuddy Agent。JAR 位于 `media/java/shared`，同一份补丁会在服务器和客户端加载。

## 兼容性

- 不修改游戏本体、存档、车辆脚本或其他模组文件。
- 不改写 `Capacity`、`getCapacityWeight()` 的结果、放入判定或容器 UI。
- 与绝大多数新增车辆、扩容后备箱和物品模组兼容。
- 如果另一个 Java 模组也完整替换 `BaseVehicle.updateTotalMass()`，两者可能冲突；不要同时使用两个同类车辆质量补丁。
- 如果游戏更新改变了目标方法签名，ZombieBuddy 的严格匹配会拒绝静默套用；构建脚本也会检查原版字节码基线。
- 补丁执行异常时会记录一次错误并回退到原版质量计算，避免车辆质量处于不完整状态。

## 重量诊断日志

有货车辆的重量发生变化时，`console.txt` 中会出现以下格式的记录：

```text
[ZeroVehicleCargoMass][Weight] vehicleId=42 initialMass=1000.0 installedPartWeight=80.0 excludedCargoWeight=200.0 cargoPhysicalContribution=0.0 finalPhysicalMass=1080.0 vanillaMassWouldBe=1280
```

其中 `excludedCargoWeight` 是容器仍正常占用的货物重量，`cargoPhysicalContribution=0.0` 表示它对车辆物理质量的贡献为零；`finalPhysicalMass` 应等于基础重量加安装部件重量。相同数据不会重复输出，避免车辆反复计算重量时刷屏。

## 构建与验证

在 PowerShell 中运行：

```powershell
.\build-release.ps1
```

构建需要合法安装的 Project Zomboid、`projectzomboid.jar`、`ZombieBuddy.jar` 和 JDK 17 或更高版本。脚本会以 Java 17 目标编译，检查游戏与补丁字节码，运行质量策略、ZombieBuddy Advice 和 `mod.info` 解析测试，然后生成安装 ZIP。

---

## English

Zero Vehicle Cargo Mass is a Project Zomboid Build 42.20+ vehicle-physics fix. Cargo inside every vehicle container still uses and displays the container's normal capacity, but contributes zero to the vehicle's physical mass. Installed vehicle parts retain their normal weight.

For a 300-capacity trunk carrying 200 weight, the trunk still reads and enforces `200 / 300`, while that cargo adds 0 to the vehicle mass.

The mod covers all `VehiclePart` containers on vanilla and modded vehicles. Version 1.1.1 supports ZombieBuddy stable 2.3.2+ (2.x) and BETA 3.0.0-beta1 with its corresponding Java Agent installed. Install either framework, not both. The loader selects the matching JAR automatically. This release is unsigned; allow unsigned mods in ZombieBuddy and approve loading when prompted. In multiplayer, use matching mod and framework versions on the server and clients.

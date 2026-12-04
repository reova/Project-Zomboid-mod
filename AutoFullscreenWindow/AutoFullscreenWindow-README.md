# Auto Fullscreen Window

适用于 Project Zomboid Build 42.20+（Windows）。

这个独立模组在“选项 → 显示 → 分辨率”下方增加“自动全屏（窗口模式）”。它只在普通窗口模式下可选，启用后用 Windows 原生最大化把游戏铺满当前显示器工作区，同时保留标题栏、避开任务栏。

## 构建

Windows 上直接运行：

```powershell
.\build-auto-fullscreen-window.ps1
```

脚本使用 Windows 自带的 .NET Framework C# 编译器生成约 8 KB 的助手，并输出 `AutoFullscreenWindow-B42.zip`。仓库中的 `net8.0-windows` 项目也可用于 IDE 开发和常规 `dotnet build`。

安装与卸载说明见模组目录内的 `README.txt`。

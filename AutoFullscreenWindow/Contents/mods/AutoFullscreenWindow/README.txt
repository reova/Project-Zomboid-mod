Auto Fullscreen Window / 自动全屏窗口
=====================================

适用版本：Project Zomboid Build 42.20+（Windows）

安装：
1. 将 AutoFullscreenWindow 文件夹放到 C:\Users\<用户名>\Zomboid\mods\。
2. 双击模组目录中的“Install Window Helper.cmd”。该操作仅为当前用户添加一个开机启动项，不需要管理员权限。
3. 在游戏“模组”菜单中启用 Auto Fullscreen Window。
4. 打开“选项 → 显示”，将显示模式选为“窗口”，然后启用分辨率下方的“自动全屏（窗口模式）”。
5. 点击“应用”或“接受”。

效果：
- 使用 Windows 原生最大化，自动适配当前显示器、DPI 和任务栏位置。
- 保留顶部窗口标题栏。
- 不覆盖任务栏。
- 全屏或无边框模式下不会生效，设置项也会变为不可用。
- 关闭选项后，助手会把由它管理的最大化窗口还原。

卸载：
1. 双击“Uninstall Window Helper.cmd”。
2. 在游戏中禁用模组，并删除 AutoFullscreenWindow 文件夹。

说明：
Build 42.20 的普通 Lua 模组接口不提供操作系统窗口最大化功能，因此本模组包含一个极小的 Windows 助手。助手只读取游戏和本模组的设置文件，并对标题为 Project Zomboid 的游戏窗口执行最大化/还原；它不修改游戏文件、不联网，也不会激活或抢占前台窗口。

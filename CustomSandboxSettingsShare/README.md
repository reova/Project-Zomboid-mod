# 自定义沙盒设置一键分享 / One-Click Custom Sandbox Settings Share

适用于 Project Zomboid Build 42.20 及以上版本。

## 功能

在创建自定义沙盒世界的设置页面底部增加“导出”和“导入”按钮：

- 导出会读取当前页面上的全部沙盒设置（包括已安装 Mod 添加的设置），在弹出窗口中显示一串可复制文本，不再由 Mod 自动写入剪贴板。
- 弹窗打开时文本会自动全选，直接按 `Ctrl+C` 即可复制；如果选择丢失，可点击“全选文本”后再按 `Ctrl+C`。同时会在 `Zomboid/Lua/CustomSandboxSettingsShare.txt` 保存安全备份。
- 其他玩家把字符串粘贴到导入窗口后，即可一次应用其中所有可用设置。
- 如果字符串包含接收者本地没有安装的 Mod 所添加的选项，这些未知选项会自动跳过，其余设置继续正常导入。
- 同名选项类型不一致、数值越界或内容非法时也只跳过该项，不会中断整个导入。
- 接收者额外安装的 Mod 设置不会被重置，仍保留导入前的当前值。

分享字符串使用 `PZCSS2` 无损字典压缩，并包含格式版本、选项数量和完整性校验；通常可把大型 Mod 配置缩短到原来的很小一部分，并设有 60000 个 ASCII 字符的导出安全上限。复制不完整或被意外修改的字符串会被拒绝，不会导入一半损坏的数据；导入仍兼容旧版 `PZCSS1` 字符串。

## 使用方法

1. 进入“单人游戏 → 自定义沙盒”，按需要调整所有设置。
2. 点击底部“导出”，弹窗打开后直接按 `Ctrl+C`；如果选择丢失，点击“全选文本”再按 `Ctrl+C`，然后把字符串发给其他玩家。
3. 接收者在同一页面点击“导入”，粘贴完整字符串并确认。
4. 查看导入结果统计，然后继续创建世界或另存为自己的沙盒预设。

## 安装

将 `Contents/mods/CustomSandboxSettingsShare` 复制到：

`C:\Users\你的用户名\Zomboid\mods\CustomSandboxSettingsShare`

在 Mod 列表中启用：

`自定义沙盒设置一键分享 / One-Click Custom Sandbox Settings Share`

完全退出并重新进入游戏后生效。

## English

Adds Export and Import buttons to the custom sandbox setup screen. Export shows a validated, selectable string containing every currently available sandbox option, including options registered by installed Mods. The Mod never writes directly to the clipboard; use Ctrl+A and Ctrl+C in the export window. A backup is also saved to `Zomboid/Lua/CustomSandboxSettingsShare.txt`. Import applies known options one by one and safely skips options from Mods that are not installed locally, type mismatches, and invalid values. Extra local options keep their current values.

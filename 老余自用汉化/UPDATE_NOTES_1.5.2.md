# 1.5.2 右键截图遗漏修复

按用户截图补齐Tile Report、Coordinates Report、Seed及Vehicle；资源名、坐标和种子原值保留。

Brush Tool、Ramps、BaseVehicle - Jump及BaseVehicle - Landmine!原本已有译文，本次直接调用右键专用翻译，并在原版render期间临时提供中文显示名称。兼容缓存旧drawText的界面；正常结束或异常退出后均恢复原名称，保留查询、回调及参数。

右键显示替换仅要求简体中文，兼容其他工具开放的调试菜单，不会自动开启调试。其他调试面板仍要求-debug开启。

实际JSON和生产Lua在游戏Kahlua中验证截图8条原文全部通过（包括原生debug=false），原版ISContextMenu.render验证缓存绘制方法及异常恢复通过。版本1.5.2，共3898键。尚未进行游戏窗口画面实测。

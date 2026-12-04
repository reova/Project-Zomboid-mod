# 1.2.0 — 导入光影包的选项汉化

2026-10-02。把提供的光影合集接入老余汉化JAVA版，按当前选中的光影包使用中文显示映射。

合集中的 17 个 OptiFine/Iris 光影包可由 VP 读取，新增 7,286 条补充语言项，覆盖 4,141 个可见选项，另复用包内已有中文。支持分组菜单、选项名称、说明、档位、选项值及滑块显示。光影包文件、着色器代码、内部选项 ID、原始值、配置方案和保存值均保持不变。

支持的提供版本：BSLClassic 10.0、BSL 10.1.8、Bliss 2.1.2、Complementary 4.7.1、Complementary Unbound 5.7.1、EclipseShaders、Faentasy 1.2、Hysteria Universal 1.2.2、Lumina Event Horizon 1.3.9、MakeUp UltraFast 9.5f、Photon 1.3b、Sildur Basic 2.7、Sildur Vibrant 2.02、Sildur Vibrant 1.31 Extreme-VL、Solas 3.7b、Spooklementary 2.0.4、Sundial Lite 1.2.0。

`FakeShades_iterationT` 是 Minecraft 资源包，其布局不符合 VP 当前的光影包读取规则，未将它计入可用光影包或假装完成适配。

自带 `zh_CN.lang` 的光影包会优先使用有效中文，缺失文字由补充表提供。补充表按包名和提供版本区分；同名文字可以按选项 ID 区分。切换光影包、切换语言或重新扫描时，不会使用上一光影包的译文。其它自带简体中文的光影包也可通过相同读取接口使用其中文，缺失中文的其它版本则可能保留原文。

仍保留 725 个 VP 基础汉化键。没有把光影包的程序和贴图打包进本模组，也没有自动安装或改动提供的压缩包。将对应光影包放入 VP 使用的 `Zomboid/viewpoint-shaderpacks` 目录后，在 VP 中重新扫描或重启游戏即可读取。更新 JAVA版后完全退出并重启游戏；若出现审批，按 ZombieBuddy 正常流程批准。

验证：17 个实际包通过 VP 原生解析，4,158 个选项名称和 2,065 个值标签发生有效中文替换；检查下拉和滑块显示、配置方案、原始值和英文语言表不变，中英文切换和字体通过。原有 VP 动态文本、鼠标说明、控件标识与实际界面类验证也通过。尚未逐项实机遍历，未测试所有光影包的渲染兼容性，不将界面汉化等同于运行兼容修复。

审阅记录：`translation_reviews/shader-bundle-20261002.json`；补充表：`translation_sources/ShaderPacks/catalogs`；验证报告：`reports/shader-bundle-20261002`。原包附带的相关许可原文随语言数据保留，光影包名称、品牌与作者归各自原作者所有。

上传暂存保留工坊 ID 3810637496，本次未发布工坊更新。

#!/usr/bin/env python3
"""Generate docs/翻译映射.md from translations/zh_cn.json (deterministic)."""

from __future__ import annotations

import json
import sys
from pathlib import Path


def main(root: Path) -> None:
    data = json.loads((root / "translations/zh_cn.json").read_text(encoding="utf-8"))
    lines = [
        "# ZombieBuddyCN 翻译映射（Java 侧）",
        "",
        "由 `tools/gen_mapping_doc.py` 从 `translations/zh_cn.json` 自动生成。",
        "以下为原模组源码中的精确字符串常量到简体中文的映射；仅替换显示文本，",
        "不改变任何安全/审批逻辑。Mod ID、文件路径、SHA-256、ZBS、`-javaagent`、",
        "`-agentlib` 等技术标记均保持原样。",
        "",
    ]
    for cls in data["classes"]:
        pairs = data["classes"][cls]
        lines.append("## %s" % cls)
        lines.append("")
        if not pairs:
            lines.append("（无文本映射；仅注入 ImGui 中文字形钩子或 Swing 子进程代理钩子）")
            lines.append("")
            continue
        lines.append("| 英文（原字符串常量） | 简体中文 |")
        lines.append("| --- | --- |")
        for en, zh in pairs.items():
            en_esc = en.replace("|", "\\|").replace("\n", "\\n")
            lines.append("| `%s` | %s |" % (en_esc, zh))
        lines.append("")
    out = root / "docs/翻译映射.md"
    out.write_text("\n".join(lines), encoding="utf-8")
    print("mapping doc -> %s" % out)


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve())

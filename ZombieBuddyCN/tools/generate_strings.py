#!/usr/bin/env python3
"""Generate cn/zbcn/agent/Strings.java from translations/zh_cn.json.

The JSON is the single source of truth for the Java-side translation table.
Only display strings are listed; keys are exact string constants from the
original ZombieBuddy sources (MIT, (c) Zed). This script never touches the
private signing key and only writes under the project build directory.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path


def _java_string(s: str) -> str:
    out = []
    for ch in s:
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif ord(ch) < 0x20 or ord(ch) > 0x7E:
            out.append("\\u%04x" % ord(ch))
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def generate(table_path: Path, out_path: Path) -> None:
    data = json.loads(table_path.read_text(encoding="utf-8"))
    classes = data.get("classes", {})
    lines = [
        "// GENERATED FILE - do not edit by hand.",
        "// Source: translations/zh_cn.json (tools/generate_strings.py).",
        "// Maps exact display-string constants from the original ZombieBuddy",
        "// sources (MIT, (c) Zed) to Simplified Chinese. Display text only;",
        "// no security/approval logic is altered.",
        "package cn.zbcn.agent;",
        "",
        "import java.util.Map;",
        "",
        "public final class Strings {",
        "    private Strings() {}",
        "",
        "    private static final Map<String, Map<String, String>> TABLE = Map.ofEntries(",
    ]
    entries = []
    for cls in classes:
        pairs = []
        for en, zh in classes[cls].items():
            pairs.append("        Map.entry(%s, %s)" % (_java_string(en), _java_string(zh)))
        if pairs:
            entries.append(
                "        Map.entry(%s, Map.ofEntries(\n%s\n        ))"
                % (_java_string(cls), ",\n".join(pairs))
            )
        else:
            entries.append("        Map.entry(%s, Map.of())" % _java_string(cls))
    lines.append(",\n".join(entries))
    lines.extend(
        [
            "    );",
            "",
            "    public static Map<String, String> forClass(String className) {",
            "        return TABLE.getOrDefault(className, Map.of());",
            "    }",
            "",
            "    public static int classCount() {",
            "        return TABLE.size();",
            "    }",
            "}",
            "",
        ]
    )
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n".join(lines), encoding="utf-8")
    total = sum(len(v) for v in classes.values())
    print("Strings.java generated: %d classes, %d entries -> %s" % (len(classes), total, out_path))


def main() -> None:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()
    table = root / "translations" / "zh_cn.json"
    out = root / "build" / "generated" / "java" / "cn" / "zbcn" / "agent" / "Strings.java"
    generate(table, out)


if __name__ == "__main__":
    main()

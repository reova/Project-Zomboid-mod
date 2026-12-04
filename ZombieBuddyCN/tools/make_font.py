#!/usr/bin/env python3
"""Build a small CJK-capable TrueType subset for the ImGui approval dialog.

Downloads the OFL-licensed Noto Sans SC variable font from the google/fonts
repository, instantiates it at weight 400, and subsets it to:
  - printable ASCII,
  - GB2312 level-1 (the 3755 most common simplified Chinese characters),
  - all characters used by our own translations,
  - common CJK punctuation.

stb_truetype (used by ImGui) requires TrueType (glyf) outlines, so the output
stays a TTF. Network is only needed when the cached build artifact is absent.
"""

from __future__ import annotations

import json
import sys
import urllib.request
from pathlib import Path

FONT_URL = "https://github.com/google/fonts/raw/main/ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf"


def collect_chars(project_root: Path) -> list[str]:
    chars: set[str] = set()
    for cp in range(0x20, 0x7F):
        chars.add(chr(cp))
    # CJK punctuation / full-width forms commonly used in translations.
    chars.update("，。、；：？！“”‘’（）【】《》〈〉—…·～　")
    # GB2312 level-1 (0xB0A1..0xF7FE decodes to the 3755 common Hanzi).
    for b1 in range(0xB0, 0xF8):
        for b2 in range(0xA1, 0xFF):
            try:
                chars.add(bytes([b1, b2]).decode("gb2312"))
            except (UnicodeDecodeError, LookupError):
                pass
    # Characters used by our own strings (translation JSON + Lua files).
    for rel in ("translations/zh_cn.json",):
        p = project_root / rel
        if p.is_file():
            chars.update(p.read_text(encoding="utf-8"))
    lua_dir = project_root / "Contents/mods/ZombieBuddyCN"
    for p in lua_dir.rglob("*.lua"):
        chars.update(p.read_text(encoding="utf-8"))
    for p in lua_dir.rglob("UI_CN.*"):
        chars.update(p.read_text(encoding="utf-8"))
    return sorted(chars)


def main(project_root: str) -> None:
    root = Path(project_root).resolve()
    gen = root / "build" / "generated" / "fonts"
    gen.mkdir(parents=True, exist_ok=True)
    out = gen / "NotoSansSC-subset.ttf"
    text_file = gen / "charset.txt"
    chars = collect_chars(root)
    text_file.write_text("".join(chars), encoding="utf-8")

    if not out.is_file() or out.stat().st_size == 0:
        regular = gen / "NotoSansSC-Regular.ttf"
        if not regular.is_file():
            variable = gen / "NotoSansSC[wght].ttf"
            print("downloading Noto Sans SC variable font ...")
            urllib.request.urlretrieve(FONT_URL, variable)
            print("instantiating wght=400 ...")
            from fontTools.ttLib import TTFont
            from fontTools.varLib import instancer

            font = TTFont(variable)
            instancer.instantiateVariableFont(font, {"wght": 400}, inplace=True)
            font.save(regular)
            variable.unlink(missing_ok=True)

    print("subsetting ...")
    from fontTools import subset

    args = [
        str(gen / "NotoSansSC-Regular.ttf"),
        f"--text-file={text_file}",
        f"--output-file={out}",
        "--layout-features=",
        "--name-IDs=1,2,3,4,6",
        "--name-legacy",
        "--notdef-glyph",
        "--notdef-outline",
        "--recommended-glyphs",
    ]
    subset.main(args)
    print("font subset ready: %s (%.1f KiB)" % (out, out.stat().st_size / 1024))


if __name__ == "__main__":
    main(sys.argv[1])

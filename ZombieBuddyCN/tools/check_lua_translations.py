#!/usr/bin/env python3
"""Validate CN Lua translations against every supported ZombieBuddy release."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path


def parse_txt(path: Path) -> dict[str, str]:
    text = path.read_text(encoding="utf-8")
    out: dict[str, str] = {}
    # UI_XX = { "KEY" = "value", ... } with Lua ".." concatenation lines.
    joined = re.sub(r"\s*\.\.\s*", "", text)  # join adjacent quoted fragments
    for m in re.finditer(r'([A-Za-z0-9_]+)\s*=\s*("(?:[^"\\]|\\.)*"(?:\s*"(?:[^"\\]|\\.)*")*)', joined):
        fragments = re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(2))
        out[m.group(1)] = "".join(fragments)
    return out


def parse_json(path: Path) -> dict[str, str]:
    return json.loads(path.read_text(encoding="utf-8"))


def has_cjk(s: str) -> bool:
    return any("\u4e00" <= ch <= "\u9fff" for ch in s)


def check(name: str, cn: dict[str, str], en: dict[str, str], placeholders: list[str]) -> None:
    missing = [k for k in en if k not in cn]
    if missing:
        raise SystemExit("%s: missing CN keys: %s" % (name, missing))
    for k, v in cn.items():
        if k not in en:
            continue
        if not v.strip():
            raise SystemExit("%s: empty value for %s" % (name, k))
        if not has_cjk(v):
            raise SystemExit("%s: value for %s has no CJK characters" % (name, k))
        for ph in placeholders:
            if ph in en[k]:
                if en[k].count(ph) != v.count(ph):
                    raise SystemExit(
                        "%s: placeholder %s count mismatch for %s (en=%d, cn=%d)"
                        % (name, ph, k, en[k].count(ph), v.count(ph))
                    )
    print("%s: %d CN keys OK (required %d)" % (name, len(cn), len(en)))


def check_exact(name: str, cn: dict[str, str], en: dict[str, str], placeholders: list[str]) -> None:
    """A distributed CN file must exactly cover the supported-version key union."""
    if set(cn.keys()) != set(en.keys()):
        missing = sorted(set(en) - set(cn))
        extra = sorted(set(cn) - set(en))
        raise SystemExit("%s: key set mismatch (missing=%s, extra=%s)" % (name, missing, extra))
    check(name, cn, en, placeholders)


def merge_tables(label: str, tables: list[tuple[str, dict[str, str]]]) -> dict[str, str]:
    """Merge upstream tables, refusing ambiguous keys whose English value changed."""
    merged: dict[str, str] = {}
    origins: dict[str, str] = {}
    for source, table in tables:
        for key, value in table.items():
            if key in merged and merged[key] != value:
                raise SystemExit(
                    "%s: conflicting upstream value for %s (%s vs %s)"
                    % (label, key, origins[key], source)
                )
            merged[key] = value
            origins[key] = source
    return merged


def main(project_arg: str, *zb_args: str) -> None:
    if not zb_args:
        raise SystemExit("provide at least one ZombieBuddy workshop mod root")

    project = Path(project_arg).resolve()
    cn_dir = project / "Contents/mods/ZombieBuddyCN/common/media/lua/shared/Translate/CN"
    upstreams = [Path(arg).resolve() for arg in zb_args]
    en_txt = merge_tables(
        "UI_EN.txt",
        [
            (str(zb), parse_txt(zb / "common/media/lua/shared/Translate/EN/UI_EN.txt"))
            for zb in upstreams
        ],
    )
    en_json = merge_tables(
        "UI.json",
        [
            (str(zb), parse_json(zb / "common/media/lua/shared/Translate/EN/UI.json"))
            for zb in upstreams
        ],
    )
    for key, value in en_txt.items():
        if en_json.get(key) != value:
            raise SystemExit("upstream UI_EN.txt disagrees with UI.json for %s" % key)
    cn_txt = parse_txt(cn_dir / "UI_CN.txt")
    cn_json = parse_json(cn_dir / "UI.json")          # B42 standard file
    cn_json_alt = parse_json(cn_dir / "UI_CN.json")   # B41-style compatibility copy

    # UI_EN.txt is an incomplete legacy upstream table. The distributed B41
    # file intentionally covers the full JSON union so B41 also receives every
    # option label introduced by supported releases.
    check_exact("UI_CN.txt", cn_txt, en_json, ["%1", "%2", "%3", "%4"])
    check_exact("UI.json", cn_json, en_json, ["%1", "%2", "%3", "%4"])
    check_exact("UI_CN.json", cn_json_alt, en_json, ["%1", "%2", "%3", "%4"])
    if cn_json != cn_json_alt:
        raise SystemExit("UI.json and UI_CN.json must contain identical translations")

    # Markup sanity for the rich-text install dialogs.
    for key in ("UI_ZB_Install_Windows", "UI_ZB_Install_Unix"):
        for fmt, table in (("txt", cn_txt), ("UI.json", cn_json), ("UI_CN.json", cn_json_alt)):
            if key not in table:
                continue
            v = table[key]
            for tag in ("<H1>", "<H2>", "<TEXT>", "<LINE>", "<INDENT:", "<IMAGECENTRE:SCREENSHOT_PLACEHOLDER>"):
                if tag in en_json[key] and tag not in v:
                    raise SystemExit("%s: missing markup %s in %s[%s]" % (fmt, tag, key, fmt))
            for marker in ("ZombieBuddyInstaller.exe", "-agentlib:zbNative", "-javaagent:ZombieBuddy.jar"):
                if marker in en_json[key] and marker not in v:
                    raise SystemExit("%s: technical marker %s lost in %s" % (fmt, marker, key))
    versions = []
    for zb in upstreams:
        version_file = zb / "java/VERSION"
        version = version_file.read_text(encoding="utf-8").strip() if version_file.is_file() else "unknown"
        versions.append("%s (%s)" % (version, zb))
    print("markup/technical markers OK")
    print("supported upstreams: " + "; ".join(versions))


if __name__ == "__main__":
    main(sys.argv[1], *sys.argv[2:])

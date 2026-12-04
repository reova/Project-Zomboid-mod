#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""从实时 Workshop 目录刷新 tests/test_data 快照（可选的外部对比数据）。

完全由 mod_manifest.json 驱动：遍历全部目标，按各目标 enSources 配置提取
EN 键（支持 txt/json；无 EN 翻译文件的目标使用 manifest 的 enKeys），写入各自
enSnapshot；同时刷新统一汉化 / 栀子汉化键快照、sandbox-options 结构校验与
所有涉及 Workshop 目录的文件哈希快照。新增目标只需改 manifest，不改本脚本。
"""

from __future__ import annotations

import argparse
import sys
from datetime import datetime, timezone
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from translation_common import (  # noqa: E402
    DEFAULT_WORKSHOP_ROOT,
    TEXT_SUFFIXES,
    dump_json,
    extract_keys,
    find_cn_dirs,
    hash_files,
    load_json,
    load_manifest,
    load_mod_options_combo_values,
    load_mod_options_option_texts,
    load_mod_options_row_texts,
    parse_sandbox_options,
    sandbox_required_keys,
    scan_cn_json_keys,
)

TEST_DATA = ROOT / "tests" / "test_data"
UNIFIED_SNAPSHOT = TEST_DATA / "unified_keys.json"
GARDENIA_SNAPSHOT = TEST_DATA / "gardenia_keys.json"
WORKSHOP_SNAPSHOT = TEST_DATA / "workshop_files.sha256.json"


def fail(msg):
    raise SystemExit(f"[snapshot] {msg}")


def group_keys(target_workshop_root, group):
    root = target_workshop_root / group["root"]
    fmt = group.get("format", "txt")
    keys = []
    for fname in group["files"]:
        p = root / fname
        if not p.is_file():
            fail(f"EN 来源文件不存在: {p}")
        keys += extract_keys(p, fmt)
    return sorted(set(keys))


def gen_en_snapshot(workshop_root, tname, tmeta):
    """按 manifest enSources 配置提取 EN 键；等价分支必须与主来源键一致。"""
    if "enKeys" in tmeta:
        keys = sorted(set(tmeta["enKeys"]))
        if len(keys) != len(tmeta["enKeys"]):
            fail(f"{tname}: manifest enKeys 含重复项")
        return {
            "generated_from": "manifest-enKeys",
            "sources": [
                {"label": "sandbox-options-derived", "root": tmeta.get("sandboxOptions", ""), "files": [], "format": "keys"}
            ],
            "count": len(keys),
            "keys": keys,
        }
    groups = tmeta.get("enSources")
    if not groups:
        fail(f"{tname}: manifest 缺少 enSources / enKeys 配置")
    target_root = workshop_root / tmeta["workshopId"]
    per_group = [group_keys(target_root, g) for g in groups]
    base = per_group[0]
    for g, keys in zip(groups[1:], per_group[1:]):
        if keys != base:
            fail(f"{tname}: EN 来源组 {g['label']} 与主来源键不一致")
    return {
        "generated_from": str(workshop_root / tmeta["workshopId"]),
        "sources": [
            {"label": g["label"], "root": g["root"], "files": g["files"], "format": g.get("format", "txt")}
            for g in groups
        ],
        "count": len(base),
        "keys": base,
    }


def gen_translation_snapshot(mod_root, label):
    cn_dirs = find_cn_dirs(mod_root)
    if not cn_dirs:
        fail(f"{label}目录未找到 CN 翻译: {mod_root}")
    keys = set().union(*[scan_cn_json_keys(d) for d in cn_dirs])
    return {
        "generated_from": str(mod_root),
        "scanned_dirs": [str(d.relative_to(mod_root)) for d in cn_dirs],
        "count": len(keys),
        "keys": sorted(keys),
    }


def check_sandbox_options(workshop_root, tname, tmeta):
    """sandbox-options 推导的必需键必须被 EN 快照键 + 覆盖声明兜住。"""
    so_path = tmeta.get("sandboxOptions")
    if not so_path:
        return
    so = workshop_root / tmeta["workshopId"] / so_path
    if not so.is_file():
        fail(f"{tname}: sandboxOptions 不存在: {so}")
    required = sandbox_required_keys(parse_sandbox_options(so))
    snap = ROOT / tmeta["enSnapshot"]
    en_keys = set(load_json(snap).get("keys", [])) if snap.exists() else set()
    covered = (
        en_keys
        | set(tmeta.get("coveredByUnified", []))
        | set(tmeta.get("coveredByTargetCn", []))
        | set(tmeta.get("coveredByGardenia", []))
        | set(tmeta.get("allowedExtraKeys", []))
    )
    uncovered = sorted(required - covered)
    if uncovered:
        fail(f"{tname}: sandbox-options 要求但 EN/覆盖声明未包含的键: {uncovered}")
    print(f"[snapshot] {tname} sandbox-options 校验通过（{len(required)} 个必需键）")


def gen_workshop_snapshot(workshop_root, workshop_ids, unified_id, gardenia_id):
    workshops = {}
    for wid in sorted(workshop_ids):
        root = workshop_root / wid
        if not root.is_dir():
            fail(f"Workshop 根不存在: {root}")
        if wid in (unified_id, gardenia_id):
            files = hash_files(root, suffixes=TEXT_SUFFIXES)
            scope = "文本配置 (.info/.txt/.lua/.json)"
        else:
            files = hash_files(root)
            scope = "全部文件"
        workshops[wid] = {"scope": scope, "file_count": len(files), "files": files}
    return {
        "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "workshops": workshops,
    }


def main():
    ap = argparse.ArgumentParser(description="刷新老余自用汉化的测试快照")
    ap.add_argument("--workshop-root", default=str(DEFAULT_WORKSHOP_ROOT), help="Steam Workshop content 根目录")
    ap.add_argument(
        "--target",
        action="append",
        help="只刷新指定 manifest 目标的 EN 与 Workshop 哈希快照；可重复使用",
    )
    ap.add_argument(
        "--workshop-id",
        action="append",
        help="只刷新指定 Workshop ID 的文件哈希快照；可与 --target 同用",
    )
    args = ap.parse_args()
    workshop_root = Path(args.workshop_root)
    if not workshop_root.is_dir():
        fail(f"Workshop 根不存在: {workshop_root}")

    try:
        manifest = load_manifest(ROOT)
    except ValueError as e:
        fail(str(e))
    targets = manifest["targets"]
    unified = manifest["unified"]
    gardenia = manifest.get("gardenia")
    try:
        mod_options_combo_values = load_mod_options_combo_values(ROOT)
        mod_options_option_texts = load_mod_options_option_texts(ROOT)
        mod_options_row_texts = load_mod_options_row_texts(ROOT)
    except ValueError as e:
        fail(str(e))

    selected_names = args.target or ([] if args.workshop_id else list(targets))
    unknown_targets = sorted(set(selected_names) - set(targets))
    if unknown_targets:
        fail(f"未知目标: {unknown_targets}")

    for tname in selected_names:
        tmeta = targets[tname]
        snap = gen_en_snapshot(workshop_root, tname, tmeta)
        out = ROOT / tmeta["enSnapshot"]
        dump_json(out, snap)
        print(f"[snapshot] {tname} EN 键: {snap['count']} 个 -> {out.name}")
        check_sandbox_options(workshop_root, tname, tmeta)

    if args.target or args.workshop_id:
        gardenia_id = gardenia["workshopId"] if gardenia else None
        selected_ids = {targets[name]["workshopId"] for name in selected_names if not targets[name].get("localSource")}
        selected_ids.update(args.workshop_id or [])
        delta = gen_workshop_snapshot(workshop_root, selected_ids, unified["workshopId"], gardenia_id)
        if WORKSHOP_SNAPSHOT.exists():
            ws = load_json(WORKSHOP_SNAPSHOT)
        else:
            ws = {"generated_at": delta["generated_at"], "workshops": {}}
        ws["generated_at"] = delta["generated_at"]
        ws.setdefault("workshops", {}).update(delta["workshops"])
        dump_json(WORKSHOP_SNAPSHOT, ws)
        counts = ", ".join(
            f"{wid}: {delta['workshops'][wid]['file_count']}" for wid in sorted(selected_ids)
        )
        print(f"[snapshot] 指定 Workshop 文件: {counts} -> {WORKSHOP_SNAPSHOT.name}")
        return

    unified_mod = workshop_root / unified["workshopId"] / unified["modDir"]
    uni = gen_translation_snapshot(unified_mod, "统一汉化")
    dump_json(UNIFIED_SNAPSHOT, uni)
    print(f"[snapshot] 统一汉化键: {uni['count']} 个 -> {UNIFIED_SNAPSHOT.name}")

    gardenia_id = gardenia["workshopId"] if gardenia else None
    if gardenia:
        gardenia_mod = workshop_root / gardenia["workshopId"] / gardenia["modDir"]
        gar = gen_translation_snapshot(gardenia_mod, "栀子汉化")
        dump_json(GARDENIA_SNAPSHOT, gar)
        print(f"[snapshot] 栀子汉化键: {gar['count']} 个 -> {GARDENIA_SNAPSHOT.name}")

    workshop_ids = {t["workshopId"] for t in targets.values() if not t.get("localSource")} | {unified["workshopId"]}
    workshop_ids |= {group["workshopId"] for group in mod_options_combo_values}
    workshop_ids |= {entry["workshopId"] for entry in mod_options_option_texts}
    workshop_ids |= {entry["workshopId"] for entry in mod_options_row_texts}
    if gardenia_id:
        workshop_ids.add(gardenia_id)
    ws = gen_workshop_snapshot(workshop_root, workshop_ids, unified["workshopId"], gardenia_id)
    dump_json(WORKSHOP_SNAPSHOT, ws)
    counts = ", ".join(f"{wid}: {ws['workshops'][wid]['file_count']}" for wid in sorted(workshop_ids))
    print(f"[snapshot] Workshop 文件: {counts} -> {WORKSHOP_SNAPSHOT.name}")


if __name__ == "__main__":
    main()

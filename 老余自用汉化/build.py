#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""老余自用汉化：把 translation_sources 严格合并为 Contents 分类 JSON，并生成 mod.info。

规则（全部由 mod_manifest.json 驱动）:
  - 分类动态发现：每个 target 的 sourceDir 下所有 *.json 都是分类，取并集输出。
  - 重复键一律拒绝：文件内重复（严格 JSON 解析）、同目标跨分类、跨目标。
  - 每个目标的 EN 键必须被源完整覆盖（coveredByUnified / coveredByTargetCn 声明的
    键由统一汉化或目标自带 CN 承担，不写入本 Mod），额外键必须在 allowedExtraKeys 中声明。
  - 键数必须与 manifest 的 expectedTotal / expectedCategoryCounts 一致。
  - 与统一汉化键重叠直接失败；与栀子汉化仅允许显式声明且实时值仍为英文的覆盖。
  - enforceLoadOrder=false 时不生成前置、后置声明；翻译覆盖检查仍保留。
"""

from __future__ import annotations

import argparse
import re
import shutil
import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / "tools"))
from translation_common import (  # noqa: E402
    DEFAULT_WORKSHOP_ROOT,
    MOD_ID,
    MOD_NAME,
    dump_json,
    find_cn_dirs,
    find_duplicate_keys,
    is_chinese_text,
    load_json,
    load_manifest,
    load_mod_options_combo_values,
    load_mod_options_option_texts,
    load_mod_options_row_texts,
    load_mod_options_titles,
    merge_sources,
    mod_options_generated_translations,
    parse_sandbox_options,
    read_target_sources,
    sandbox_required_keys,
    scan_cn_json_keys,
    scan_cn_json_values,
    source_categories,
    render_mod_options_titles_lua,
)


def fail(msg):
    raise SystemExit(f"[build] {msg}")


def main():
    ap = argparse.ArgumentParser(description="构建老余自用汉化 Contents")
    ap.add_argument("--workshop-root", default=str(DEFAULT_WORKSHOP_ROOT), help="Steam Workshop content 根目录")
    ap.add_argument("--no-unified-check", action="store_true", help="跳过统一汉化交集检查（不推荐）")
    ap.add_argument(
        "--live-target",
        action="append",
        dest="live_targets",
        help="仅对指定 manifest 目标执行实时 sandbox-options 结构检查；可重复指定",
    )
    args = ap.parse_args()

    try:
        manifest = load_manifest(ROOT)
    except ValueError as e:
        fail(str(e))
    mod = manifest["mod"]
    targets = manifest["targets"]
    unified = manifest["unified"]
    gardenia = manifest.get("gardenia")
    workshop_root = Path(args.workshop_root)
    live_targets = set(args.live_targets or targets)
    unknown_live_targets = sorted(live_targets - set(targets))
    if unknown_live_targets:
        fail(f"未知的 --live-target: {unknown_live_targets}")
    unified_mod = workshop_root / unified["workshopId"] / unified["modDir"]
    gardenia_mod = workshop_root / gardenia["workshopId"] / gardenia["modDir"] if gardenia else None

    try:
        mod_options_titles = load_mod_options_titles(ROOT)
        mod_options_combo_values = load_mod_options_combo_values(ROOT)
        mod_options_option_texts = load_mod_options_option_texts(ROOT)
        mod_options_row_texts = load_mod_options_row_texts(ROOT)
        mod_options_translations = mod_options_generated_translations(
            mod_options_titles,
            mod_options_combo_values,
            mod_options_option_texts,
            mod_options_row_texts,
        )
    except ValueError as e:
        fail(str(e))

    try:
        sources = read_target_sources(ROOT, targets)
    except ValueError as e:
        fail(str(e))

    # 1) 重复键：文件内（严格 JSON）已拒绝；这里查同目标跨分类与跨目标
    dups = find_duplicate_keys(sources)
    if dups:
        fail("重复键: " + "；".join(dups))

    # 2) 每个目标：EN 覆盖率（扣除 coveredByUnified/coveredByTargetCn/coveredByGardenia）、
    #    额外键白名单、期望键数、分类一致性
    expected_total = 0
    uni_snapshot = load_json(ROOT / "tests" / "test_data" / "unified_keys.json")
    uni_known = set(uni_snapshot.get("keys", []))
    gar_snapshot = (
        load_json(ROOT / "tests" / "test_data" / "gardenia_keys.json")
        if (ROOT / "tests" / "test_data" / "gardenia_keys.json").exists()
        else {"keys": []}
    )
    gar_known = set(gar_snapshot.get("keys", []))
    supplement_keys = {key for cats in sources.values() for values in cats.values() for key in values}
    for tname, tmeta in targets.items():
        snap = load_json(ROOT / tmeta["enSnapshot"])
        en_keys = list(snap.get("keys", []))
        if len(en_keys) != snap.get("count") or len(set(en_keys)) != len(en_keys):
            fail(f"{tname} 的 EN 快照不合法")
        cbu = set(tmeta.get("coveredByUnified", []))
        cbt = set(tmeta.get("coveredByTargetCn", []))
        cbg = set(tmeta.get("coveredByGardenia", []))
        cbs = set(tmeta.get("coveredBySupplement", []))
        excluded_en = tmeta.get("excludedEnKeys", {})
        if not cbs <= set(en_keys) or not cbs <= supplement_keys:
            fail(f"{tname} 补充目标覆盖声明缺少实际译文")
        if not set(excluded_en) <= set(en_keys) or any(not reason for reason in excluded_en.values()):
            fail(f"{tname} EN排除声明缺少来源键或理由")
        og = set(tmeta.get("overridesGardeniaEnglishResidual", []))
        if not cbu <= set(en_keys):
            fail(f"{tname} coveredByUnified 含快照外键: {sorted(cbu - set(en_keys))}")
        if not cbt <= set(en_keys):
            fail(f"{tname} coveredByTargetCn 含快照外键: {sorted(cbt - set(en_keys))}")
        if not cbg <= set(en_keys):
            fail(f"{tname} coveredByGardenia 含快照外键: {sorted(cbg - set(en_keys))}")
        if not og <= set(en_keys):
            fail(f"{tname} overridesGardeniaEnglishResidual 含快照外键: {sorted(og - set(en_keys))}")
        bad_cbu = cbu - uni_known
        if bad_cbu:
            fail(f"{tname} coveredByUnified 未在统一汉化快照中: {sorted(bad_cbu)}")
        bad_cbg = cbg - gar_known
        if bad_cbg:
            fail(f"{tname} coveredByGardenia 未在栀子汉化快照中: {sorted(bad_cbg)}")
        tkeys = set().union(*[set(d) for d in sources[tname].values()])
        bad_og = og - gar_known
        if bad_og:
            fail(f"{tname} 英文残留覆盖键未在栀子汉化快照中: {sorted(bad_og)}")
        if not og <= tkeys:
            fail(f"{tname} 英文残留覆盖键未全部写入本模组源: {sorted(og - tkeys)}")
        if og & (cbu | cbt | cbg):
            fail(f"{tname} 英文残留覆盖键与普通覆盖声明重叠")
        source_values = {k: v for data in sources[tname].values() for k, v in data.items()}
        bad_og_cn = sorted(
            k for k in og if not re.search(r"[\u3400-\u9fff]", source_values.get(k, ""))
        )
        if bad_og_cn:
            fail(f"{tname} 英文残留覆盖译文不含中文: {bad_og_cn}")
        if (cbs | set(excluded_en)) & tkeys:
            fail(f"{tname} 自有源与补充覆盖/排除声明重复")
        need = set(en_keys) - cbu - cbt - cbg - cbs - set(excluded_en)
        missing = sorted(need - tkeys)
        if missing:
            fail(f"{tname} 缺少 EN 键: {missing}")
        allowed = set(tmeta.get("allowedExtraKeys", []))
        extras = sorted(tkeys - set(en_keys))
        disallowed = sorted(e for e in extras if e not in allowed)
        if disallowed:
            fail(f"{tname} 含未声明的新增键: {disallowed}")

        expect = tmeta.get("expectedCategoryCounts", {})
        if set(expect) != set(sources[tname]):
            fail(f"{tname} expectedCategoryCounts 必须覆盖全部源分类: {sorted(set(expect) ^ set(sources[tname]))}")
        for cat, data in sources[tname].items():
            want = expect.get(cat)
            if want is not None and len(data) != want:
                fail(f"{tname} 分类 {cat} 期望 {want} 键，实际 {len(data)}")
        total = sum(len(d) for d in sources[tname].values())
        if tmeta.get("expectedTotal") is not None and total != tmeta["expectedTotal"]:
            fail(f"{tname} 期望总键数 {tmeta['expectedTotal']}，实际 {total}")
        expected_total += total

    # 2.5) 沙盒结构：sandbox-options 推导的必需键必须被 EN 键 + 覆盖声明兜住
    for tname, tmeta in targets.items():
        if tname not in live_targets:
            continue
        so_path = tmeta.get("sandboxOptions")
        if not so_path:
            continue
        so = workshop_root / tmeta["workshopId"] / so_path
        if not so.is_file():
            fail(f"{tname} sandboxOptions 不存在: {so}")
        required = sandbox_required_keys(parse_sandbox_options(so))
        covered = (
            set(load_json(ROOT / tmeta["enSnapshot"]).get("keys", []))
            | set(tmeta.get("coveredByUnified", []))
            | set(tmeta.get("coveredByTargetCn", []))
            | set(tmeta.get("coveredByGardenia", []))
            | set(tmeta.get("allowedExtraKeys", []))
        )
        uncovered = sorted(required - covered)
        if uncovered:
            fail(f"{tname} sandbox-options 要求但 EN/覆盖声明未包含的键: {uncovered}")

    # 3) 加载顺序：若覆盖栀子英文残留则后于栀子，否则先于栀子。
    enforce_order = mod.get("enforceLoadOrder", True)
    need_before = {t["modId"] for t in targets.values() if t.get("loadModBeforeTarget")} if enforce_order else set()
    if enforce_order:
        need_before.add(unified["modId"])
    need_after = {
        t["modId"]
        for t in targets.values()
        if enforce_order and (t.get("overrideTargetCn") or t.get("loadModAfterTarget"))
    }
    gardenia_overrides = set().union(
        *[set(t.get("overridesGardeniaEnglishResidual", [])) for t in targets.values()]
    )
    if gardenia and enforce_order:
        if gardenia_overrides:
            need_after.add(gardenia["modId"])
        else:
            need_before.add(gardenia["modId"])
    before = set(mod["loadModBefore"])
    after = set(mod.get("loadModAfter", []))
    extra_before = sorted(before - need_before)
    missing_before = sorted(need_before - before)
    extra_after = sorted(after - need_after)
    missing_after = sorted(need_after - after)
    if missing_before or missing_after or extra_before or extra_after:
        fail(
            "加载顺序与派生集合不一致: "
            + " ".join(
                [
                    f"loadModBefore 缺 {missing_before}" if missing_before else "",
                    f"loadModBefore 多 {extra_before}" if extra_before else "",
                    f"loadModAfter 缺 {missing_after}" if missing_after else "",
                    f"loadModAfter 多 {extra_after}" if extra_after else "",
                ]
            ).strip()
        )
    conflict = before & after
    if conflict:
        fail(f"同一目标同时出现在 loadModBefore 与 loadModAfter: {sorted(conflict)}")

    merged = merge_sources(sources)
    generated_overlap = sorted(set(merged.get("UI", {})) & set(mod_options_translations))
    if generated_overlap:
        fail(f"模组选项私有翻译键与普通源重复: {generated_overlap}")
    merged.setdefault("UI", {}).update(mod_options_translations)
    cats = source_categories(sources)
    if "UI" not in cats:
        cats.append("UI")
        cats.sort()
    all_keys = set().union(*[set(v) for v in merged.values()])

    # 4) 统一汉化零交集；栀子汉化仅允许显式英文残留覆盖。
    snapshot_path = ROOT / "tests" / "test_data" / "unified_keys.json"
    if snapshot_path.exists():
        known = set(load_json(snapshot_path).get("keys", []))
        overlap = sorted(all_keys & known)
        if overlap:
            fail(f"与统一汉化快照重叠的键: {overlap}（请移除重叠词条，或确认后刷新快照）")
    if not args.no_unified_check:
        if unified_mod.is_dir():
            live = set().union(*[scan_cn_json_keys(d) for d in find_cn_dirs(unified_mod)])
            overlap = sorted(all_keys & live)
            if overlap:
                fail(f"与当前统一汉化（实时目录）重叠的键: {overlap}")
            if snapshot_path.exists() and set(load_json(snapshot_path).get("keys", [])) != live:
                print("[build] 提示：统一汉化快照与实时目录不一致，请运行 tools/update_snapshots.py 刷新。", file=sys.stderr)
        if gardenia_mod is not None and gardenia_mod.is_dir():
            gar_live_values = {}
            for d in find_cn_dirs(gardenia_mod):
                gar_live_values.update(scan_cn_json_values(d))
            gar_live = set(gar_live_values)
            overlap = sorted(all_keys & gar_live)
            if set(overlap) != gardenia_overrides:
                fail(
                    "与当前栀子汉化（实时目录）的交集不符合英文残留白名单: "
                    f"非预期 {sorted(set(overlap) - gardenia_overrides)}，"
                    f"缺失 {sorted(gardenia_overrides - set(overlap))}"
                )
            bad_residuals = sorted(
                k
                for k in gardenia_overrides
                if re.search(r"[\u3400-\u9fff]", gar_live_values.get(k, ""))
                or not re.search(r"[A-Za-z]", gar_live_values.get(k, ""))
            )
            if bad_residuals:
                fail(f"栀子英文残留白名单中已有非英文值: {bad_residuals}")
            gar_snap_path = ROOT / "tests" / "test_data" / "gardenia_keys.json"
            if gar_snap_path.exists() and set(load_json(gar_snap_path).get("keys", [])) != gar_live:
                print("[build] 提示：栀子汉化快照与实时目录不一致，请运行 tools/update_snapshots.py 刷新。", file=sys.stderr)

    # 5) 写入生产文件（重建 CN 目录，避免残留过期分类）
    mod_dir = ROOT / "Contents" / "mods" / MOD_ID
    cn_dir = mod_dir / "common" / "media" / "lua" / "shared" / "Translate" / "CN"
    resolved = cn_dir.resolve()
    if (mod_dir / "common").resolve() not in resolved.parents:
        fail(f"拒绝清理非预期路径: {resolved}")
    if cn_dir.exists():
        shutil.rmtree(cn_dir)
    cn_dir.mkdir(parents=True, exist_ok=True)
    for cat in cats:
        dump_json(cn_dir / f"{cat}.json", merged[cat])

    client_lua = mod_dir / "common" / "media" / "lua" / "client" / "LaoYu_ModOptionsTitles.lua"
    client_lua.parent.mkdir(parents=True, exist_ok=True)
    client_lua.write_text(
        render_mod_options_titles_lua(
            mod_options_titles,
            mod_options_combo_values,
            mod_options_option_texts,
            mod_options_row_texts,
        ),
        encoding="utf-8",
        newline="\n",
    )

    info_lines = [
        f"name={mod['name']}",
        f"id={mod['id']}",
        f"description={mod['description']}",
        f"modversion={mod['modversion']}",
        f"versionMin={mod['versionMin']}",
    ]
    if enforce_order and mod.get("loadModBefore"):
        info_lines.append(f"loadModBefore={','.join(mod['loadModBefore'])}")
    if enforce_order and mod.get("loadModAfter"):
        info_lines.append(f"loadModAfter={','.join(mod['loadModAfter'])}")
    for layer in ("42", "common"):
        p = mod_dir / layer / "mod.info"
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text("\n".join(info_lines) + "\n", encoding="utf-8", newline="\n")

    note = mod_dir / "说明.txt"
    target_list = "、".join(t["displayName"] for t in targets.values())
    note.write_text(
        "老余自用汉化：面向《僵尸毁灭工程》42.20 的聚合模组汉化。\n"
        f"当前支持：{target_list}。\n"
        f"另补充“模组选项”硬编码标题 {len(mod_options_titles)} 个、"
        f"选项字段 {len(mod_options_option_texts)} 组及布局行 {len(mod_options_row_texts)} 组，仅在简体中文下生效。\n"
        "本模组不重复覆盖《统一模组汉化》《栀子汉化》已有有效中文；"
        "仅补充明确记录的英文残留。当前不声明任何前置或后置加载要求。\n",
        encoding="utf-8",
        newline="\n",
    )

    print(
        f"[build] 完成：{len(targets)} 个翻译目标，{expected_total + len(mod_options_translations)} 个生产文本键，"
        f"{len(mod_options_titles)} 个模组选项标题、{len(mod_options_option_texts)} 个选项字段组，分类 {cats}"
    )
    print(
        f"[build] 输出: Contents/mods/{MOD_NAME}/{{42,common}}/mod.info + "
        "common/media/lua/{shared/Translate/CN/*.json,client/LaoYu_ModOptionsTitles.lua}"
    )


if __name__ == "__main__":
    main()

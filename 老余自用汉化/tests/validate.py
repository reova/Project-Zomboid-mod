#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""老余自用汉化 验证脚本。

分类动态来自 translation_sources（目录内任意 *.json）；键数期望来自 manifest
的 expectedTotal / expectedCategoryCounts。自包含检查无需外部目录；实时
Workshop 目录存在时还会执行统一汉化交集、EN 快照与 Workshop 哈希校验。
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from translation_common import (  # noqa: E402
    DEFAULT_WORKSHOP_ROOT,
    MOD_ID,
    MOD_NAME,
    TEXT_SUFFIXES,
    extract_keys,
    find_cn_dirs,
    find_duplicate_keys,
    hash_files,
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
    read_mod_info,
    read_target_sources,
    sandbox_required_keys,
    scan_cn_json_keys,
    scan_cn_json_values,
    source_categories,
    split_list,
    render_mod_options_titles_lua,
)

TEST_DATA = ROOT / "tests" / "test_data"
UNIFIED_SNAPSHOT = TEST_DATA / "unified_keys.json"
GARDENIA_SNAPSHOT = TEST_DATA / "gardenia_keys.json"
WORKSHOP_SNAPSHOT = TEST_DATA / "workshop_files.sha256.json"
SOURCES_ROOT = ROOT / "translation_sources"
PROD_MOD_DIR = ROOT / "Contents" / "mods" / MOD_ID
PROD_CN_DIR = PROD_MOD_DIR / "common" / "media" / "lua" / "shared" / "Translate" / "CN"
PROD_MOD_OPTIONS_LUA = PROD_MOD_DIR / "common" / "media" / "lua" / "client" / "LaoYu_ModOptionsTitles.lua"

CHECKS = []


def check(name, ok, detail=""):
    CHECKS.append((name, bool(ok), detail))
    print(f"[{'通过' if ok else '失败'}] {name}" + (f" - {detail}" if detail else ""))


def finish():
    failed = [n for n, ok, _ in CHECKS if not ok]
    print(f"\n共 {len(CHECKS)} 项检查，失败 {len(failed)} 项" + (f"：{failed}" if failed else "，全部通过"))
    sys.exit(1 if failed else 0)


def main():
    ap = argparse.ArgumentParser(description="验证老余自用汉化")
    ap.add_argument("--workshop-root", default=str(DEFAULT_WORKSHOP_ROOT), help="Steam Workshop content 根目录")
    ap.add_argument("--no-live", action="store_true", help="跳过实时外部目录校验")
    ap.add_argument(
        "--live-target",
        action="append",
        dest="live_targets",
        help="仅对指定 manifest 目标执行实时 sandbox-options、EN 来源检查；可重复指定",
    )
    args = ap.parse_args()
    workshop_root = Path(args.workshop_root)

    try:
        manifest = load_manifest(ROOT)
    except ValueError as e:
        check("manifest 合法", False, str(e))
        finish()
        return
    mod = manifest["mod"]
    targets = manifest["targets"]
    unified = manifest["unified"]
    gardenia = manifest.get("gardenia")
    live_targets = set(args.live_targets or targets)
    unknown_live_targets = sorted(live_targets - set(targets))
    if unknown_live_targets:
        check("实时目标范围合法", False, f"未知目标 {unknown_live_targets}")
        finish()
        return

    # 1) 严格 JSON（manifest/源/生产/快照，拒绝文件内重复键）
    json_files = [ROOT / "mod_manifest.json", ROOT / "mod_options_titles.json"]
    json_files += sorted(SOURCES_ROOT.glob("*/*.json"))
    json_files += sorted(PROD_CN_DIR.glob("*.json")) if PROD_CN_DIR.is_dir() else []
    json_files += sorted(TEST_DATA.glob("*.json"))
    bad = []
    for p in json_files:
        try:
            load_json(p)
        except Exception as e:
            bad.append(f"{p.name}: {e}")
    check("严格 JSON（拒绝文件内重复键）", not bad, "; ".join(bad) if bad else f"{len(json_files)} 个文件")

    # 1.5) Mod Options 标题映射：条目、中文值及生成脚本必须完全一致。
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
        title_ok = (
            len(mod_options_titles) == 44
            and len(mod_options_combo_values) == 9
            and len(mod_options_option_texts) == 33
            and len(mod_options_row_texts) == 7
            and len(mod_options_translations) == 113
        )
        title_detail = (
            f"{len(mod_options_titles)} 个标题，{len(mod_options_combo_values)} 个下拉组，"
            f"{len(mod_options_option_texts)} 个选项字段组，{len(mod_options_row_texts)} 个布局行，"
            f"{len(mod_options_translations)} 个私有翻译键"
        )
    except ValueError as e:
        mod_options_titles = []
        mod_options_combo_values = []
        mod_options_option_texts = []
        mod_options_row_texts = []
        mod_options_translations = {}
        title_ok = False
        title_detail = str(e)
    check("模组选项标题映射合法", title_ok, title_detail)

    generated_lua_ok = False
    generated_lua_detail = "生产脚本不存在"
    if mod_options_titles and PROD_MOD_OPTIONS_LUA.is_file():
        expected_lua = render_mod_options_titles_lua(
            mod_options_titles,
            mod_options_combo_values,
            mod_options_option_texts,
            mod_options_row_texts,
        )
        actual_lua = PROD_MOD_OPTIONS_LUA.read_text(encoding="utf-8-sig")
        generated_lua_ok = actual_lua == expected_lua and actual_lua.isascii()
        generated_lua_detail = "与映射一致且为纯 ASCII" if generated_lua_ok else "与映射不一致或含非 ASCII，请重新构建"
    check("模组选项标题运行时脚本与映射一致", generated_lua_ok, generated_lua_detail)

    # 2) 源结构
    try:
        sources = read_target_sources(ROOT, targets)
        src_detail = f"{len(targets)} 个目标"
        src_ok = True
    except ValueError as e:
        sources = {}
        src_ok = False
        src_detail = str(e)
    check("源文件可读且结构合法（动态分类）", src_ok, src_detail)
    if not src_ok:
        finish()
        return

    # 3) 重复键：同目标跨分类、跨目标（文件内重复已由严格 JSON 拒绝）
    dups = find_duplicate_keys(sources)
    check("重复键为 0（文件内/同目标跨分类/跨目标）", not dups, "；".join(dups) if dups else f"{len(targets)} 个目标无重复")

    # 4) 每个目标：EN 全覆盖（扣除 coveredByUnified/coveredByTargetCn）、
    #    额外键白名单、期望键数
    tgt_ok = True
    tgt_detail = []
    expected_total = 0
    en_snapshots = {}
    supplement_keys = {key for cats in sources.values() for values in cats.values() for key in values}
    uni_known = (
        set(load_json(UNIFIED_SNAPSHOT).get("keys", []))
        if UNIFIED_SNAPSHOT.exists()
        else set()
    )
    gar_known = (
        set(load_json(GARDENIA_SNAPSHOT).get("keys", []))
        if GARDENIA_SNAPSHOT.exists()
        else set()
    )
    for tname, tmeta in targets.items():
        snap = load_json(ROOT / tmeta["enSnapshot"])
        en_keys = list(snap["keys"])
        en_snapshots[tname] = set(en_keys)
        cbu = set(tmeta.get("coveredByUnified", []))
        cbt = set(tmeta.get("coveredByTargetCn", []))
        cbg = set(tmeta.get("coveredByGardenia", []))
        cbs = set(tmeta.get("coveredBySupplement", []))
        excluded_en = tmeta.get("excludedEnKeys", {})
        if not cbs <= set(en_keys) or not cbs <= supplement_keys:
            tgt_ok = False
            tgt_detail.append(f"{tname} 补充目标覆盖缺少实际译文")
        if not set(excluded_en) <= set(en_keys) or any(not reason for reason in excluded_en.values()):
            tgt_ok = False
            tgt_detail.append(f"{tname} EN排除声明不合法")
        og = set(tmeta.get("overridesGardeniaEnglishResidual", []))
        if not cbu <= set(en_keys):
            tgt_ok = False
            tgt_detail.append(f"{tname} coveredByUnified 含快照外键")
        if not cbt <= set(en_keys):
            tgt_ok = False
            tgt_detail.append(f"{tname} coveredByTargetCn 含快照外键")
        if not cbg <= set(en_keys):
            tgt_ok = False
            tgt_detail.append(f"{tname} coveredByGardenia 含快照外键")
        if not og <= set(en_keys):
            tgt_ok = False
            tgt_detail.append(f"{tname} overridesGardeniaEnglishResidual 含快照外键")
        bad_cbu = cbu - uni_known
        if bad_cbu:
            tgt_ok = False
            tgt_detail.append(f"{tname} coveredByUnified 未在统一汉化快照中 {sorted(bad_cbu)}")
        bad_cbg = cbg - gar_known
        if bad_cbg:
            tgt_ok = False
            tgt_detail.append(f"{tname} coveredByGardenia 未在栀子汉化快照中 {sorted(bad_cbg)}")
        tkeys = set().union(*[set(d) for d in sources[tname].values()])
        bad_og = og - gar_known
        if bad_og:
            tgt_ok = False
            tgt_detail.append(f"{tname} 英文残留覆盖键未在栀子快照中 {sorted(bad_og)}")
        if not og <= tkeys:
            tgt_ok = False
            tgt_detail.append(f"{tname} 英文残留覆盖键未全部写入本模组源")
        if og & (cbu | cbt | cbg):
            tgt_ok = False
            tgt_detail.append(f"{tname} 英文残留覆盖键与普通覆盖声明重叠")
        source_values = {k: v for data in sources[tname].values() for k, v in data.items()}
        bad_og_cn = sorted(
            k for k in og if not re.search(r"[\u3400-\u9fff]", source_values.get(k, ""))
        )
        if bad_og_cn:
            tgt_ok = False
            tgt_detail.append(f"{tname} 英文残留覆盖译文不含中文 {bad_og_cn}")
        if (cbs | set(excluded_en)) & tkeys:
            tgt_ok = False
            tgt_detail.append(f"{tname} 自有源与补充覆盖/排除声明重复")
        missing = sorted(set(en_keys) - cbu - cbt - cbg - cbs - set(excluded_en) - og - tkeys)
        if missing:
            tgt_ok = False
            tgt_detail.append(f"{tname} 缺 {len(missing)} 个 EN 键")
        allowed = set(tmeta.get("allowedExtraKeys", []))
        extras = sorted(tkeys - set(en_keys))
        disallowed = sorted(e for e in extras if e not in allowed)
        if disallowed:
            tgt_ok = False
            tgt_detail.append(f"{tname} 含未声明新增键 {disallowed}")
        expect = tmeta.get("expectedCategoryCounts", {})
        if set(expect) != set(sources[tname]):
            tgt_ok = False
            tgt_detail.append(f"{tname} expectedCategoryCounts 未覆盖全部源分类")
        for cat, data in sources[tname].items():
            want = expect.get(cat)
            if want is not None and len(data) != want:
                tgt_ok = False
                tgt_detail.append(f"{tname}/{cat} 期望 {want} 实际 {len(data)}")
        total = sum(len(d) for d in sources[tname].values())
        if tmeta.get("expectedTotal") is not None and total != tmeta["expectedTotal"]:
            tgt_ok = False
            tgt_detail.append(f"{tname} 期望 {tmeta['expectedTotal']} 实际 {total}")
        expected_total += total
    check(
        "每个目标 EN 全覆盖/额外键白名单/期望键数",
        tgt_ok,
        "; ".join(tgt_detail) if tgt_detail else f"{len(targets)} 个目标均通过",
    )

    merged = merge_sources(sources)
    generated_overlap = set(merged.get("UI", {})) & set(mod_options_translations)
    merged.setdefault("UI", {}).update(mod_options_translations)
    cats = source_categories(sources)
    if "UI" not in cats:
        cats.append("UI")
        cats.sort()
    prod_files = {p.stem for p in PROD_CN_DIR.glob("*.json")} if PROD_CN_DIR.is_dir() else set()

    # 5) 生产与源一致（动态分类）
    cat_ok = prod_files == set(cats)
    diff = []
    prod = {}
    if cat_ok:
        prod = {c: load_json(PROD_CN_DIR / f"{c}.json") for c in cats}
        diff = [c for c in cats if prod[c] != merged[c]]
    else:
        diff = ["生产分类缺失或多余"]
    check("生产与源一致（动态分类）", cat_ok and not diff, f"分类 {cats}" if not diff else f"分类差异: {sorted(set(cats) ^ prod_files)}")

    # 6) 生产总键数与分类键数 = manifest 期望之和
    per_cat_expect = {}
    for tmeta in targets.values():
        for c, n in tmeta.get("expectedCategoryCounts", {}).items():
            per_cat_expect[c] = per_cat_expect.get(c, 0) + n
    per_cat_expect["UI"] = per_cat_expect.get("UI", 0) + len(mod_options_translations)
    prod_total = sum(len(v) for v in prod.values())
    count_ok = (
        not generated_overlap
        and prod_total == expected_total + len(mod_options_translations)
        and set(per_cat_expect) == set(cats)
        and all(len(prod[c]) == per_cat_expect[c] for c in cats)
    )
    check(
        "生产总键数与分类键数符合 manifest 期望",
        count_ok,
        f"总 {prod_total}；{ {c: len(prod[c]) for c in cats} }",
    )

    # 6.5) 沙盒结构：sandbox-options 推导的必需键被 EN 键 + 覆盖声明兜住
    so_ok = True
    so_detail = []
    for tname, tmeta in targets.items():
        if tname not in live_targets:
            continue
        so_path = tmeta.get("sandboxOptions")
        if not so_path:
            continue
        so = workshop_root / tmeta["workshopId"] / so_path
        if args.no_live or not so.is_file():
            continue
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
            so_ok = False
            so_detail.append(f"{tname} sandbox-options 未覆盖 {uncovered}")
    check(
        "sandbox-options 必需键结构校验",
        so_ok,
        "; ".join(so_detail) if so_detail else f"{len(targets)} 个目标（有 sandboxOptions 声明的）均通过",
    )

    # 7) 全局额外键 ⊆ 全部目标白名单
    all_en = set().union(*en_snapshots.values())
    all_allowed = set().union(*[set(t.get("allowedExtraKeys", [])) for t in targets.values()])
    all_allowed |= set(mod_options_translations)
    prod_extras = set().union(*[set(v) for v in prod.values()]) - all_en
    check("生产额外键均在目标白名单内", prod_extras <= all_allowed, f"额外键 {sorted(prod_extras)}")

    # 8) 名称/ID/描述全中文
    meta_ok = (
        mod["name"] == MOD_NAME
        and mod["id"] == MOD_ID
        and is_chinese_text(mod["name"])
        and is_chinese_text(mod["id"])
        and is_chinese_text(mod["description"])
    )
    check("名称/ID/描述全中文", meta_ok, f"name={mod['name']} id={mod['id']}")

    # 9) 加载顺序：默认先于统一/栀子；若显式覆盖栀子的英文残留，则必须后于栀子。
    #    loadModAfter 还覆盖需要覆盖目标自带 CN 残留的目标（精确匹配）。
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
    order_ok = True
    order_detail = []
    if not enforce_order and (mod.get("loadModBefore") or mod.get("loadModAfter")):
        order_ok = False
        order_detail.append("清单不应保留排序要求")
    for layer in ("42", "common"):
        p = PROD_MOD_DIR / layer / "mod.info"
        if not p.exists():
            order_ok = False
            order_detail.append(f"缺少 {layer}/mod.info")
            continue
        info = read_mod_info(p)
        if not enforce_order and ("loadModBefore" in info or "loadModAfter" in info):
            order_ok = False
            order_detail.append(f"{layer} 不应声明排序字段")
        before = set(split_list(info.get("loadModBefore", "")))
        after = set(split_list(info.get("loadModAfter", "")))
        missing_before = sorted(need_before - before)
        missing_after = sorted(need_after - after)
        extra_before = sorted(before - need_before)
        extra_after = sorted(after - need_after)
        if missing_before:
            order_ok = False
            order_detail.append(f"{layer} loadModBefore 缺 {missing_before}")
        if missing_after:
            order_ok = False
            order_detail.append(f"{layer} loadModAfter 缺 {missing_after}")
        if extra_before:
            order_ok = False
            order_detail.append(f"{layer} loadModBefore 多 {extra_before}")
        if extra_after:
            order_ok = False
            order_detail.append(f"{layer} loadModAfter 多 {extra_after}")
        if before & after:
            order_ok = False
            order_detail.append(f"{layer} loadModBefore/After 冲突 {sorted(before & after)}")
        if info.get("require"):
            order_ok = False
            order_detail.append(f"{layer} 不应 require 目标模组")
        if info.get("versionMin") != "42.20":
            order_ok = False
            order_detail.append(f"{layer} versionMin={info.get('versionMin')}")
    check(
        "加载顺序声明符合清单策略",
        order_ok,
        "; ".join(order_detail)
        if order_detail
        else f"loadModBefore={','.join(mod['loadModBefore'])} loadModAfter={','.join(mod.get('loadModAfter', []))}",
    )

    # 10) 与统一汉化交集为 0；与栀子仅允许显式声明的英文残留覆盖。
    prod_all = set().union(*[set(v) for v in prod.values()])
    uni_ok = True
    uni_detail = []
    if UNIFIED_SNAPSHOT.exists():
        known = set(load_json(UNIFIED_SNAPSHOT).get("keys", []))
        overlap = sorted(prod_all & known)
        if overlap:
            uni_ok = False
            uni_detail.append(f"快照重叠 {len(overlap)}")
    unified_mod = workshop_root / unified["workshopId"] / unified["modDir"]
    live_unified = not args.no_live and unified_mod.is_dir()
    if live_unified:
        live = set().union(*[scan_cn_json_keys(d) for d in find_cn_dirs(unified_mod)])
        overlap = sorted(prod_all & live)
        if overlap:
            uni_ok = False
            uni_detail.append(f"实时重叠 {len(overlap)}")
        if UNIFIED_SNAPSHOT.exists() and set(load_json(UNIFIED_SNAPSHOT).get("keys", [])) != live:
            uni_ok = False
            uni_detail.append("快照与实时不一致")
    check(
        "与统一汉化键交集为 0",
        uni_ok,
        "; ".join(uni_detail) if uni_detail else ("实时" if live_unified else "快照") + " 交集 0",
    )

    gar_ok = True
    gar_detail = []
    allowed_gar_overlap = gardenia_overrides
    if gardenia:
        if GARDENIA_SNAPSHOT.exists():
            gar_known = set(load_json(GARDENIA_SNAPSHOT).get("keys", []))
            overlap = sorted(prod_all & gar_known)
            if set(overlap) != allowed_gar_overlap:
                gar_ok = False
                gar_detail.append(
                    f"快照非预期重叠 {len(set(overlap) - allowed_gar_overlap)}，"
                    f"白名单缺失 {len(allowed_gar_overlap - set(overlap))}"
                )
        gardenia_mod = workshop_root / gardenia["workshopId"] / gardenia["modDir"]
        live_gardenia = not args.no_live and gardenia_mod.is_dir()
        if live_gardenia:
            gar_dirs = find_cn_dirs(gardenia_mod)
            gar_live_values = {}
            for d in gar_dirs:
                gar_live_values.update(scan_cn_json_values(d))
            gar_live = set(gar_live_values)
            overlap = sorted(prod_all & gar_live)
            if set(overlap) != allowed_gar_overlap:
                gar_ok = False
                gar_detail.append(
                    f"实时非预期重叠 {len(set(overlap) - allowed_gar_overlap)}，"
                    f"白名单缺失 {len(allowed_gar_overlap - set(overlap))}"
                )
            bad_residuals = sorted(
                k
                for k in allowed_gar_overlap
                if re.search(r"[\u3400-\u9fff]", gar_live_values.get(k, ""))
                or not re.search(r"[A-Za-z]", gar_live_values.get(k, ""))
            )
            if bad_residuals:
                gar_ok = False
                gar_detail.append(f"白名单中已有非英文值 {bad_residuals}")
            if GARDENIA_SNAPSHOT.exists() and set(load_json(GARDENIA_SNAPSHOT).get("keys", [])) != gar_live:
                gar_ok = False
                gar_detail.append("快照与实时不一致")
        check(
            "与栀子汉化仅存在显式英文残留覆盖",
            gar_ok,
            "; ".join(gar_detail)
            if gar_detail
            else ("实时" if live_gardenia else "快照") + f" 白名单覆盖 {len(allowed_gar_overlap)}",
        )
    else:
        check("与栀子汉化仅存在显式英文残留覆盖", True, "manifest 未配置栀子汉化")

    # 11) 原 Workshop 未被修改（全部涉及 Workshop 根）
    ws_ok = True
    ws_detail = []
    declared_ids = {t["workshopId"] for t in targets.values() if not t.get("localSource")} | {unified["workshopId"]}
    declared_ids |= {group["workshopId"] for group in mod_options_combo_values}
    declared_ids |= {entry["workshopId"] for entry in mod_options_option_texts}
    declared_ids |= {entry["workshopId"] for entry in mod_options_row_texts}
    if gardenia:
        declared_ids.add(gardenia["workshopId"])
    if WORKSHOP_SNAPSHOT.exists():
        sections = load_json(WORKSHOP_SNAPSHOT).get("workshops", {})
        for wid in sorted(declared_ids):
            if wid not in sections:
                ws_ok = False
                ws_detail.append(f"快照缺 {wid}")
                continue
            root = workshop_root / wid
            if not args.no_live and root.is_dir():
                suffixes = None if wid not in (unified["workshopId"], gardenia.get("workshopId") if gardenia else None) else TEXT_SUFFIXES
                if hash_files(root, suffixes) != sections[wid]["files"]:
                    ws_ok = False
                    ws_detail.append(f"{wid} 实时哈希不一致")
    else:
        ws_ok = False
        ws_detail.append("缺少 Workshop 快照")
    check("原 Workshop 未被修改", ws_ok, "; ".join(ws_detail) if ws_detail else "全部 Workshop 哈希与快照一致")

    # 11.5) 硬编码字段的声明源文件与原始文本必须仍存在，防止上游更新后静默错配。
    runtime_source_ok = True
    runtime_source_detail = []
    any_runtime_source = False
    for entry in list(mod_options_option_texts) + list(mod_options_row_texts):
        workshop_dir = workshop_root / entry["workshopId"]
        if args.no_live or not workshop_dir.is_dir():
            continue
        any_runtime_source = True
        source_file = workshop_dir / entry["sourceFile"]
        if not source_file.is_file():
            runtime_source_ok = False
            runtime_source_detail.append(f"缺文件 {entry['workshopId']}/{entry['sourceFile']}")
            continue
        source_text = source_file.read_text(encoding="utf-8-sig", errors="replace")
        values = (
            [field["sourceValue"] for field in entry["fields"].values()]
            if "fields" in entry
            else [entry["sourceValue"]]
        )
        missing_values = [value for value in values if value not in source_text]
        if missing_values and entry["modOptionsId"] in manifest.get("retiredModOptions", {}):
            option_id = entry["modOptionsId"]
            still_registered = any(
                option_id in p.read_text(encoding="utf-8-sig", errors="replace")
                for p in workshop_dir.rglob("*.lua")
            )
            if not still_registered:
                continue
        if missing_values:
            runtime_source_ok = False
            runtime_source_detail.append(
                f"{entry['modOptionsId']} 源文缺失 {missing_values}"
            )
    check(
        "硬编码模组选项源文本与实时 Workshop 一致",
        runtime_source_ok,
        "; ".join(runtime_source_detail)
        if runtime_source_detail
        else ("实时全部命中" if any_runtime_source else "未执行实时检查"),
    )

    # 12) 每个目标 EN 键与实时来源一致（按 manifest enSources 配置）
    en_live_ok = True
    en_live_detail = []
    any_live_target = False
    for tname, tmeta in targets.items():
        if tname not in live_targets:
            continue
        if "enKeys" in tmeta:
            continue
        root = workshop_root / tmeta["workshopId"]
        if args.no_live or not root.is_dir():
            continue
        any_live_target = True
        snap_keys = sorted(load_json(ROOT / tmeta["enSnapshot"])["keys"])
        groups_ok = True
        group_key_sets = []
        for g in tmeta["enSources"]:
            gk = []
            for f in g["files"]:
                p = root / g["root"] / f
                if not p.is_file():
                    groups_ok = False
                    en_live_ok = False
                    en_live_detail.append(f"{tname} 缺 EN 来源文件 {p}")
                    break
                gk += extract_keys(p, g.get("format", "txt"))
            if not groups_ok:
                break
            group_key_sets.append(sorted(set(gk)))
        if groups_ok and len({tuple(s) for s in group_key_sets}) != 1:
            en_live_ok = False
            en_live_detail.append(f"{tname} EN 来源组键不一致")
        elif groups_ok and group_key_sets and group_key_sets[0] != snap_keys:
            en_live_ok = False
            en_live_detail.append(f"{tname} 实时 EN 键与快照不一致")
    check(
        "各目标 EN 键与实时来源一致",
        en_live_ok,
        "; ".join(en_live_detail) if en_live_detail else ("实时一致" if any_live_target else "快照检查通过"),
    )

    finish()


if __name__ == "__main__":
    main()

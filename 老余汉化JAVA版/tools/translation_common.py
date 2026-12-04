# -*- coding: utf-8 -*-
"""老余自用汉化：构建与验证共享工具（仅使用 Python 标准库）。

翻译分类不是写死的固定列表：每个目标的 translation_sources/<目标>/*.json
都是一个 Build 42 翻译分类（ContextMenu、Sandbox、UI、Recipes、Tooltip、
IG_UI……），构建/验证按源目录动态发现并取并集。
"""

from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

MOD_NAME = "老余汉化JAVA版"
MOD_ID = "LaoYuTranslationJava"

DEFAULT_WORKSHOP_ROOT = Path(r"E:\steam\steamapps\workshop\content\108600")
TEXT_SUFFIXES = {".info", ".txt", ".lua", ".json"}

_TXT_KEY_RE = re.compile(r'^\s*([A-Za-z0-9_]+)\s*=\s*"')
_JSON_KEY_RE = re.compile(r'"([^"\n]+)"\s*:')


def _reject_duplicate_pairs(pairs):
    """object_pairs_hook：JSON 文件内重复键直接抛错，而不是静默覆盖。"""
    out = {}
    for key, value in pairs:
        if key in out:
            raise ValueError(f"JSON 文件内重复键: {key!r}")
        out[key] = value
    return out


def load_json(path):
    """严格读取 JSON：拒绝文件内重复键。"""
    with open(path, "r", encoding="utf-8-sig") as fh:
        return json.load(fh, object_pairs_hook=_reject_duplicate_pairs)


def dump_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(data, ensure_ascii=False, indent=2, sort_keys=True)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text + "\n")


def extract_txt_keys(path):
    """从旧式 TXT 翻译表（如 UI_EN = { ... }）中提取键名，跳过表头。"""
    keys = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        m = _TXT_KEY_RE.match(line)
        if m:
            keys.append(m.group(1))
    return keys


def extract_json_keys(path):
    """从 Build 42 JSON 翻译文件提取键名（严格解析，拒绝文件内重复键）。"""
    text = path.read_text(encoding="utf-8-sig", errors="replace")
    data = json.loads(text, object_pairs_hook=_reject_duplicate_pairs)
    if not isinstance(data, dict):
        raise ValueError(f"EN JSON 必须是扁平对象: {path}")
    return [str(k) for k in data.keys()]


def extract_keys(path, fmt):
    """按格式提取翻译文件键名，支持 txt/json 两种。"""
    if fmt == "txt":
        return extract_txt_keys(path)
    if fmt == "json":
        return extract_json_keys(path)
    raise ValueError(f"未知 EN 格式: {fmt!r}（仅支持 txt/json）")


def scan_cn_json_keys(cn_dir):
    """扫描 Build 42 JSON 翻译目录的全部键。单个文件解析失败时退化为正则提取。"""
    keys = set()
    if not cn_dir.is_dir():
        return keys
    for p in sorted(cn_dir.glob("*.json")):
        raw = p.read_text(encoding="utf-8-sig", errors="replace")
        try:
            data = json.loads(raw)
            if isinstance(data, dict):
                keys.update(str(k) for k in data.keys())
                continue
        except Exception:
            pass
        keys.update(_JSON_KEY_RE.findall(raw))
    return keys


def scan_cn_json_values(cn_dir):
    """扫描 Build 42 JSON 翻译目录的键值；后读取文件覆盖先读取文件。"""
    values = {}
    if not cn_dir.is_dir():
        return values
    for p in sorted(cn_dir.glob("*.json")):
        try:
            data = load_json(p)
        except Exception:
            continue
        if isinstance(data, dict):
            values.update({str(k): str(v) for k, v in data.items()})
    return values


def find_cn_dirs(mod_root):
    """在模组根目录下查找所有版本的 Translate/CN 目录。"""
    return sorted(p for p in mod_root.glob("*/media/lua/shared/Translate/CN") if p.is_dir())


def hash_files(root, suffixes=None):
    """对目录内文件计算 SHA-256；suffixes 为 None 时包含全部文件。"""
    out = {}
    for p in sorted(root.rglob("*")):
        if not p.is_file():
            continue
        if suffixes is not None and p.suffix.lower() not in suffixes:
            continue
        out[p.relative_to(root).as_posix()] = hashlib.sha256(p.read_bytes()).hexdigest()
    return out


def read_mod_info(path):
    props = {}
    for line in path.read_text(encoding="utf-8-sig", errors="replace").splitlines():
        m = re.match(r"^\s*([^#=]+?)\s*=\s*(.*?)\s*$", line)
        if m:
            props[m.group(1).strip()] = m.group(2).strip()
    return props


def split_list(value):
    return [part.strip().lstrip("\\") for part in value.split(",") if part.strip()]


def is_chinese_text(text):
    """仅允许中日韩统一表意文字、全角标点、数字、空白与少量 ASCII 符号。"""
    allowed = set("0123456789 .、，。：；！？（）“”‘’《》—…·-")
    for ch in text:
        if ch.isdigit() or ch.isspace() or ch in allowed:
            continue
        if (
            "\u3400" <= ch <= "\u4dbf"
            or "\u4e00" <= ch <= "\u9fff"
            or "\u3000" <= ch <= "\u303f"
            or "\uff00" <= ch <= "\uffef"
        ):
            continue
        return False
    return bool(text.strip())


def is_localized_text(text):
    """模组选项正文允许保留品牌/快捷键等 ASCII，但必须含有中文。"""
    return (
        isinstance(text, str)
        and bool(text.strip())
        and bool(re.search(r"[\u3400-\u9fff]", text))
        and not any(ord(ch) < 32 and ch not in "\t\n" for ch in text)
    )


def load_manifest(project_root):
    """读取并校验构建清单。"""
    manifest = load_json(project_root / "mod_manifest.json")
    mod = manifest.get("mod") or {}
    if mod.get("name") != MOD_NAME or mod.get("id") != MOD_ID:
        raise ValueError(f"manifest 的 name/id 必须是“{MOD_NAME}”")
    if not manifest.get("targets"):
        raise ValueError("manifest 至少需要一个目标模组")
    return manifest


def load_mod_options_titles(project_root):
    """读取并校验可扩展的 Mod Options 标题映射。"""
    path = project_root / "mod_options_titles.json"
    data = load_json(path)
    if data.get("schemaVersion") != 1:
        raise ValueError("mod_options_titles.json 的 schemaVersion 必须为 1")
    titles = data.get("titles")
    if not isinstance(titles, list) or not titles:
        raise ValueError("mod_options_titles.json 至少需要一个标题条目")

    seen_ids = {}
    seen_names = {}
    for index, entry in enumerate(titles, start=1):
        if not isinstance(entry, dict):
            raise ValueError(f"模组选项标题第 {index} 项必须是对象")
        source = entry.get("source")
        ids = entry.get("modOptionsIds")
        names = entry.get("sourceNames")
        zh = entry.get("zhCN")
        if not isinstance(source, str) or not source.strip():
            raise ValueError(f"模组选项标题第 {index} 项缺少 source")
        if not isinstance(ids, list) or not ids or not all(isinstance(v, str) and v for v in ids):
            raise ValueError(f"模组选项标题第 {index} 项的 modOptionsIds 不合法")
        if not isinstance(names, list) or not names or not all(isinstance(v, str) and v for v in names):
            raise ValueError(f"模组选项标题第 {index} 项的 sourceNames 不合法")
        if not isinstance(zh, str) or not is_chinese_text(zh):
            raise ValueError(f"模组选项标题第 {index} 项的 zhCN 必须为中文显示名")
        if not all(v.isascii() for v in ids + names):
            raise ValueError(f"模组选项标题第 {index} 项的 ID/源标题必须为 ASCII，避免 Lua 编码乱码")
        for value in ids:
            if value in seen_ids:
                raise ValueError(f"模组选项内部 ID 重复: {value!r}")
            seen_ids[value] = zh
        for value in names:
            if value in seen_names:
                raise ValueError(f"模组选项源标题重复: {value!r}")
            seen_names[value] = zh
    return titles


def load_mod_options_combo_values(project_root):
    """读取需在运行时替换的硬编码下拉值。"""
    data = load_json(project_root / "mod_options_titles.json")
    groups = data.get("comboValues", [])
    if not isinstance(groups, list):
        raise ValueError("mod_options_titles.json 的 comboValues 必须为数组")
    seen = set()
    for index, group in enumerate(groups, start=1):
        if not isinstance(group, dict):
            raise ValueError(f"模组选项下拉值第 {index} 组必须是对象")
        source = group.get("source")
        workshop_id = group.get("workshopId")
        mod_id = group.get("modOptionsId")
        option_id = group.get("optionId")
        values = group.get("values")
        if not isinstance(source, str) or not source.strip():
            raise ValueError(f"模组选项下拉值第 {index} 组缺少 source")
        if not isinstance(workshop_id, str) or not workshop_id.isdigit():
            raise ValueError(f"模组选项下拉值第 {index} 组的 workshopId 不合法")
        if not isinstance(mod_id, str) or not mod_id or not mod_id.isascii():
            raise ValueError(f"模组选项下拉值第 {index} 组的 modOptionsId 不合法")
        if not isinstance(option_id, str) or not option_id or not option_id.isascii():
            raise ValueError(f"模组选项下拉值第 {index} 组的 optionId 不合法")
        if not isinstance(values, list) or not values:
            raise ValueError(f"模组选项下拉值第 {index} 组至少需要一个值")
        for value in values:
            source_value = value.get("sourceValue") if isinstance(value, dict) else None
            translation_key = value.get("translationKey") if isinstance(value, dict) else None
            zh = value.get("zhCN") if isinstance(value, dict) else None
            if not isinstance(source_value, str) or not source_value or not source_value.isascii():
                raise ValueError(f"模组选项下拉值第 {index} 组含无效 sourceValue")
            if not isinstance(translation_key, str) or not re.fullmatch(r"[A-Za-z0-9_]+", translation_key):
                raise ValueError(f"模组选项下拉值第 {index} 组含无效 translationKey")
            if not isinstance(zh, str) or not is_chinese_text(zh):
                raise ValueError(f"模组选项下拉值第 {index} 组含无效 zhCN")
            identity = (mod_id, option_id, source_value)
            if identity in seen:
                raise ValueError(f"模组选项下拉值重复: {identity}")
            seen.add(identity)
    return groups


def _validate_runtime_source_entry(entry, label, index):
    source = entry.get("source")
    workshop_id = entry.get("workshopId")
    source_file = entry.get("sourceFile")
    mod_id = entry.get("modOptionsId")
    if not isinstance(source, str) or not source.strip():
        raise ValueError(f"{label}第 {index} 项缺少 source")
    if not isinstance(workshop_id, str) or not workshop_id.isdigit():
        raise ValueError(f"{label}第 {index} 项的 workshopId 不合法")
    if (
        not isinstance(source_file, str)
        or not source_file
        or not source_file.isascii()
        or Path(source_file).is_absolute()
        or ".." in Path(source_file).parts
    ):
        raise ValueError(f"{label}第 {index} 项的 sourceFile 不合法")
    if not isinstance(mod_id, str) or not mod_id or not mod_id.isascii():
        raise ValueError(f"{label}第 {index} 项的 modOptionsId 不合法")


def load_mod_options_option_texts(project_root):
    """读取需按 ModOptions ID + option ID 替换的硬编码名称与说明。"""
    data = load_json(project_root / "mod_options_titles.json")
    entries = data.get("optionTexts", [])
    if not isinstance(entries, list):
        raise ValueError("mod_options_titles.json 的 optionTexts 必须为数组")
    seen = set()
    for index, entry in enumerate(entries, start=1):
        if not isinstance(entry, dict):
            raise ValueError(f"模组选项字段第 {index} 项必须是对象")
        _validate_runtime_source_entry(entry, "模组选项字段", index)
        option_id = entry.get("optionId")
        fields = entry.get("fields")
        if not isinstance(option_id, str) or not option_id or not option_id.isascii():
            raise ValueError(f"模组选项字段第 {index} 项的 optionId 不合法")
        if not isinstance(fields, dict) or not fields or set(fields) - {"name", "tooltip"}:
            raise ValueError(f"模组选项字段第 {index} 项的 fields 只能包含 name/tooltip")
        for field, value in fields.items():
            source_value = value.get("sourceValue") if isinstance(value, dict) else None
            zh = value.get("zhCN") if isinstance(value, dict) else None
            if not isinstance(source_value, str) or not source_value or not source_value.isascii():
                raise ValueError(f"模组选项字段第 {index} 项的 {field}.sourceValue 不合法")
            if not is_localized_text(zh):
                raise ValueError(f"模组选项字段第 {index} 项的 {field}.zhCN 必须含中文")
            identity = (entry["modOptionsId"], option_id, field, entry.get("variant"))
            if identity in seen:
                raise ValueError(f"模组选项字段重复: {identity}")
            seen.add(identity)
    return entries


def load_mod_options_row_texts(project_root):
    """读取无 option ID 的硬编码标题行与说明行。"""
    data = load_json(project_root / "mod_options_titles.json")
    entries = data.get("rowTexts", [])
    if not isinstance(entries, list):
        raise ValueError("mod_options_titles.json 的 rowTexts 必须为数组")
    seen = set()
    for index, entry in enumerate(entries, start=1):
        if not isinstance(entry, dict):
            raise ValueError(f"模组选项布局行第 {index} 项必须是对象")
        _validate_runtime_source_entry(entry, "模组选项布局行", index)
        row_type = entry.get("rowType")
        source_value = entry.get("sourceValue")
        translation_key = entry.get("translationKey")
        zh = entry.get("zhCN")
        if row_type not in {"title", "description"}:
            raise ValueError(f"模组选项布局行第 {index} 项的 rowType 不合法")
        if not isinstance(source_value, str) or not source_value or not source_value.isascii():
            raise ValueError(f"模组选项布局行第 {index} 项的 sourceValue 不合法")
        if not isinstance(translation_key, str) or not re.fullmatch(r"[A-Za-z0-9_]+", translation_key):
            raise ValueError(f"模组选项布局行第 {index} 项的 translationKey 不合法")
        if not is_localized_text(zh):
            raise ValueError(f"模组选项布局行第 {index} 项的 zhCN 必须含中文")
        identity = (entry["modOptionsId"], row_type, source_value)
        if identity in seen:
            raise ValueError(f"模组选项布局行重复: {identity}")
        seen.add(identity)
    return entries


def mod_options_title_translation_key(entry):
    """由首个稳定内部 ID 派生本模组私有翻译键。"""
    slug = re.sub(r"[^A-Za-z0-9]+", "_", entry["modOptionsIds"][0]).strip("_")
    if not slug:
        raise ValueError(f"无法为模组选项标题派生翻译键: {entry['modOptionsIds'][0]!r}")
    return f"UI_LaoYu_ModOptionsTitle_{slug}"


def mod_options_option_field_translation_key(entry, field):
    mod_slug = re.sub(r"[^A-Za-z0-9]+", "_", entry["modOptionsId"]).strip("_")
    option_slug = re.sub(r"[^A-Za-z0-9]+", "_", entry["optionId"]).strip("_")
    if not mod_slug or not option_slug or field not in {"name", "tooltip"}:
        raise ValueError(
            f"无法为模组选项字段派生翻译键: {entry['modOptionsId']!r}/{entry['optionId']!r}/{field!r}"
        )
    # `variant` lets one option id carry a second wording (another upstream version of the same page)
    variant = re.sub(r"[^A-Za-z0-9]+", "_", entry.get("variant", "")).strip("_")
    suffix = f"_{variant}" if variant else ""
    return f"UI_LaoYu_ModOptionsText_{mod_slug}_{option_slug}{suffix}_{field.title()}"


def mod_options_generated_translations(titles, combo_values, option_texts=None, row_texts=None):
    """生成只属于本模组的标题、字段、布局行与硬编码枚举 CN 翻译键。"""
    option_texts = option_texts or []
    row_texts = row_texts or []
    out = {}

    def add(key, value):
        if key in out and out[key] != value:
            raise ValueError(f"模组选项生成翻译键重复且译文不同: {key}")
        out[key] = value

    for entry in titles:
        key = mod_options_title_translation_key(entry)
        add(key, entry["zhCN"])
    for group in combo_values:
        for value in group["values"]:
            add(value["translationKey"], value["zhCN"])
    for entry in option_texts:
        for field, value in entry["fields"].items():
            add(mod_options_option_field_translation_key(entry, field), value["zhCN"])
    for entry in row_texts:
        add(entry["translationKey"], entry["zhCN"])
    return out


def render_mod_options_titles_lua(titles, combo_values, option_texts=None, row_texts=None):
    """生成纯 ASCII Lua；中文由 CN JSON 翻译键提供，避免源码编码乱码。"""
    option_texts = option_texts or []
    row_texts = row_texts or []
    id_map = {}
    name_map = {}
    for entry in titles:
        translation_key = mod_options_title_translation_key(entry)
        for value in entry["modOptionsIds"]:
            id_map[value] = translation_key
        for value in entry["sourceNames"]:
            name_map[value] = translation_key

    combo_map = {}
    for group in combo_values:
        values = combo_map.setdefault(group["modOptionsId"], {}).setdefault(group["optionId"], {})
        for value in group["values"]:
            values[value["sourceValue"]] = value["translationKey"]

    option_text_map = {}
    for entry in option_texts:
        fields = option_text_map.setdefault(entry["modOptionsId"], {}).setdefault(entry["optionId"], {})
        for field, value in entry["fields"].items():
            item = {
                "source": value["sourceValue"],
                "key": mod_options_option_field_translation_key(entry, field),
            }
            if entry.get("variant"):
                fields.setdefault(field, {}).setdefault("alts", []).append(item)
            else:
                fields.setdefault(field, {}).update(item)

    row_text_map = {}
    for entry in row_texts:
        values = row_text_map.setdefault(entry["modOptionsId"], {}).setdefault(entry["rowType"], {})
        values[entry["sourceValue"]] = entry["translationKey"]

    def lua_string(value):
        return json.dumps(value, ensure_ascii=True)

    lines = [
        "-- ModOptions display mappings.",
        'require "PZAPI/ModOptions"',
        "",
        "local TITLE_BY_ID = {",
    ]
    for key, value in sorted(id_map.items()):
        lines.append(f"    [{lua_string(key)}] = {lua_string(value)},")
    lines += ["}", "", "local TITLE_BY_NAME = {"]
    for key, value in sorted(name_map.items()):
        lines.append(f"    [{lua_string(key)}] = {lua_string(value)},")
    lines += ["}", "", "local OPTION_FIELD_KEYS = {"]
    for mod_id, options in sorted(option_text_map.items()):
        lines.append(f"    [{lua_string(mod_id)}] = {{")
        for option_id, fields in sorted(options.items()):
            lines.append(f"        [{lua_string(option_id)}] = {{")
            for field, value in sorted(fields.items()):
                alts = "".join(
                    f" {{ source = {lua_string(alt['source'])}, key = {lua_string(alt['key'])} }},"
                    for alt in value.get("alts", [])
                )
                alts = f", alts = {{{alts} }}" if alts else ""
                lines.append(
                    f"            [{lua_string(field)}] = {{ source = {lua_string(value['source'])}, key = {lua_string(value['key'])}{alts} }},"
                )
            lines.append("        },")
        lines.append("    },")
    lines += ["}", "", "local ROW_TEXT_KEYS = {"]
    for mod_id, row_types in sorted(row_text_map.items()):
        lines.append(f"    [{lua_string(mod_id)}] = {{")
        for row_type, values in sorted(row_types.items()):
            lines.append(f"        [{lua_string(row_type)}] = {{")
            for source_value, translation_key in sorted(values.items()):
                lines.append(f"            [{lua_string(source_value)}] = {lua_string(translation_key)},")
            lines.append("        },")
        lines.append("    },")
    lines += ["}", "", "local COMBO_VALUE_KEYS = {"]
    for mod_id, options in sorted(combo_map.items()):
        lines.append(f"    [{lua_string(mod_id)}] = {{")
        for option_id, values in sorted(options.items()):
            lines.append(f"        [{lua_string(option_id)}] = {{")
            for source_value, translation_key in sorted(values.items()):
                lines.append(f"            [{lua_string(source_value)}] = {lua_string(translation_key)},")
            lines.append("        },")
        lines.append("    },")
    lines += [
        "}",
        "",
        'local PATCH_KEY = "LaoYuJavaModOptionsPatchV1"',
        "local existingPatch = rawget(_G, PATCH_KEY)",
        'if existingPatch and type(existingPatch.refresh) == "function" then',
        "    existingPatch.refresh()",
        "    return",
        "end",
        "",
        "local Patch = { mainOptionsHooked = false }",
        "_G[PATCH_KEY] = Patch",
        'local ORIGINAL_NAMES = setmetatable({}, { __mode = "k" })',
        'local ORIGINAL_OPTION_FIELDS = setmetatable({}, { __mode = "k" })',
        'local ORIGINAL_ROW_TEXTS = setmetatable({}, { __mode = "k" })',
        'local ORIGINAL_COMBO_VALUES = setmetatable({}, { __mode = "k" })',
        "",
        "local function languageName()",
        '    if not Translator or not Translator.getLanguage then return "" end',
        "    local okLanguage, language = pcall(function() return Translator.getLanguage() end)",
        '    if not okLanguage or not language then return "" end',
        "    local okName, name = pcall(function() return language:name() end)",
        '    return okName and tostring(name) or ""',
        "end",
        "",
        "local function resolveTitle(modOptionsID, sourceName)",
        '    if languageName() ~= "CN" then return nil end',
        "    local id = modOptionsID ~= nil and tostring(modOptionsID) or nil",
        "    local name = sourceName ~= nil and tostring(sourceName) or nil",
        "    return (id and TITLE_BY_ID[id]) or (name and TITLE_BY_NAME[name]) or nil",
        "end",
        "",
        "local function localizeOptionFields(options)",
        "    local modMap = OPTION_FIELD_KEYS[tostring(options.modOptionsID)]",
        "    if not modMap then return end",
        "    local isChinese = languageName() == \"CN\"",
        "    for _, option in ipairs(options.data or {}) do",
        "        local fieldMap = option and modMap[tostring(option.id)] or nil",
        "        if fieldMap then",
        "            local originals = ORIGINAL_OPTION_FIELDS[option]",
        "            if not originals then",
        "                originals = {}",
        "                ORIGINAL_OPTION_FIELDS[option] = originals",
        "            end",
        "            for field, mapping in pairs(fieldMap) do",
        "                if originals[field] == nil then originals[field] = option[field] end",
        "                local originalValue = originals[field]",
        "                local key = nil",
        "                if isChinese then",
        "                    if tostring(originalValue) == mapping.source then",
        "                        key = mapping.key",
        "                    else",
        "                        for _, alt in ipairs(mapping.alts or {}) do",
        "                            if tostring(originalValue) == alt.source then key = alt.key break end",
        "                        end",
        "                    end",
        "                end",
        "                if key then",
        "                    option[field] = getText(key)",
        "                else",
        "                    option[field] = originalValue",
        "                end",
        "            end",
        "        end",
        "    end",
        "end",
        "",
        "local function localizeRowTexts(options)",
        "    local modMap = ROW_TEXT_KEYS[tostring(options.modOptionsID)]",
        "    if not modMap then return end",
        "    local isChinese = languageName() == \"CN\"",
        "    for _, row in ipairs(options.data or {}) do",
        "        local field = row and row.type == \"title\" and \"name\" or (row and row.type == \"description\" and \"text\" or nil)",
        "        local typeMap = field and modMap[row.type] or nil",
        "        if typeMap then",
        "            local originalValue = ORIGINAL_ROW_TEXTS[row]",
        "            if originalValue == nil then",
        "                originalValue = row[field]",
        "                ORIGINAL_ROW_TEXTS[row] = originalValue",
        "            end",
        "            local key = typeMap[tostring(originalValue)]",
        "            row[field] = isChinese and key and getText(key) or originalValue",
        "        end",
        "    end",
        "end",
        "",
        "local function localizeComboValues(options)",
        "    local modMap = COMBO_VALUE_KEYS[tostring(options.modOptionsID)]",
        "    if not modMap then return end",
        "    for _, option in ipairs(options.data or {}) do",
        "        local valueMap = option and modMap[tostring(option.id)] or nil",
        '        if valueMap and option.type == "combobox" then',
        "            local originals = ORIGINAL_COMBO_VALUES[option]",
        "            if not originals then",
        "                originals = {}",
        "                ORIGINAL_COMBO_VALUES[option] = originals",
        "            end",
        "            for index, currentValue in ipairs(option.values or {}) do",
        "                if originals[index] == nil then originals[index] = currentValue end",
        "                local originalValue = originals[index]",
        '                if languageName() == "CN" then',
        "                    local key = valueMap[tostring(originalValue)]",
        "                    option.values[index] = key and getText(key) or originalValue",
        "                else",
        "                    option.values[index] = originalValue",
        "                end",
        "            end",
        "        end",
        "    end",
        "end",
        "",
        "local function localizeOptions(options)",
        '    if type(options) ~= "table" then return end',
        "    local id = tostring(options.modOptionsID)",
        "    local sourceName = ORIGINAL_NAMES[options] or options.name",
        "    if not TITLE_BY_ID[id] and not TITLE_BY_NAME[tostring(sourceName)]",
        "        and not OPTION_FIELD_KEYS[id] and not ROW_TEXT_KEYS[id] and not COMBO_VALUE_KEYS[id] then return end",
        "    local originalName = ORIGINAL_NAMES[options]",
        "    if originalName == nil then",
        "        originalName = options.name",
        "        ORIGINAL_NAMES[options] = originalName",
        "    end",
        '    if languageName() ~= "CN" then',
        "        options.name = originalName",
        "        localizeOptionFields(options)",
        "        localizeRowTexts(options)",
        "        localizeComboValues(options)",
        "        return",
        "    end",
        "    local translated = resolveTitle(options.modOptionsID, originalName)",
        "        or resolveTitle(options.modOptionsID, options.name)",
        "    if translated then options.name = translated end",
        "    localizeOptionFields(options)",
        "    localizeRowTexts(options)",
        "    localizeComboValues(options)",
        "end",
        "",
        "local function localizeAll()",
        "    if not PZAPI or not PZAPI.ModOptions then return end",
        "    for _, options in ipairs(PZAPI.ModOptions.Data or {}) do",
        "        localizeOptions(options)",
        "    end",
        "end",
        "",
        "local function installMainOptionsHook()",
        "    if Patch.mainOptionsHooked or not MainOptions then return end",
        "    local previous = MainOptions.addModOptionsPanel",
        '    if type(previous) ~= "function" then return end',
        "    function MainOptions:addModOptionsPanel(...)",
        "        localizeAll()",
        "        return previous(self, ...)",
        "    end",
        "    Patch.mainOptionsHooked = true",
        "end",
        "",
        "Patch.refresh = function()",
        "    localizeAll()",
        "    installMainOptionsHook()",
        "end",
        "",
        "if PZAPI and PZAPI.ModOptions and not Patch.createHooked then",
        "    local previousCreate = PZAPI.ModOptions.create",
        "    function PZAPI.ModOptions:create(modOptionsID, name)",
        "        local options = previousCreate(self, modOptionsID, name)",
        "        localizeOptions(options)",
        "        return options",
        "    end",
        "    Patch.createHooked = true",
        "end",
        "",
        "localizeAll()",
        "installMainOptionsHook()",
        "if Events and Events.OnMainMenuEnter then Events.OnMainMenuEnter.Add(Patch.refresh) end",
        "if Events and Events.OnGameStart then Events.OnGameStart.Add(Patch.refresh) end",
        "",
    ]
    return "\n".join(lines)


def read_target_sources(project_root, targets):
    """读取每个目标的源：{target: {category: {key: value}}}。

    分类动态发现（目录内所有 *.json）；文件内重复键由严格 JSON 解析拒绝。
    """
    sources = {}
    for tname, tmeta in targets.items():
        tdir = project_root / tmeta["sourceDir"]
        if not tdir.is_dir():
            raise ValueError(f"目标源目录不存在: {tdir}")
        cats = {}
        for p in sorted(tdir.glob("*.json")):
            data = load_json(p)
            if not isinstance(data, dict):
                raise ValueError(f"{p} 必须是 JSON 对象")
            if any(not isinstance(v, str) for v in data.values()):
                raise ValueError(f"{p} 的所有值必须是字符串")
            cats[p.stem] = data
        if not cats:
            raise ValueError(f"目标 {tname} 没有任何分类 JSON: {tdir}")
        sources[tname] = cats
    return sources


def find_duplicate_keys(sources):
    """重复键检测：同目标跨分类、跨目标。文件内重复由严格 JSON 解析负责。"""
    msgs = []
    first_target = {}
    for tname, cats in sources.items():
        seen_in_target = {}
        for cat, data in cats.items():
            for key in data:
                if key in seen_in_target:
                    msgs.append(f"目标 {tname} 跨分类重复键 {key}: {seen_in_target[key]} 与 {cat}")
                else:
                    seen_in_target[key] = cat
                if key in first_target and first_target[key] != tname:
                    msgs.append(f"跨目标重复键 {key}: {first_target[key]} 与 {tname}")
                else:
                    first_target.setdefault(key, tname)
    return msgs


def merge_sources(sources):
    merged = {}
    for tname in sources:
        for cat, data in sources[tname].items():
            merged.setdefault(cat, {}).update(data)
    return merged


def source_categories(sources):
    return sorted({cat for cats in sources.values() for cat in cats})


def parse_sandbox_options(path):
    """解析 PZ Build 42 自定义沙盒 sandbox-options.txt，返回选项字典列表。

    仅提取翻译相关字段：page / translation / valueTranslation / numValues。
    """
    text = path.read_text(encoding="utf-8-sig", errors="replace")
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    opts = []
    for m in re.finditer(r"option\s+([A-Za-z0-9_.]+)\s*\{(.*?)\}", text, re.S):
        block = m.group(2)

        def get(key):
            # 兼容同一行多个赋值（如 page = X, translation = Y）与独立行两种写法
            mm = re.search(r"(?<![A-Za-z0-9_])" + key + r"\s*=\s*([^,\n]+)", block)
            return mm.group(1).strip() if mm else None

        num = get("numValues")
        opts.append(
            {
                "id": m.group(1),
                "page": get("page"),
                "translation": get("translation"),
                "valueTranslation": get("valueTranslation"),
                "numValues": int(num) if num and num.isdigit() else None,
            }
        )
    return opts


def sandbox_required_keys(opts):
    """由 sandbox-options 推导游戏会查询的 Sandbox_ 键（页面/选项/枚举项）。"""
    keys = set()
    for o in opts:
        if o["page"]:
            keys.add("Sandbox_" + o["page"])
        if o["translation"]:
            keys.add("Sandbox_" + o["translation"])
            if o["numValues"]:
                base = o["valueTranslation"] or o["translation"]
                for i in range(1, o["numValues"] + 1):
                    keys.add(f"Sandbox_{base}_option{i}")
    return keys

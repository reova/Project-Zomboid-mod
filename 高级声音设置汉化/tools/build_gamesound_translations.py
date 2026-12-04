from __future__ import annotations

import json
import re
import sys
from collections import defaultdict
from pathlib import Path


PROJECT = Path(__file__).resolve().parents[1]
GAME = Path(r"E:\Steam\steamapps\common\ProjectZomboid")
ZOMBOID_HOME = Path.home() / "Zomboid"
WORKSHOP_ROOT = GAME.parents[1] / "workshop" / "content" / "108600"
SEARCH_ROOTS = (
    ZOMBOID_HOME / "mods",
    ZOMBOID_HOME / "Workshop",
    WORKSHOP_ROOT,
)
LEXICON = PROJECT / "tools" / "translation_lexicon.lua"
OUTPUT = (
    PROJECT
    / "Contents"
    / "mods"
    / "高级声音设置汉化"
    / "common"
    / "media"
    / "lua"
    / "shared"
    / "Translate"
    / "CN"
    / "GameSound.json"
)
SELF_ID = "AdvancedSoundCNB4220"
DEFAULT_GAME_VERSION = (42, 20, 99)


# Categories proven by the user's screenshots or found in the currently enabled
# mods.  Names on the left must remain byte-for-byte identical to the sound script.
CATEGORY_TRANSLATIONS = {
    "Animal": "动物",
    "Animals": "动物",
    "ATA": "ATA 车辆音效",
    "AW_Weapon_Reload": "AW 武器换弹",
    "AW_Weapon_Shot": "AW 武器射击",
    "BGM": "背景音乐",
    "Braven": "Braven 音效",
    "Daisy": "雏菊县音效",
    "Daisy:effects": "雏菊县环境音效",
    "DJ": "DJ 音效",
    "General": "通用",
    "Menu": "菜单音乐",
    "Oldies": "怀旧音乐",
    "RaccoonCity:effects": "浣熊市环境音效",
    "SFX": "音效",
    "TableSaw:effects": "台锯音效",
    "True Music": "真实音乐",
    "UI": "界面",
    "UI;": "界面",
    "VFX:SoundEffects": "扩展食品音效",
    "Voice": "语音",
    "Water": "水与灯具音效",
    "Weapon": "武器音效",
}


EXACT_CUSTOM_SOUNDS = {
    "RVC_NaturalRain": "自然雨声",
    "AirDropBGM": "空投背景音乐",
    "TiresPop": "轮胎爆裂",
    "VFXPopRocks": "跳跳糖爆裂声",
    "VFXSpiceRack": "香料架音效",
    "InstallRemove": "安装或拆卸台锯",
    "RepairTableSaw": "修理台锯",
    "TableSaw1": "台锯运转",
    "TableSawDamage": "台锯受损",
    "BulbSmash": "灯泡破碎",
    "SwitchLamp": "开关灯具",
    "SwitchLampFail": "灯具开关失败",
    "CDChiBark": "吉娃娃：吠叫",
    "CDChiBarkAmbient": "吉娃娃：环境吠叫",
    "CDChiDeath": "吉娃娃：死亡",
    "CDChiGrowl": "吉娃娃：低吼",
    "CDChiIdle": "吉娃娃：闲时叫声",
    "CDChiPet": "吉娃娃：抚摸",
    "CDChiPickup": "吉娃娃：抱起",
    "CDChiWhine": "吉娃娃：呜咽",
    "ATA2BlowTorch1": "ATA 车辆：喷灯作业 1",
    "ATA2BlowTorch2": "ATA 车辆：喷灯作业 2",
    "ATA2Hammer": "ATA 车辆：锤击",
    "ATA2InstallEpic": "ATA 车辆：安装特殊部件",
    "ATA2InstallGeneral": "ATA 车辆：安装常规部件",
    "ATA2InstallWheelChain": "ATA 车辆：安装轮胎防滑链",
    "ATA2Sledgehammer": "ATA 车辆：大锤敲击",
    "ATAHeadlightClose": "ATA 车辆：关闭翻灯",
    "ATAHeadlightOpen": "ATA 车辆：打开翻灯",
    "ATAVehicleHornTruck": "ATA 车辆：卡车喇叭",
    "ATAVehicleWrecker": "ATA 车辆：清障车音效",
    "nil": "未命名武器音效",
}


AW_PARTS = {
    "Charge": "拉机柄",
    "Critical": "危急",
    "Core": "核心枪声",
    "Dist": "远处分层枪声",
    "DryFire": "空枪击发",
    "Far": "远距离枪声",
    "FCG": "击发机构",
    "Fire": "射击",
    "MagClick": "弹匣卡入",
    "MagHit": "拍击弹匣",
    "MagIn": "插入弹匣",
    "MagOut": "取出弹匣",
    "Mech": "机械声",
    "NPC": "非玩家角色枪声",
    "Med": "中距离",
    "Mid": "中等",
    "Reload": "换弹",
    "Start": "开始换弹",
    "Sup": "消音枪声",
    "Last": "最后一发",
    "Warn": "警告",
}

AW_MODELS = {
    "LowAmmo": "低弹药量",
}


VOICE_WORDS = {
    "Man": "男性",
    "Woman": "女性",
    "Male": "男性",
    "Female": "女性",
    "Agreeable": "赞同",
    "Angry": "愤怒",
    "Bad": "糟糕",
    "Booing": "喝倒彩",
    "Bored": "无聊",
    "Cheer": "欢呼",
    "Confused": "困惑",
    "Curious": "好奇",
    "Dance": "跳舞",
    "Depressed": "沮丧",
    "Disappointed": "失望",
    "Embarrassed": "尴尬",
    "Expo": "表演",
    "Frustrated": "沮丧",
    "Good": "良好",
    "Greet": "打招呼",
    "Happy": "开心",
    "Indifferent": "冷淡",
    "Intrigued": "感兴趣",
    "Listen": "倾听",
    "Mutter": "嘟囔",
    "Shooer": "驱赶",
    "Sing": "歌唱",
    "Tired": "疲惫",
    "Woohoo": "欢呼",
    "Yuck": "嫌弃",
}


MUSIC_STYLE_WORDS = {
    "Beach": "海滩音乐",
    "Classical": "古典音乐",
    "Country": "乡村音乐",
    "disco": "迪斯科",
    "Holiday": "节日音乐",
    "Jazz": "爵士乐",
    "Metal": "金属音乐",
    "Muzak": "背景轻音乐",
    "Pop": "流行音乐",
    "Rap": "说唱",
    "RB": "节奏布鲁斯",
    "Reggae": "雷鬼乐",
    "Rock": "摇滚乐",
    "Salsa": "萨尔萨音乐",
    "slow": "慢节奏音乐",
    "World": "世界音乐",
}


CUSTOM_CATEGORY_PRIORITY = (
    "Animal",
    "ATA",
    "AW_Weapon_Reload",
    "AW_Weapon_Shot",
    "BGM",
    "Braven",
    "Daisy",
    "Daisy:effects",
    "DJ",
    "Menu",
    "Oldies",
    "RaccoonCity:effects",
    "SFX",
    "TableSaw:effects",
    "True Music",
    "VFX:SoundEffects",
    "Voice",
    "Water",
    "Weapon",
)


def read_json_relaxed(path: Path) -> dict[str, str]:
    text = path.read_text(encoding="utf-8-sig")
    text = re.sub(r",\s*([}\]])", r"\1", text)
    data = json.loads(text)
    return {str(key): str(value) for key, value in data.items()}


def lua_table(source: str, name: str) -> str:
    marker = f"local {name} = {{"
    start = source.index(marker) + len(marker)
    end = source.index("\n}", start)
    return source[start:end]


def lua_map(source: str, name: str) -> dict[str, str]:
    body = lua_table(source, name)
    return dict(re.findall(r'([A-Za-z][A-Za-z0-9]*)\s*=\s*"([^"]*)"', body))


def lua_phrases(source: str) -> list[tuple[str, str]]:
    body = lua_table(source, "phrases")
    return re.findall(r'\{\s*"([^"]*)"\s*,\s*"([^"]*)"\s*\}', body)


def contains_han(text: str) -> bool:
    return re.search(r"[\u3400-\u9fff]", text) is not None


def parse_version(value: str) -> tuple[int, ...]:
    return tuple(int(part) for part in value.split("."))


def current_game_version() -> tuple[int, ...]:
    console = ZOMBOID_HOME / 'console.txt'
    if console.is_file():
        match = re.search(r'\bversion=(42(?:\.\d+)+)\b', console.read_text(encoding='utf-8', errors='ignore'))
        if match:
            return parse_version(match.group(1))
    logs_root = ZOMBOID_HOME / "Logs"
    if logs_root.is_dir():
        logs = sorted(logs_root.glob("*DebugLog.txt"), key=lambda p: p.stat().st_mtime, reverse=True)
        for log in logs[:5]:
            match = re.search(r"\bversion=(42(?:\.\d+)+)\b", log.read_text(encoding="utf-8", errors="ignore"))
            if match:
                return parse_version(match.group(1))
    return DEFAULT_GAME_VERSION


def latest_save_mods_file() -> Path | None:
    saves_root = ZOMBOID_HOME / "Saves"
    if not saves_root.is_dir():
        return None
    candidates = list(saves_root.rglob("mods.txt"))
    return max(candidates, key=lambda p: p.stat().st_mtime) if candidates else None


def active_mod_ids(mods_file: Path | None) -> list[str]:
    if mods_file is None:
        return []
    text = mods_file.read_text(encoding="utf-8-sig")
    return [value.strip() for value in re.findall(r"(?m)^\s*mod\s*=\s*(.*?),\s*$", text)]


def parse_mod_id(path: Path) -> str | None:
    text = path.read_text(encoding="utf-8-sig", errors="ignore")
    match = re.search(r"(?m)^id=(.*?)\s*$", text)
    return match.group(1).strip() if match else None


def package_root(mod_info: Path) -> Path:
    directory = mod_info.parent
    if directory.name.lower() == "common" or re.fullmatch(r"\d+(?:\.\d+)*", directory.name):
        return directory.parent
    return directory


def discover_active_packages(mod_ids: list[str]) -> dict[str, set[Path]]:
    wanted = set(mod_ids)
    packages: dict[str, set[Path]] = defaultdict(set)
    for root in SEARCH_ROOTS:
        if not root.is_dir():
            continue
        for info in root.rglob("mod.info"):
            mod_id = parse_mod_id(info)
            if mod_id in wanted:
                packages[mod_id].add(package_root(info))
    return packages


def effective_directories(package: Path, game_version: tuple[int, ...]) -> list[Path]:
    directories: list[Path] = []
    if (package / "mod.info").is_file():
        directories.append(package)
    # Shared resources do not need their own mod.info in Build 42.
    if (package / "common").is_dir():
        directories.append(package / "common")

    versioned: list[tuple[tuple[int, ...], Path]] = []
    for child in package.iterdir() if package.is_dir() else ():
        if not child.is_dir() or not re.fullmatch(r"\d+(?:\.\d+)*", child.name):
            continue
        if not (child / "mod.info").is_file():
            continue
        version = parse_version(child.name)
        if version <= game_version:
            versioned.append((version, child))
    if versioned:
        directories.append(max(versioned)[1])
    return directories


def active_directories(
    mod_ids: list[str], packages: dict[str, set[Path]], game_version: tuple[int, ...]
) -> list[tuple[str, Path]]:
    selected: list[tuple[str, Path]] = []
    seen: set[tuple[str, Path]] = set()
    for mod_id in mod_ids:
        for package in sorted(packages.get(mod_id, set())):
            for directory in effective_directories(package, game_version):
                key = (mod_id, directory.resolve())
                if key not in seen:
                    selected.append((mod_id, directory))
                    seen.add(key)
    return selected


SOUND_BLOCK = re.compile(r"(?ms)^\s*sound\s+([^\s{]+)\s*\{(.*?)^\s*}")
CATEGORY_LINE = re.compile(r"(?m)^\s*category\s*=\s*([^,;\r\n]+)")


def sounds_from_directory(directory: Path, source: str) -> list[tuple[str, str, str]]:
    found: list[tuple[str, str, str]] = []
    media = directory / "media"
    if not media.is_dir():
        return found
    for path in media.rglob("*.txt"):
        text = path.read_text(encoding="utf-8", errors="ignore")
        for raw_name, body in SOUND_BLOCK.findall(text):
            match = CATEGORY_LINE.search(body)
            if not match:
                continue
            category = match.group(1).strip().rstrip(",;").strip().strip('"').strip()
            name = raw_name.strip().strip('"')
            if category not in {"Master", "None", ""} and name:
                found.append((name, category, source))
    return found


def collect_visible_sounds(selected: list[tuple[str, Path]]) -> tuple[dict[str, set[str]], dict[str, set[str]]]:
    sound_categories: dict[str, set[str]] = defaultdict(set)
    category_sources: dict[str, set[str]] = defaultdict(set)

    game_sounds = GAME / "media" / "scripts" / "generated" / "sounds"
    for path in game_sounds.rglob("*.txt"):
        text = path.read_text(encoding="utf-8", errors="ignore")
        for raw_name, body in SOUND_BLOCK.findall(text):
            match = CATEGORY_LINE.search(body)
            if not match:
                continue
            category = match.group(1).strip().rstrip(",;").strip().strip('"').strip()
            name = raw_name.strip().strip('"')
            if category not in {"Master", "None", ""} and name:
                sound_categories[name].add(category)
                category_sources[category].add("ProjectZomboid")

    for mod_id, directory in selected:
        if mod_id == SELF_ID:
            continue
        for name, category, source in sounds_from_directory(directory, mod_id):
            sound_categories[name].add(category)
            category_sources[category].add(source)
    return sound_categories, category_sources


def collect_active_cn_catalogs(selected: list[tuple[str, Path]]) -> tuple[dict[str, str], list[Path]]:
    merged: dict[str, str] = {}
    sources: list[Path] = []
    for mod_id, directory in selected:
        if mod_id == SELF_ID:
            continue
        path = directory / "media" / "lua" / "shared" / "Translate" / "CN" / "GameSound.json"
        if path.is_file():
            merged.update(read_json_relaxed(path))
            sources.append(path)
    return merged, sources


def split_identifier(name: str) -> list[str]:
    text = re.sub(r"([a-z])([A-Z])", r"\1 \2", name)
    text = re.sub(r"([A-Z])([A-Z][a-z])", r"\1 \2", text)
    text = re.sub(r"(\d)([A-Z])", r"\1 \2", text)
    text = re.sub(r"[_/%\-:]+", " ", text)
    return re.findall(r"[A-Za-z0-9]+", text)


def readable_identifier(name: str) -> str:
    return " ".join(split_identifier(name)) or name


INSTRUMENTS = {
    "Guitar": "吉他",
    "Harmonica": "口琴",
    "Saxophone": "萨克斯",
    "Trumpet": "小号",
    "Flute": "长笛",
    "Violin": "小提琴",
    "Banjo": "班卓琴",
    "Keytar": "肩背键盘",
    "Piano": "钢琴",
    "Vocal": "人声",
}

STYLE_TOKENS = ("Electric", "Acoustic", "Duet", "Bass", "Vocal", "F", "M")

WATER_SOURCES = {"Dispenser": "饮水机", "Lake": "湖中", "Tap": "水龙头", "Toilet": "马桶", "River": "河中"}
WATER_CONTAINERS = {
    "Bottle": "瓶子",
    "Ceramic": "陶瓷容器",
    "Glass": "玻璃容器",
    "MetalBig": "金属大容器",
    "MetalMedium": "金属中容器",
    "PlasticBig": "塑料大容器",
    "PlasticMedium": "塑料中容器",
    "Small": "小容器",
}


def translate_song(name: str, animals: dict[str, str]) -> str | None:
    for instrument, base in INSTRUMENTS.items():
        if not name.startswith(instrument):
            continue
        rest = name[len(instrument):]
        match = re.search(r"\d{2}", rest)
        if not match:
            continue
        title = rest[match.end():]
        if not title or title[0] not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
            continue
        parts: list[str] = []
        style = rest[: match.start()]
        i = 0
        while i < len(style):
            for token in STYLE_TOKENS:
                if style.startswith(token, i):
                    parts.append(token)
                    i += len(token)
                    break
            else:
                parts = []
                break
        if not parts and style:
            continue
        if instrument == "Vocal":
            if "F" in parts:
                base = "女声"
            elif "M" in parts:
                base = "男声"
            else:
                base = "人声"
        elif instrument == "Guitar":
            if "Electric" in parts and "Bass" in parts:
                base = "电贝斯"
            elif "Electric" in parts:
                base = "电吉他"
            elif "Acoustic" in parts:
                base = "原声吉他"
        if "Duet" in parts:
            base += "二重奏"
        if "Vocal" in parts and instrument != "Vocal":
            base += "（人声）"
        return f"{base} {match.group()}：{readable_identifier(title)}"
    return None


def translate_water(name: str) -> str | None:
    if not name.startswith("GetWaterFrom"):
        return None
    rest = name[len("GetWaterFrom"):]
    for source, cn in WATER_SOURCES.items():
        if rest.startswith(source):
            remainder = rest[len(source):]
            label = f"从{cn}装水"
            if remainder in WATER_CONTAINERS:
                return label + "到" + WATER_CONTAINERS[remainder]
            if remainder:
                return label + "到" + readable_identifier(remainder)
            return label
    return None


def translate_pickup(name: str, animals: dict[str, str]) -> str | None:
    match = re.fullmatch(r"(PickUp|PutDown|Pet)Animal(Dead)?(.+)", name)
    if not match or match.group(3) not in animals:
        return None
    action = {"PickUp": "抱起", "PutDown": "放下", "Pet": "抚摸"}[match.group(1)]
    dead = "死去的" if match.group(2) else ""
    return f"{action}{dead}{animals[match.group(3)]}"


def legacy_main() -> int:
    if not LEXICON.is_file():
        raise FileNotFoundError(f"Lexicon source not found: {LEXICON}")

    source = LEXICON.read_text(encoding="utf-8")
    exact = lua_map(source, "exact")
    animals = lua_map(source, "animals")
    animal_actions = lua_map(source, "animalActions")
    rat_places = lua_map(source, "ratPlaces")
    thump_materials = lua_map(source, "thumpMaterials")
    butchering = lua_map(source, "butchering")
    words = lua_map(source, "words")
    words.update(lua_map(source, "additionalWords"))
    words.update(animals)
    words.update(VOICE_WORDS)
    words.update({
        "Music": "音乐", "Wall": "墙", "Cat": "猫", "Dog": "狗",
        "Complete": "完成", "Critical": "危急", "Dreamscape": "梦幻氛围",
        "Drumbeats": "鼓点", "Electrobeats": "电子节拍", "Error": "错误",
        "Install": "安装", "Keyboard": "键盘", "Lofi": "低保真音乐",
        "Password": "密码", "Sweep": "清扫", "Suppressed": "消音",
        "Typing": "打字", "Unclog": "疏通", "Warn": "警告",
    })
    phrases = lua_phrases(source)

    game_version = current_game_version()
    mods_file = latest_save_mods_file()
    mod_ids = active_mod_ids(mods_file)
    packages = discover_active_packages(mod_ids)
    selected = active_directories(mod_ids, packages, game_version)
    sound_categories, category_sources = collect_visible_sounds(selected)

    official_path = GAME / "media" / "lua" / "shared" / "Translate" / "CN" / "GameSound.json"
    official = read_json_relaxed(official_path)
    community, community_paths = collect_active_cn_catalogs(selected)
    baseline: dict[str, str] = dict(official)
    baseline.update(community)

    def split_animal_action(remainder: str) -> tuple[str | None, str | None]:
        matches = [action for action in animal_actions if remainder.endswith(action)]
        if not matches:
            return None, None
        action = max(matches, key=len)
        return remainder[: -len(action)], animal_actions[action]

    def translate_animal(name: str) -> str | None:
        for prefix, kind in (
            ("AnimalVoice", "叫声"),
            ("AnimalFootsteps", "脚步"),
            ("AnimalFoley", "动作"),
        ):
            if name.startswith(prefix):
                animal_key, action = split_animal_action(name[len(prefix) :])
                if animal_key in animals and action:
                    return f"{animals[animal_key]}{kind}：{action}"
        if name.startswith("AnimalRatScuttle"):
            place = name[len("AnimalRatScuttle") :]
            if place in rat_places:
                return f"大鼠：{rat_places[place]}"
        if name.startswith("AnimalThump"):
            material = name[len("AnimalThump") :]
            if material in thump_materials:
                return thump_materials[material]
        if name.startswith("Butchering"):
            action = name[len("Butchering") :]
            if action in butchering:
                return butchering[action]
        return None

    def tokenize(name: str) -> str:
        text = name
        translated_phrases: list[str] = []
        for phrase, translation in phrases:
            if phrase in text:
                marker = f" QZPHRASE{len(translated_phrases) + 1} "
                text = text.replace(phrase, marker)
                translated_phrases.append(translation)
        result: list[str] = []
        for token in split_identifier(text):
            phrase_match = re.fullmatch(r"QZPHRASE(\d+)", token)
            if phrase_match:
                result.append(translated_phrases[int(phrase_match.group(1)) - 1])
                continue
            numbered = re.fullmatch(r"([A-Za-z]+)(\d+)", token)
            if numbered and numbered.group(1) in words:
                result.append(words[numbered.group(1)] + numbered.group(2))
            else:
                result.append(words.get(token, token))
        return " - ".join(result) or "未命名音效"

    def translate_aw(name: str) -> str | None:
        if not name.startswith("AW_"):
            return None
        tokens = name.split("_")
        if len(tokens) < 3:
            return f"AW 武器音效：{readable_identifier(name[3:])}"
        model = AW_MODELS.get(tokens[1], tokens[1])
        details = [AW_PARTS.get(token, words.get(token, token)) for token in tokens[2:]]
        return f"AW {model}：{' - '.join(details)}"

    def translate_voice(name: str) -> str:
        text = name
        translated_phrases: list[str] = []
        for phrase, translation in phrases:
            if phrase in text:
                marker = f" QZPHRASE{len(translated_phrases) + 1} "
                text = text.replace(phrase, marker)
                translated_phrases.append(translation)
        translated: list[str] = []
        for token in split_identifier(text):
            phrase_match = re.fullmatch(r"QZPHRASE(\d+)", token)
            if phrase_match:
                translated.append(translated_phrases[int(phrase_match.group(1)) - 1])
                continue
            numbered = re.fullmatch(r"([A-Za-z]+)(\d+)", token)
            if numbered:
                base = VOICE_WORDS.get(numbered.group(1), words.get(numbered.group(1), numbered.group(1)))
                translated.append(base + " " + numbered.group(2))
            else:
                translated.append(VOICE_WORDS.get(token, words.get(token, token)))
        return "语音：" + " - ".join(translated)

    def translate_raccoon_city(name: str) -> str:
        exact_rc = {
            "PassWordBotton": "密码按钮",
            "PassWordError": "密码错误",
            "GarageGateOpen": "车库门打开",
            "injection": "注射",
            "badgeorgan": "徽章机关",
            "benellifire": "伯奈利霰弹枪射击",
            "benellifirerack": "伯奈利霰弹枪上膛",
            "benellireload": "伯奈利霰弹枪换弹",
            "qibaofire": "奇宝武器射击",
            "qibaoreload": "奇宝武器换弹",
            "SamuraiEdge": "武士之刃手枪射击",
            "SamuraiEdgeSuppressed": "武士之刃手枪消音射击",
            "slide": "滑动机关",
            "Shimen": "石门机关",
            "ResidentEvilPolice": "生化危机警察语音",
        }
        if name in exact_rc:
            return "浣熊市环境音效：" + exact_rc[name]
        groups = {
            "MyGoDeng": "灯光组",
            "MyGoAiYing": "环境组 A",
            "MyGoLeNai": "环境组 B",
            "MyGoLiXi": "环境组 C",
            "MyGoSuShi": "环境组 D",
        }
        for prefix, label in groups.items():
            if name.startswith(prefix):
                suffix = name[len(prefix) :]
                suffix = suffix.replace("Music", "音乐 ")
                return f"浣熊市环境音效：{label} {suffix.strip()}"
        return "浣熊市环境音效：" + tokenize(name)

    def translate_music(name: str, category: str) -> str:
        prefix = CATEGORY_TRANSLATIONS.get(category, "音乐")
        jukebox_actions = {
            "AfterTurnOn": "开机后",
            "Running": "运转中",
            "Switch": "切换",
            "TurnOff": "关机",
            "TurnOn": "开机",
        }
        if name.startswith("Jukebox"):
            for action, label in jukebox_actions.items():
                if name.startswith("Jukebox" + action):
                    num = name[len("Jukebox" + action):]
                    return f"点唱机：{label} {num}".rstrip()
        for style, label in MUSIC_STYLE_WORDS.items():
            match = re.match(rf"{re.escape(style)}(\d+)", name, re.IGNORECASE)
            if match:
                num = match.group(1)
                remainder = name[match.end():]
                if remainder:
                    return f"{prefix}：{label} {num} {readable_identifier(remainder)}"
                return f"{prefix}：{label} {num}"
        for style, label in MUSIC_STYLE_WORDS.items():
            if name.lower() == style.lower():
                return f"{prefix}：{label}"
        media = ""
        remainder = name
        for marker, label in (("Cassette", "盒式磁带"), ("Vinyl", "黑胶唱片")):
            if name.startswith(marker):
                media = label + " - "
                remainder = name[len(marker) :]
                break
        return f"{prefix}：{media}{readable_identifier(remainder)}"

    def translate_custom(name: str, category: str) -> str:
        if name in EXACT_CUSTOM_SOUNDS:
            return EXACT_CUSTOM_SOUNDS[name]
        aw = translate_aw(name)
        if aw:
            return aw
        if category == "Animal" and name.startswith("CDChi"):
            return "吉娃娃：" + tokenize(name[len("CDChi") :])
        if category == "ATA":
            remainder = re.sub(r"^ATA2?", "", name)
            return "ATA 车辆音效：" + tokenize(remainder)
        if category in {"True Music", "Oldies", "Menu"}:
            return translate_music(name, category)
        if category == "Voice":
            return translate_voice(name)
        if category == "Daisy:effects":
            match = re.fullmatch(r"(Cat|Dog)Sound(\d+)", name)
            if match:
                animal = "猫" if match.group(1) == "Cat" else "狗"
                return f"雏菊县环境音效：{animal}叫声 {match.group(2)}"
        if category == "DJ":
            patterns = {
                "DJLoopsdreamscape": "梦幻氛围循环",
                "DJLoopsdrumbeats": "鼓点循环",
                "DJLoopselectrobeats": "电子节拍循环",
                "DJLoopslofi": "低保真音乐循环",
            }
            for prefix_name, label in patterns.items():
                if name.startswith(prefix_name):
                    return f"DJ 音效：{label} {name[len(prefix_name):]}"
        if category == "RaccoonCity:effects":
            return translate_raccoon_city(name)
        prefix = CATEGORY_TRANSLATIONS.get(category)
        translated = tokenize(name)
        if prefix:
            return f"{prefix}：{translated}"
        if contains_han(translated):
            return translated
        return f"模组音效：{translated}"

    def translate(name: str, categories: set[str]) -> str:
        if name in EXACT_CUSTOM_SOUNDS:
            return EXACT_CUSTOM_SOUNDS[name]
        if name in exact:
            return exact[name]
        animal = translate_animal(name)
        if animal:
            return animal
        song = translate_song(name, animals)
        if song:
            return song
        water = translate_water(name)
        if water:
            return water
        pickup = translate_pickup(name, animals)
        if pickup:
            return pickup
        category = next((candidate for candidate in CUSTOM_CATEGORY_PRIORITY if candidate in categories), "")
        if not category:
            category = sorted(categories)[0] if categories else ""
        if category in CUSTOM_CATEGORY_PRIORITY:
            return translate_custom(name, category)
        music_prefixes = {
            "NewMusicJayChou": "周杰伦音乐",
            "NewMusicVOCALOID": "VOCALOID 音乐",
            "MikuModHatsuneMiku": "初音未来音乐",
            "Milipack": "音乐包",
        }
        for prefix, label in music_prefixes.items():
            if name.startswith(prefix):
                return f"{label}：{readable_identifier(name[len(prefix):])}"
        translated = tokenize(name)
        return translated if contains_han(translated) else f"模组音效：{translated}"

    additions: dict[str, str] = {}
    discovered_categories = set(category_sources) | set(CATEGORY_TRANSLATIONS)
    exact_categories = {key: value for key, value in exact.items() if key in discovered_categories}
    all_category_translations = dict(exact_categories)
    all_category_translations.update(CATEGORY_TRANSLATIONS)
    for category in sorted(discovered_categories):
        key = f"GameSound_Category_{category}"
        value = all_category_translations.get(category)
        if key not in baseline and value:
            additions[key] = value

    for name in sorted(sound_categories):
        key = f"GameSound_{name}"
        if key not in baseline or not contains_han(baseline[key]):
            additions[key] = translate(name, sound_categories[name])

    if not all(contains_han(value) for value in additions.values()):
        offenders = [f"{key}={value}" for key, value in additions.items() if not contains_han(value)]
        raise RuntimeError("Generated values without Chinese context: " + "; ".join(offenders[:20]))

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(
        json.dumps(additions, ensure_ascii=False, indent=4) + "\n",
        encoding="utf-8",
        newline="\n",
    )

    combined = dict(baseline)
    combined.update(additions)
    missing_sounds = [name for name in sound_categories if not contains_han(combined.get(f"GameSound_{name}", ""))]
    missing_categories = [
        category
        for category in discovered_categories
        if not contains_han(combined.get(f"GameSound_Category_{category}", ""))
    ]
    if missing_sounds or missing_categories:
        raise RuntimeError(
            f"Missing Chinese after generation: categories={missing_categories[:20]}, "
            f"sounds={missing_sounds[:20]}"
        )

    print(f"game_version={'.'.join(map(str, game_version))}")
    print(f"mods_file={mods_file or 'not found'}")
    print(f"active_mod_ids={len(mod_ids)}")
    print(f"matched_mod_ids={len(packages)}")
    print(f"selected_mod_layers={len(selected)}")
    print(f"visible_categories={len(discovered_categories)}")
    print(f"visible_sounds={len(sound_categories)}")
    print(f"official_entries={len(official)}")
    print(f"active_cn_catalogs={len(community_paths)}")
    print(f"generated_entries={len(additions)}")
    print(f"missing_categories_after_generation={len(missing_categories)}")
    print(f"missing_sounds_after_generation={len(missing_sounds)}")
    print(f"output={OUTPUT}")
    return 0


def main() -> int:
    # Preserve the hand-reviewed 1.4 catalog and scan every installed package.
    from build_local_catalog import main as build_local
    return build_local()


if __name__ == "__main__":
    sys.exit(main())

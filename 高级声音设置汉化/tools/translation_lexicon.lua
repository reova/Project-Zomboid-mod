require "OptionScreens/ISGameSounds"

AdvancedSoundCN = AdvancedSoundCN or {}

local MOD_TAG = "AdvancedSoundCN"

-- These labels are passed to addPage() only when the vanilla CN GameSound
-- catalogue has no entry for the category.
local exact = {
    Animals = "动物",
    Animal = "动物",
    UI = "界面",
    AUTO = "自动",
    Item = "物品",
    Meta = "远景事件",
    Music = "音乐",
    Object = "物件",
    Player = "玩家",
    Vehicle = "车辆",
    World = "世界",
    Zombie = "僵尸",
}

local animals = {
    BabyRabbit = "幼兔",
    BabyRaccoon = "浣熊幼崽",
    TurkeyPoult = "火鸡幼崽",
    Chicken = "鸡",
    Chick = "小鸡",
    Rabbit = "兔子",
    Raccoon = "浣熊",
    Piglet = "小猪",
    Boar = "公野猪",
    Buck = "公鹿",
    Bull = "公牛",
    Calf = "小牛",
    Cow = "母牛",
    Doe = "母鹿",
    Fawn = "幼鹿",
    Lamb = "羔羊",
    Mouse = "老鼠",
    Rat = "大鼠",
    Sheep = "绵羊",
    Sow = "母猪",
    Turkey = "火鸡",
    Pig = "猪",
}

local animalActions = {
    IdlePeck = "闲时啄食",
    IdleWalk = "闲时走动",
    IdleFly = "闲时扑翅",
    WalkFront = "前脚行走",
    WalkBack = "后脚行走",
    BodyFall = "倒地",
    Bodyfall = "倒地",
    Stressed = "受惊",
    Scratching = "抓挠",
    Grooming = "梳理羽毛",
    Attack = "攻击",
    Death = "死亡",
    Fight = "打斗",
    Idle = "闲时叫声",
    Pain = "疼痛",
    Run = "奔跑",
    Walk = "行走",
}

local ratPlaces = {
    Ceiling = "天花板内窜动",
    Cupboard = "橱柜内窜动",
    Wall = "墙内窜动",
}

local thumpMaterials = {
    ChainlinkFence = "撞击铁丝网",
    MetalPoleGate = "撞击金属杆门",
    Generic = "撞击物体",
    Metal = "撞击金属",
}

local butchering = {
    AddCorpse = "屠宰：挂上尸体",
    BleedCorpse = "屠宰：尸体放血",
    GatherBones = "屠宰：收集骨头",
    GatherMeatLarge = "屠宰：收集大块肉",
    GatherMeatSmall = "屠宰：收集小块肉",
    RemoveCorpse = "屠宰：取下尸体",
    RemoveHead = "屠宰：切下头部",
    SkinCorpse = "屠宰：剥皮",
}

-- Longer phrases are normalized before CamelCase tokenization.
-- Order matters: a phrase that is a substring of another must come first.
local phrases = {
    -- 常见动作组合（按名称长度降序排列）
    { "AddBaitToFishingLine", "往鱼线上挂鱼饵" },
    { "RemoveBaitFromFishingLine", "从鱼线上取下鱼饵" },
    { "RemoveBaitToFishingLine", "从鱼线上取下鱼饵" },
    { "CanisterAddFuelFromGasPump", "在加油站给油罐加油" },
    { "CanisterAddFuelSiphon", "用虹吸管给油罐加油" },
    { "VehicleAddFuelFromCanister", "用油罐给车辆加油" },
    { "VehicleAddFuelFromGasPump", "在加油站给车辆加油" },
    { "OldGeneratorFailedToStart", "老式发电机启动失败" },
    { "FirstAidRemoveFromWound", "从伤口取出物品" },
    { "WaterDispenserAddBottle", "往饮水机放入水瓶" },
    { "AnimalFeederEmptyWater", "倒掉喂食器中的水" },
    { "AnimalFeederAddFeed", "往喂食器添加饲料" },
    { "AnimalFeederAddWater", "往喂食器加水" },
    { "AddDryItemInBeverage", "将干燥物品泡入饮料" },
    { "AddWetItemInBeverage", "将潮湿物品放入饮料" },
    { "AddItemInBeverage", "将物品放入饮料" },
    { "DropSoilFromDirtBag", "从泥袋中倒出泥土" },
    { "DropSoilFromGravelBag", "从碎石袋中倒出碎石" },
    { "DropSoilFromSandBag", "从沙袋中倒出沙子" },
    { "DropSoilFromShovel", "从铲子上倒掉泥土" },
    { "DropSoilFromTrowel", "从泥铲上倒掉泥土" },
    { "EmptyBowlFromFood", "倒掉碗中的食物" },
    { "EmptyBowlFromSoup", "倒掉碗中的汤" },
    { "EmptyBowlFromWater", "倒掉碗中的水" },
    { "EmptyPotFromWater", "倒掉锅中的水" },
    { "LogAddToStack", "把原木放入木堆" },
    { "LogRemoveFromStack", "从木堆取出原木" },
    { "DrinkingFromBottleGlass", "用玻璃瓶喝水" },
    { "DrinkingFromBottlePlastic", "用塑料瓶喝水" },
    { "DrinkingFromCarton", "喝纸盒装饮料" },
    { "DrinkingFromGeneric", "喝水" },
    { "DrinkingFromMug", "用马克杯喝水" },
    { "DrinkingFromPool", "喝泳池水" },
    { "DrinkingFromRiver", "喝河水" },
    { "DrinkingFromToilet", "喝马桶水" },
    { "DrinkingFromCan", "喝罐装饮料" },
    { "OldGeneratorAddFuel", "给老式发电机加油" },
    { "GeneratorAddFuel", "给发电机加油" },
    { "FireplaceAddFuel", "给壁炉添加燃料" },
    { "CampfireAddFuel", "给营火添加燃料" },
    { "BBQRegularAddFuel", "给烧烤炉添加木炭" },
    { "VehicleAddFuel", "给车辆加油" },
    { "VehicleGoToSleep", "车辆熄火待机" },
    { "VehicleDoorIsLocked", "车门已上锁" },
    { "AntiqueOvenDoorClose", "古董烤箱关门" },
    { "AntiqueOvenDoorOpen", "古董烤箱开门" },
    { "MicrowaveDoorClose", "微波炉关门" },
    { "MicrowaveDoorOpen", "微波炉开门" },
    { "StoveDoorClose", "炉灶关门" },
    { "StoveDoorOpen", "炉灶开门" },
    { "BBQDoorClose", "烧烤炉关门" },
    { "BBQDoorOpen", "烧烤炉开门" },
    { "AddBarricadeMetal", "搭建金属路障" },
    { "AddFoodLarge", "放入大份食物" },
    { "AddFoodMedium", "放入中份食物" },
    { "AddFoodSmall", "放入小份食物" },
    { "AddCigarette", "点燃香烟" },
    { "MapAddNote", "在地图上添加笔记" },
    { "MapAddSymbol", "在地图上添加符号" },
    { "MetalDrumAddLogs", "往油桶中添加原木" },
    { "LandDeathFromFall", "坠落摔死" },
    { "LandHeavyFromFall", "重重摔落" },
    { "FeedFromMother", "幼崽吃奶" },
    { "PickUpTruck", "皮卡" },
    { "PickUpVan", "皮卡厢型车" },
    { "ClickToStart", "点击开始" },
    { "IsLocked", "已上锁" },
    { "DoorAmbiance", "房门环境声" },
    { "BodyClean", "洗澡" },
    { "BanjoNote", "班卓琴音符" },
    { "ToiletUnclog", "疏通马桶" },
    { "GuitarElectricBass", "电贝斯" },
    { "GuitarElectric", "电吉他" },
    { "GuitarAcoustic", "原声吉他" },
    { "BrokenElectricGuitarNeck", "断裂电吉他琴颈" },
    { "BrokenElectricBassNeck", "断裂电贝斯琴颈" },
    { "BrokenAcousticGuitarNeck", "断裂原声吉他琴颈" },
    { "BrokenAcousticGuitar", "断裂原声吉他" },
    { "AcousticGuitar", "原声吉他" },
    { "ElectricGuitar", "电吉他" },
    { "ElectricBass", "电贝斯" },
    { "SportsPadding", "运动护垫" },
    { "SportsCar", "跑车" },
    { "DesertEagle", "沙漠之鹰" },
    { "VehicleDoor", "车门" },
    { "SawnOff", "短管" },
    { "DoubleBarrel", "双管" },
    -- 人声与角色语音
    { "cuteVoiceFemale", "萌系女声" },
    { "cuteVoiceMale", "萌系男声" },
    { "PainFromRunIntoWall", "撞墙" },
    { "PainFromGlassCut", "被玻璃割伤" },
    { "PainFromFallHigh", "高处坠落受伤" },
    { "PainFromFallLow", "低处坠落受伤" },
    { "PainFromHitBlunt", "被钝器击中" },
    { "PainFromLacerate", "撕裂伤" },
    { "PainFromScratch", "被抓伤" },
    { "PainFromBite", "被咬伤" },
    { "VoiceFemale", "女声" },
    { "VoiceMale", "男声" },
    { "ApplyBandage", "包扎绷带" },
    { "ClimbWindow", "爬窗" },
    { "DeathAlone", "独自死亡" },
    { "DeathEaten", "被啃食致死" },
    { "DeathFall", "坠落身亡" },
    { "DrunkHic", "醉酒打嗝" },
    { "P4AddictedToWeight", "P4 模组音效：对体重成瘾" },
    { "NMZomboid", "NM 模组音效：僵尸" },
    { "NM_Beep", "NM 模组音效：哔声" },
    { "DynamicHordeWanderingWarning", "动态尸潮游荡警告" },
    { "DynamicHordeWarning", "动态尸潮警告" },
    { "OxygenRefill_Airbottle", "氧气瓶加氧" },
    { "PeelingSounds", "剥皮声" },
    { "SnapPaperclip", "掰折回形针" },
    { "WeighGunpowder", "称量火药" },
    { "PolishCasing", "擦拭弹壳" },
    { "EggBreaking", "鸡蛋破裂" },
    { "FilterDrip", "滤水器滴水" },
    { "M1Ping", "M1 步枪弹壳声" },
    { "WokCook", "炒锅烹饪" },
    { "atmBip", "ATM 机哔声" },
    { "computerBoot", "电脑开机" },
    { "creditCard", "信用卡" },
    { "ircNotification", "IRC 通知" },
    { "AnimalFoleyShearSheepElectric", "电动剪羊毛" },
    { "AnimalFoleyShearSheepManual", "手动剪羊毛" },
    { "AnimalFoleyEatGrass", "动物吃草" },
    { "AerosolBombEquip", "装备喷雾炸弹" },
    { "AerosolBombExplode", "喷雾炸弹爆炸" },
    { "AerosolBombThrow", "投掷喷雾炸弹" },
    { "AntiqueOvenTransferItem", "往古董烤箱放入物品" },
    { "BBQTransferItem", "往烧烤炉放入物品" },
    { "AntiqueOven", "古董烤箱" },
    { "PropaneTank", "丙烷气罐" },
    { "ScrapCleaver", "废料砍刀" },
    { "AttachRopeAnimal", "给动物系绳" },
    { "AttachRopeTree", "在树上系绳" },
    { "BeginRemoveBarricadePlankCrowbar", "开始用撬棍拆木板路障" },
    { "BinDumpster", "垃圾箱" },
    { "BirdInMetalTrap", "鸟进入金属陷阱" },
    { "Blow_Torch", "喷灯" },
    { "BodyHitGround", "身体砸向地面" },
    { "BoxOfRounds", "子弹盒" },
    { "BoxOfShells", "霰弹盒" },
    { "BreakFurnitureCeramic", "砸坏陶瓷家具" },
    { "BreakFurnitureMetal", "砸坏金属家具" },
    { "BreakGlassItem", "打碎玻璃物品" },
    -- 车辆与杂项短语
    { "OffRoad", "越野车" },
    { "StationWagon", "旅行车" },
    { "StepVan", "厢式货车" },
    { "MuscleCar", "肌肉车" },
    { "CashRegister", "收银机" },
    { "ColdUnit", "冷藏机组" },
    { "ClothesRack", "晾衣架" },
    { "DryingRack", "晾晒架" },
    { "ChickenCoop", "鸡舍" },
    { "CookieJar", "饼干罐" },
    { "CastorChair", "转椅" },
    { "LaserTagGun", "激光枪战枪" },
    { "FireCracker", "鞭炮" },
    { "TickBox", "勾选框" },
    { "TickTock", "滴答声" },
    { "WringOut", "拧干" },
    { "FullAuto", "全自动" },
    { "TuneIn", "调谐" },
    { "SitDown", "坐下" },
    { "StandUp", "站起" },
    { "OnGround", "在地上" },
    { "BathSighLong", "沐浴长叹" },
    { "SighLong", "长叹" },
    { "ClimbOverFenceHigh", "翻越高围栏" },
    { "ClimbOverFenceLow", "翻越矮围栏" },
    { "ReelFishingLine", "收钓鱼线" },
    { "DigFurrowWithHands", "徒手挖田垄" },
    { "DigFurrowWithShovel", "用铲子挖田垄" },
    { "DigFurrowWithTrowel", "用泥铲挖田垄" },
    { "OpenCannedFoodWithCanOpener", "用开罐器打开罐头" },
    { "OpenCannedFoodWithKnife", "用刀打开罐头" },
    { "OpenCannedFoodWithTab", "拉环打开罐头" },
    { "MakeFireNotchedPlank", "用开槽木板生火" },
    { "CorpseGrabByArms", "抓住尸体手臂" },
    { "CorpseGrabByLegs", "抓住尸体双腿" },
    { "CorpseDropByArms", "放下尸体" },
    { "CorpseDropByLegs", "放下尸体" },
    { "CorpseThrowOutWindow", "把尸体扔出窗外" },
    { "PutItemInFridge", "把物品放入冰箱" },
    { "PlayingDiceRollDouble", "掷骰子（双数）" },
    { "PlayingDiceRollSingle", "掷骰子（单数）" },
    { "UnclogFull", "完全疏通" },
    { "WaterDispenserRemoveBottle", "从饮水机取下水瓶" },
    { "CorpseHighEffort", "搬运尸体（用力）" },
    { "CorpseLowEffort", "搬运尸体" },
    { "FightOrFlight", "战或逃" },
    { "MaybeWeCanWinThis", "也许我们能赢" },
    { "TheZombieThreat", "僵尸威胁" },
    { "TheyWereOnceHere", "他们曾在这里" },
    { "WhatWasLost", "失去的一切" },
    { "WhereIsEveryone", "大家都去哪了" },
    -- 生活/家电/杂项音效
    { "CandleBlow", "吹灭蜡烛" },
    { "IceBreaking", "破冰" },
    { "FoodSlicing", "切食物" },
    { "FryingSounds", "煎炸声" },
    { "WhippedCream", "奶油" },
    { "WhiskBowl", "打蛋碗" },
    { "Brush_Teeth", "刷牙" },
    { "Spray_Perfume", "喷香水" },
    { "Smell_Sniff", "闻气味" },
    { "WriteSongPencil", "用铅笔写歌" },
    { "WriteSongPen", "用笔写歌" },
    { "WriteSongSting", "写歌提示音" },
    { "openCloseCabinet", "打开或关闭橱柜" },
    { "FortuneTeller", "占卜机" },
    { "PowerDown", "关机" },
    { "PowerOn", "开机" },
    { "GFClock", "落地钟" },
    { "PZLevelSound", "PZ 升级音效" },
    { "IsItlove", "Is It Love" },
    { "InvWorkbench_Explosion", "物品栏工作台爆炸" },
    { "InvWorkbench_Tend", "物品栏工作台维护" },
    { "NewMicrowave", "新型微波炉" },
    { "StarlitError", "Starlit 模组错误音效" },
    { "FullBladder", "尿急" },
    { "Speed_UP", "加速" },
    { "Speed_DOWN", "减速" },
    { "PencilCase", "铅笔盒" },
    { "BurstLong", "长喷发" },
    { "Fireworks_SETOFF", "点燃烟花" },
    { "Toilet_Flush_Cheap", "普通马桶冲水" },
    { "Toilet_Flush_Clogged", "堵塞马桶冲水" },
    { "Toilet_Flush_Fancy", "豪华马桶冲水" },
    { "Toilet_Flush_Hanging", "挂式马桶冲水" },
    { "Toilet_Flush_Wooden", "木质马桶冲水" },
    { "JukeboxAfterTurnOn", "点唱机开机后" },
    { "JukeboxRunning", "点唱机运转中" },
    { "JukeboxSwitch", "点唱机切换" },
    { "JukeboxTurnOff", "点唱机关机" },
    { "JukeboxTurnOn", "点唱机开机" },
    -- 动作重复或误译的武器名
    { "BrokenNailSpikedFieldHockeyStick", "断裂钉刺曲棍球杆" },
    { "BrokenNailedBaseballBat", "断裂钉刺棒球棍" },
    { "BrokenNailLargeBranch", "断裂钉刺大树枝" },
    { "BrokenNailLongHandle", "断裂钉刺长柄" },
    { "BrokenFieldHockeyStick", "断裂曲棍球杆" },
    { "BrokenGardenToolHandle", "断裂园艺工具柄" },
    { "BrokenBaseballBat", "断裂棒球棍" },
    { "BrokenLargeBranch", "断裂大树枝" },
    { "BrokenLongHandle", "断裂长柄" },
    { "BrokenLongStick", "断裂长棍" },
    { "BrokenBanjoNeck", "断裂班卓琴琴颈" },
    { "BrokenCrudeSword", "断裂粗制剑" },
    { "BrokenScrapSword", "断裂废料剑" },
    { "BrokenSword", "断裂剑" },
    { "BrokenKatana", "断裂武士刀" },
    { "MetalworkingPunch", "金工冲子" },
    { "MetalBaseballBatSawBlade", "锯条金属棒球棍" },
    { "BarbedWireIceHockeyStick", "带刺铁丝冰球杆" },
    { "ScrapMorningstarShort", "废料短晨星锤" },
    { "NailSpikedBrokenWoodenStick", "钉刺断木棍" },
    { "NailSpikedFieldHockeyStick", "钉刺曲棍球杆" },
    { "NailSpikedWoodenStick", "钉刺木棍" },
    { "BrokenWoodenStick", "断木棍" },
    { "NailSpikedShortBat", "钉刺短棒球棍" },
    { "RailSpikedShortBat", "道钉短棒球棍" },
    { "SawBladeFieldHockeyStick", "锯条曲棍球杆" },
    { "SawBladeBaseballBat", "锯条棒球棍" },
    { "SawBladeLongHandle", "锯条长柄" },
    { "SawBladeShortBat", "锯条短棒球棍" },
    { "SawBladeCudgel", "锯条短棍" },
    { "SawBladeHatchet", "锯条手斧" },
    { "SpikedPickAxeHandle", "带刺镐柄" },
    { "FireHardenedCraftedSpear", "火烤硬化自制矛" },
    { "LargeBoneClubSpiked", "带刺大骨棒" },
    { "BoneClubSpiked", "带刺骨棒" },
    { "JawboneMorningstar", "颚骨晨星锤" },
    { "JawboneAxe", "颚骨斧" },
    { "JawboneClub", "颚骨棍" },
    { "TableLegBrokenNails", "钉刺断裂桌腿" },
    { "TableLegBroken", "断裂桌腿" },
    { "TableLegNails", "钉刺桌腿" },
    { "TableLegSawBlade", "锯条桌腿" },
    { "TableLegChain", "链条桌腿" },
    { "ChairLegNails", "钉刺椅腿" },
    { "PlankBrokenNails", "钉刺断裂木板" },
    { "PlankBrakeDisc", "刹车盘木板" },
    { "PlankSawBlade", "锯条木板" },
    { "PlankBroken", "断裂木板" },
    { "MetalBarBroken", "断裂金属杆" },
    { "CanoePaddleDouble", "双头独木舟桨" },
    { "LongHandleBrakeDisc", "刹车盘长柄" },
    { "LongHandleCan", "罐头长柄" },
    { "WoodenStickCan", "罐头木棍" },
    { "MetalPoleGateDouble", "双金属杆门" },
    { "MetalPoleGateSmall", "小型金属杆门" },
    { "WoodGateSmall", "小木门" },
    { "SlidingGlassDoor", "推拉玻璃门" },
    { "PrisonMetalDoor", "监狱金属门" },
    { "WoodShackDoor", "木屋门" },
    { "GarageDoor", "车库门" },
    { "MetalPoleGate", "金属杆门" },
    { "WoodLogGate", "原木木门" },
    { "MetalDoor", "金属门" },
    { "WoodDoor", "木门" },
    { "WoodGate", "木门" },
    { "MetalGate", "金属门" },
    { "FarmGate", "农场门" },
    { "ScrapWeaponBrakeDisc", "刹车盘废料武器" },
    { "ScrapWeaponGardenFork", "园艺叉废料武器" },
    { "ScrapWeaponRakeHead", "耙头废料武器" },
    { "ScrapWeaponSpade", "铲废料武器" },
    { "GardenForkBaseballBat", "园艺叉棒球棍" },
    { "GardenForkCudgel", "园艺叉短棍" },
    { "RakeHeadBaseballBat", "耙头棒球棍" },
    { "RakeHeadLongHandle", "耙头长柄" },
    { "RakeHeadShortBat", "耙头短棒球棍" },
    { "RailSpikeBaseballBat", "道钉棒球棍" },
    { "RailSpikeCudgel", "道钉短棍" },
    { "RailSpikeLongHandle", "道钉长柄" },
    { "RailSpikeMetalPipe", "道钉金属管" },
    { "RailSpikeTreeBranch", "道钉树枝" },
    { "NailSpikeCudgel", "钉刺短棍" },
    { "NailSpikeHandle", "钉刺柄" },
    { "NailSpikeTreeBranch", "钉刺树枝" },
    { "NailSpiked", "钉刺" },
    { "GardenFork", "园艺叉" },
    { "RakeHead", "耙头" },
    { "RailSpike", "铁路道钉" },
    { "SawBlade", "锯条" },
    { "TableLeg", "桌腿" },
    { "ChairLeg", "椅腿" },
    { "BallPeenHammer", "圆头锤" },
    { "BowlingPinNails", "钉刺保龄球瓶" },
    { "BowlingPin", "保龄球瓶" },
    { "ButterKnife", "黄油刀" },
    { "ButterflyKnife", "蝴蝶刀" },
    { "BoltCutter", "断线钳" },
    { "DumbBell", "哑铃" },
    { "FryingPan", "煎锅" },
    { "GriddlePan", "平底锅" },
    { "LetterOpener", "开信刀" },
    { "EntrenchingTool", "工兵铲" },
    { "SheetMetalSnips", "铁皮剪钳" },
    { "RatchetWrench", "棘轮扳手" },
    { "PipeWrench", "水管扳手" },
    { "OldTinOpener", "老式开罐器" },
    { "PocketKnife", "折叠小刀" },
    { "SwitchBlade", "弹簧刀" },
    { "CapGun", "火帽枪" },
    { "IcePick", "冰镐" },
    { "PickAxeHandle", "镐柄" },
    { "PickAxe", "镐" },
    { "IceAxe", "冰斧" },
    { "HandAxe", "手斧" },
    { "HandFork", "手叉" },
    { "HandScythe", "手镰刀" },
    { "HandShovel", "手铲" },
    { "TireIron", "轮胎撬棍" },
    { "SnowShovel", "雪铲" },
    { "SniperRifle", "狙击步枪" },
    { "SmithingHammer", "锻造锤" },
    { "MeatCleaver", "切肉刀" },
    { "CarvingFork", "切肉叉" },
    { "FishGaffHook", "鱼钩" },
    { "FishingRod", "钓鱼竿" },
    { "TrapperCarbine", "捕手卡宾枪" },
    { "ToyChicken", "玩具鸡" },
    { "LargeAnimalBone", "大动物骨头" },
    { "AnimalBone", "动物骨头" },
    { "BareHands", "徒手" },
    { "SpearHeadLong", "矛头长柄" },
    { "SpearHead", "矛头" },
    { "LongSpear", "长矛" },
    { "LongSpikedClub", "长钉刺棍" },
    { "CudgelBrakeDisc", "刹车盘短棍" },
    { "CudgelBone", "骨短棍" },
    { "LargeBoneClub", "大骨棒" },
    { "BoneClub", "骨棒" },
    { "BucketMaceMetal", "金属水桶锤" },
    { "BucketMaceWooden", "木制水桶锤" },
    { "KettleMaceMetal", "金属水壶锤" },
    { "KettleMaceWooden", "木制水壶锤" },
    { "MaceStoneLong", "长柄石锤矛" },
    { "MaceStone", "石锤矛" },
    { "LongMace", "长柄锤矛" },
    { "MaceBaseballBat", "棒球棍锤矛" },
    { "BlockMace", "方头锤矛" },
    { "BlockMaul", "方头大锤" },
    { "EngineMaul", "发动机大锤" },
    { "ScrapMaul", "废料大锤" },
    { "ScrapMorningstar", "废料晨星锤" },
    { "SpikeCudgel", "尖刺短棍" },
    { "SpikedBaseballBat", "带刺棒球棍" },
    { "SpikedPlank", "带刺木板" },
    { "SpikedShortBat", "带刺短棒球棍" },
    { "ShortBat", "短棒球棍" },
    { "CrudeShortSword", "粗制短剑" },
    { "ScrapShortSword", "废料短剑" },
    { "ShortSword", "短剑" },
    { "ShortSpear", "短矛" },
    { "ScrapLargeKnife", "废料大刀" },
    { "LargeKnife", "大刀" },
    { "SmallKnife", "小刀" },
    { "ToothbrushShiv", "牙刷尖刀" },
    { "MetalPipe", "金属管" },
    { "IronBarHalf", "半截铁棍" },
    { "IronRodHalf", "半截铁杆" },
    { "SteelBarHalf", "半截钢棍" },
    { "SteelRodHalf", "半截钢杆" },
    { "IronBar", "铁棍" },
    { "IronRod", "铁杆" },
    { "SteelBar", "钢棍" },
    { "MetalBar", "金属棍" },
    { "LeadPipe", "铅管" },
    { "WoodenStick", "木棍" },
    { "LongStick", "长棍" },
    { "WoodenLance", "木矛" },
    { "WoodAxe", "木斧" },
    { "RawAxe", "粗制斧" },
    { "StoneAxeLarge", "大石斧" },
    { "BreadKnife", "面包刀" },
    { "KitchenKnife", "厨刀" },
    { "HuntingKnife", "猎刀" },
    { "FightingKnife", "战斗刀" },
    { "HandguardDagger", "护手匕首" },
    { "TennisRacket", "网球拍" },
    { "BadmintonRacket", "羽毛球拍" },
    { "LacrosseStick", "长曲棍球杆" },
    { "CrudeSpear", "粗制矛" },
    { "StoneKnifeLong", "长柄石刀" },
    { "GardenToolHandle", "园艺工具柄" },
    { "CraftMineralDeposit", "开采矿物" },
    { "DamageCollapse", "损坏并倒塌" },
    { "DamageHigh", "严重损坏" },
    { "DamageLow", "轻微损坏" },
    { "InsertAmmoStart", "开始装填弹药" },
    { "InsertAmmoStop", "停止装填弹药" },
    { "InsertAmmo", "装填弹药" },
    { "EjectAmmoStart", "开始退出弹药" },
    { "EjectAmmoStop", "停止退出弹药" },
    { "EjectAmmo", "退出弹药" },
    { "BringToBear", "举枪瞄准" },
    { "AimRelease", "解除瞄准" },
    { "CartridgeFall", "弹壳落地" },
    { "ShellFall", "弹壳落地" },
    { "WalkFront", "前脚行走" },
    { "WalkBack", "后脚行走" },
    { "Bodyfall", "倒地" },
    { "BodyFall", "倒地" },
    { "Chainlink", "铁丝网" },
    { "MetalPole", "金属杆" },
    { "BaseballBat", "棒球棍" },
    { "HockeyStick", "曲棍球杆" },
    { "FirstAid", "急救" },
    { "Takeout", "外卖" },
    { "SoundTimelined", "定时音效" },
    { "UnEquip", "卸下" },
}

-- General vocabulary is deliberately broad: it also gives readable Chinese
-- labels to sounds added by other mods when they follow vanilla naming style.
local words = {
    A = "甲", B = "乙", C = "丙", D = "丁", E = "戊", F = "己",
    AC = "空调", BBQ = "烧烤炉", UI = "界面",
    Activate = "激活", Add = "添加", Aid = "救治", Aim = "瞄准",
    Alarm = "警报", Ambiance = "环境声", Ambience = "环境声", Ambient = "环境",
    Ammo = "弹药", Animal = "动物", Apply = "使用", Arcade = "街机",
    Armour = "护甲", Attack = "攻击", Auto = "自动",
    Baby = "幼崽", Back = "后部", Bag = "包", Bandage = "绷带", Bandolier = "弹带",
    Bar = "杆", Barrel = "枪管", Barbed = "带刺", Bat = "球棒", Bear = "承受",
    Big = "大型", Bin = "箱", Bite = "啃咬", Blade = "刀刃", Block = "方头",
    Blocked = "受阻", Blood = "血液", Body = "身体", Bone = "骨制", Bottle = "瓶",
    Box = "盒", Brake = "制动", Branch = "树枝", Break = "损坏", Briefcase = "公文包",
    Broken = "断裂的", Build = "建造", Building = "建造", Bullet = "子弹", Bulky = "大件",
    Button = "按钮", Can = "罐头", Canned = "罐装", Cap = "火帽", Car = "汽车",
    Cardboard = "纸板", Cargo = "载物", Case = "箱", Cast = "抛投", Ceiling = "天花板",
    Chair = "椅子", Change = "切换", Character = "角色", Chisel = "凿子", Chop = "劈砍",
    Claw = "抓挠", Clean = "清洁", Cleaver = "砍刀", Click = "点击", Climb = "攀爬",
    Clock = "时钟", Close = "关闭", Cloth = "布制", Clothing = "衣物", Club = "棍棒",
    Collapse = "倒塌",
    Cock = "拉机柄", Combo = "组合框", Container = "容器", Control = "控制",
    Cooking = "烹饪", Corpse = "尸体", Count = "倒计时", Countdown = "倒计时",
    Cover = "盖子", Craft = "制作", Crafted = "自制", Cracker = "爆竹", Crate = "木箱",
    Crude = "粗制", Cupboard = "橱柜", Curtain = "窗帘", Cudgel = "短棍",
    Damage = "损坏", Damaged = "受损", Dead = "死亡的", Death = "死亡", Default = "默认",
    Dispenser = "饮水机", Disc = "圆盘", Door = "门", Double = "双管", Down = "放下",
    Drawer = "抽屉", Drinking = "饮用", Drop = "掉落", Drying = "烘干",
    Eagle = "沙漠之鹰", Eat = "进食", Electric = "电动", Electricity = "电力",
    Empty = "倒空", End = "结束", Engine = "发动机", Equip = "装备", Event = "事件",
    Exercise = "锻炼", Explode = "爆炸", Explosion = "爆炸", Factory = "工厂",
    Fail = "失败", Failure = "故障", Fall = "落下", Farm = "农场", Female = "女性",
    Fence = "围栏", Field = "田野", Fill = "装水", Fire = "火焰", Firearm = "枪械",
    Fireplace = "壁炉", First = "首次", Fish = "鱼", Fishing = "钓鱼", Floor = "地面",
    Foley = "动作音效", Food = "食物", Footsteps = "脚步", Fork = "叉", Fountain = "喷泉",
    Fridge = "冰箱", Front = "前部", Fuel = "燃油", Garage = "车库", Gas = "燃气",
    Gate = "门", Gather = "收集", Generic = "通用", Generator = "发电机", Get = "取水",
    Glass = "玻璃", Go = "前往", Grab = "拿取", Grass = "草地", Ground = "地面",
    Gun = "枪", Guitar = "吉他", Hair = "头发", Half = "半截", Hammer = "锤",
    Hand = "手动", Handle = "柄", HandBrake = "手刹", Hatchet = "手斧", Head = "头部",
    Headlights = "车灯", Heavy = "重", Hedge = "树篱", Hey = "嘿", High = "高强度",
    Hit = "击中", Hood = "引擎盖", Hook = "钩", Horn = "喇叭", Hotwire = "短接点火",
    Hum = "嗡鸣", Hunting = "狩猎", Ice = "冰上", Idle = "闲时", Ignition = "点火",
    Impact = "撞击", In = "放入", Insert = "插入", Instrument = "乐器", Iron = "铁制",
    Item = "物品", Jam = "卡壳", Jar = "罐", Jeep = "吉普车", Jump = "跳跃",
    Katana = "武士刀", Kettle = "水壶", Key = "钥匙", Kill = "杀死", Knife = "刀",
    Lake = "湖泊", Land = "落地", Large = "大", Leather = "皮革", Leg = "腿",
    Light = "灯", Line = "线", Lock = "上锁", Locked = "锁住", Locker = "储物柜",
    Log = "原木", Long = "长柄", Low = "低强度", Lure = "引诱", Machine = "机器",
    Magazine = "弹匣", Mail = "邮政", Mailbox = "邮箱", Male = "男性", Mace = "锤矛",
    Machete = "砍刀", Magnum = "马格南", Make = "制作", Map = "地图", Meat = "肉",
    Medium = "中型", Melee = "近战", Menu = "菜单", Metal = "金属", Metalworking = "金工",
    Military = "军用", Modern = "现代", Morningstar = "晨星锤", Multiple = "多个",
    Nail = "钉刺", Nailed = "钉刺", Nails = "钉刺", Neck = "颈部", Neon = "霓虹灯",
    Normal = "普通", Object = "物件", Off = "关闭", Old = "老式", On = "开启",
    One = "单个", Open = "打开", Opener = "开罐器", Over = "翻越", Pack = "打包",
    Paddle = "桨", Pain = "疼痛", Pan = "锅", Paper = "纸", Parcel = "包裹",
    Pause = "暂停", Pen = "笔", Pet = "抚摸", Pick = "抱起", Pickup = "拿起",
    Pin = "销钉", Pipe = "管", Pistol = "手枪", Place = "放置", Plank = "木板",
    Plastic = "塑料", Player = "玩家", Plunger = "皮搋子", Pocket = "怀表", Pole = "杆",
    Pouch = "小包", Pour = "倾倒", Present = "礼物", Prison = "监狱", Produce = "农产品",
    Protective = "防护", Pull = "拉动", Pump = "泵动", Put = "放下", Radio = "收音机",
    Rack = "上膛", Rake = "耙", Rail = "铁轨", Razor = "剃刀", Release = "松开",
    Reload = "重装", Remove = "移除", Repair = "修理", Revolver = "左轮手枪",
    Rifle = "步枪", Ringing = "响铃", Rod = "竿", Roll = "卷", Rotate = "旋转",
    Rummage = "翻找", Run = "奔跑", Running = "运转", Sack = "麻袋", Satchel = "挎包",
    Saw = "锯", Sawing = "锯切", Scalpel = "手术刀", Scissors = "剪刀", Scrap = "废料",
    Scrape = "刮取", Screwdriver = "螺丝刀", Scythe = "镰刀", Select = "选择",
    Set = "设置", Shack = "棚屋", Sheet = "薄板", Shells = "霰弹", Shoot = "射击",
    Shot = "枪声", Shotgun = "霰弹枪", Shovel = "铲", Shout = "呼喊", Shut = "关闭",
    Sigh = "叹气", Siren = "警笛", Sit = "坐下", Sleeping = "睡眠", Sliding = "推拉式",
    Small = "小", Smash = "砸击", Smoke = "吸烟", Sniper = "狙击", Sound = "音效",
    Spade = "铲", Spear = "长矛", Spike = "尖刺", Spiked = "带刺", Spoon = "勺",
    Sports = "运动", Sprinter = "疾跑型", Stab = "刺击", Standard = "标准型",
    Stand = "站起", Start = "开始", Static = "杂音", Steel = "钢制", Stick = "棍",
    Stone = "石制", Stop = "停止", Store = "存入", Stove = "炉灶", Structure = "结构",
    Surface = "表面", SUV = "SUV", Swing = "挥动", Switch = "开关", Sword = "剑",
    Table = "桌子", Take = "拿取", Tap = "水龙头", Television = "电视", Tent = "帐篷",
    Thump = "撞击", Toggle = "切换", Toilet = "马桶", Tool = "工具", Tow = "拖车",
    Transfer = "转移", Tree = "树木", Trip = "绊倒", Trunk = "后备箱", Tune = "调台",
    Unequip = "卸下", Unlock = "解锁", Up = "抱起", Use = "使用", Van = "厢型车",
    Vehicle = "车辆", Voice = "语音", Vomit = "呕吐", Walk = "行走", Wash = "清洗",
    Water = "水", Weapon = "武器", Wheel = "方向盘", Whisper = "低语", Window = "车窗",
    Wine = "葡萄酒", Wire = "铁丝", With = "使用", Wood = "木制", Wooden = "木制",
    World = "世界", Wrench = "扳手", Zombie = "僵尸",
}

local additionalWords = {
    Acoustic = "原声", Aerosol = "喷雾罐", Album = "相册", Alcohol = "酒精",
    All = "全部", Alone = "独自", Ammunition = "弹药", Antique = "古董",
    Arms = "手臂", Attach = "连接", Axe = "斧", Backfire = "回火",
    Backpack = "背包", Badminton = "羽毛球", Bait = "鱼饵", Ball = "圆头锤",
    Banjo = "班卓琴", Barbecue = "烧烤炉", Barbell = "杠铃", Barricade = "路障",
    Baseball = "棒球", Basket = "篮子", Bass = "贝斯", Bell = "铃铛",
    Beverage = "饮料", Biohazard = "生化防护", Blow = "吹气", Bolt = "断线钳",
    Bomb = "炸弹", Book = "书本", Bored = "无聊", Bowl = "碗",
    Bowling = "保龄球", Brass = "黄铜", Bread = "面包", Bring = "举起",
    Broom = "扫帚", Bucket = "水桶", Bullets = "子弹", Butter = "黄油刀",
    Butterfly = "蝴蝶刀", By = "按", Camping = "露营", Campfire = "营火",
    Cane = "手杖", Canister = "罐", Canoe = "独木舟", Carbine = "卡宾枪",
    Carpentry = "木工", Cartridge = "弹壳", Carving = "切肉", Cash = "收银机",
    Castor = "脚轮", Catch = "接住", Ceramic = "陶瓷", Chain = "链条",
    Chainlink = "铁丝网", Chainmail = "锁子甲", Chest = "箱柜", Chinese = "中式",
    Cigarette = "香烟", Clothes = "衣物", Cmon = "过来", Cocktail = "鸡尾酒",
    Connect = "连接", Cookie = "饼干", Cooler = "冷藏箱", Coop = "鸡舍",
    Cork = "软木塞", Cough = "咳嗽", Crawl = "爬行", Creak = "吱呀声",
    Crops = "作物", Crowbar = "撬棍", Cut = "切割", Cutter = "切割钳",
    Dagger = "匕首", Deer = "鹿", Deposit = "放入", Desert = "沙漠",
    Detach = "断开", Dice = "骰子", Dig = "挖掘", Dishwasher = "洗碗机",
    Dismantle = "拆解", Drag = "拖拽", Dragging = "拖拽", Drum = "油桶",
    Drumstick = "鼓槌", Drunk = "醉酒", Dumb = "哑铃", Dumpster = "垃圾箱",
    Eating = "进食", Eaten = "被啃食", Effort = "用力", Eject = "退出",
    Enter = "进入", Entrenching = "工兵铲", Failed = "失败", Fanny = "腰包",
    Fabric = "布料", Feeder = "喂食器", Fighting = "战斗", File = "锉刀",
    Finish = "结束", Flashlight = "手电筒", Flame = "火焰", Flip = "翻页",
    Flute = "长笛", Foraging = "搜寻", Freeze = "寒冷", From = "来自",
    Frying = "煎锅", Furniture = "家具", Furrow = "田垄", Gaff = "鱼钩",
    Garden = "园艺", Gavel = "法槌", Give = "给予", Glovebox = "手套箱",
    Golfclub = "高尔夫球杆", Gravelbag = "碎石袋", Griddle = "平底锅",
    Halloween = "万圣节", Handguard = "护手", Hands = "双手", Hardened = "硬化",
    Hat = "帽盒", Hide = "兽皮", Hic = "打嗝", Hockey = "曲棍球",
    Hoe = "锄", Hollow = "中空", Holster = "枪套", Humidor = "雪茄盒",
    Hydration = "水袋", Into = "放入", Inventory = "物品栏", Is = "已",
    Jawbone = "颌骨", Kevlar = "凯夫拉", Keytar = "肩背键盘", Kit = "工具包",
    Kitchen = "厨用", Lacrosse = "长曲棍球", Lacerate = "撕裂伤", Lance = "长枪",
    Lead = "铅制", Leaf = "叶片", Legs = "双腿", Letter = "信件",
    Liquid = "液体", Logs = "原木", Loop = "循环", Lunge = "扑击",
    Luxury = "豪华型", Main = "主菜单", Maker = "制作机", Makeup = "化妆包",
    Mallet = "木槌", Maul = "大锤", Medical = "医疗", Megaphone = "扩音器",
    Microwave = "微波炉", Mineral = "矿物", Molotov = "燃烧瓶", Multitool = "多功能工具",
    Nameplate = "铭牌", Nightstick = "警棍", Noise = "噪音", Of = "的",
    Oven = "烤箱", Padding = "衬垫", Peen = "圆头", Pencil = "铅笔盒",
    Photo = "照片", Pig = "猪", Plants = "植物", Playing = "游戏",
    Poker = "拨火棍", Poolcue = "台球杆", Poult = "幼崽", Primitive = "原始",
    Propane = "丙烷", Psst = "嘘声", Punch = "拳击", Racket = "球拍",
    Ratchet = "棘轮扳手", Raw = "生的", Reel = "收线", Register = "收银机",
    Regular = "普通", Ring = "响铃", Rolling = "擀面杖", Rope = "绳索",
    Rounds = "枪弹", Rubber = "橡胶", Sapling = "树苗", Saucepan = "炖锅",
    Sawn = "短管", Saxophone = "萨克斯", Sharp = "锋利", Shelf = "架子",
    Shiv = "尖刀", Shoe = "鞋盒", Short = "短", Shoulder = "肩背",
    Shove = "推搡", Single = "单个", Sleep = "睡眠", Sledgehammer = "大锤",
    Sling = "吊带", Smashed = "砸碎", Smithing = "锻造", Sneeze = "喷嚏",
    Snips = "剪钳", Snow = "雪地", Soil = "土壤", Stack = "堆叠",
    Stake = "木桩", Station = "工作台", Stomp = "踩踏", Styrofoam = "泡沫塑料",
    Suitcase = "行李箱", Takeout = "外卖盒", Teddy = "泰迪熊", Tennis = "网球",
    Throw = "投掷", Tin = "铁皮", Tire = "轮胎", To = "至",
    Toolbox = "工具箱", Toothbrush = "牙刷", Tote = "手提袋", Trap = "陷阱",
    Trapper = "捕猎者", Trumpet = "小号", Umbrella = "雨伞", Un = "卸下",
    Vending = "自动售货机", Vest = "背心", Violin = "小提琴", Wallet = "钱包",
    Wardrobe = "衣柜", Washing = "清洗", Wicker = "柳条编织",

    JS2000 = "JS-2000", JS14 = "JS-14", L92 = "L92", L94 = "L94", M14 = "M14",
    M16 = "M16", M1911 = "M1911", M36 = "M36", M625 = "M625", M9 = "M9",
    MSR700 = "MSR700", MSR788 = "MSR788",
    Achievement = "成就", Adjust = "调节", Alice = "爱丽丝背包", Bare = "徒手",
    Base = "底座", Battery = "电池", Beer = "啤酒", Begin = "开始", Belt = "腰带",
    Bird = "鸟", Bleach = "漂白剂", Bleed = "放血", Blunt = "钝器", Boiling = "沸腾",
    Bones = "骨头", Breath = "呼吸", Broadcast = "广播", Bulb = "灯泡", Burn = "燃烧",
    Burning = "燃烧", Butchering = "屠宰", Cairn = "石堆", Cards = "纸牌",
    Carseat = "汽车座椅", Cart = "推车", Carton = "纸箱", Cement = "水泥",
    Champagne = "香槟", Charcoal = "木炭", Charger = "充电器", Chum = "鱼饵浆",
    Chunky = "厚重型", Clapping = "拍手", Coffee = "咖啡", Combined = "组合",
    Crispy = "酥脆", Dirt = "泥地", Discard = "丢弃", Draw = "抽取", Dry = "干燥",
    Duffle = "旅行袋", Eggs = "鸡蛋", Emergency = "紧急", Emote = "表情动作",
    Exit = "退出", Extra = "额外", Fast = "快速", Feed = "喂食", Fix = "修理",
    Flesh = "血肉", Flicker = "闪烁", Fly = "飞行", Fracture = "骨折", Frame = "框架",
    Fruit = "水果", Full = "完整", Gravel = "碎石", Grindstone = "磨石",
    Grip = "握持", Harmonica = "口琴", Harvest = "收获", Highlight = "高亮",
    Hotdog = "热狗机", Jukebox = "点唱机", Knitting = "编织", Knob = "旋钮",
    Lantern = "提灯", Laundry = "洗衣", Lighter = "打火机", Lights = "车灯",
    List = "列表", Mannequin = "人体模型", Manual = "手动", Marking = "标记",
    Match = "火柴", Mayonnaise = "蛋黄酱", Milk = "挤奶", Moodle = "状态反馈",
    Mother = "母体", Muffled = "闷声", Mug = "马克杯", Mushy = "软烂",
    Mute = "静音", Net = "渔网", Note = "音符", Notched = "有凹槽的",
    Obstacle = "障碍物", Out = "取出", Outline = "轮廓", Packet = "小包",
    Page = "页面", Paint = "油漆", Painting = "粉刷", Pay = "付费", Peck = "啄食",
    Phone = "电话", Pills = "药片", Pinball = "弹球机", Plant = "植物",
    Plaster = "灰泥", Plastering = "抹灰", Play = "播放", Pool = "水池",
    Pop = "弹出", Pot = "锅", Prepare = "准备", Program = "节目", Pylon = "输电塔",
    Radiator = "暖气片", Rag = "抹布", Reliefed = "如释重负", Rip = "撕裂",
    River = "河流", Road = "路面", Sad = "悲伤", Sand = "沙地", Sandbag = "沙袋",
    Scratch = "抓伤", Scuttle = "窜动", Scrub = "刷洗", Seat = "座位", Seed = "种子",
    Seeds = "播种", Sewing = "缝纫", Shade = "灯罩", Sharpen = "打磨",
    Shave = "剃须", Shear = "剪毛", Shutdown = "关闭", Shiver = "发抖", Sign = "招牌",
    Siphon = "虹吸", Skin = "剥皮", Slice = "切片", Slow = "缓慢", Soup = "汤",
    Splatter = "飞溅", Splint = "夹板", Starting = "启动", Step = "踏步",
    Stitch = "缝合", Stones = "石块", Stopping = "停止", Street = "街灯",
    Struggle = "挣扎", Success = "成功", Symbol = "符号", Tab = "标签页",
    Tank = "油箱", Temp = "温度", Temperature = "温度", Through = "穿过",
    Tick = "勾选", Timer = "计时器", Tower = "塔", Trowel = "泥铲", Truck = "卡车",
    Tsk = "咂嘴声", Turn = "转动", Unpack = "拆包", Ventilation = "通风设备",
    Wagon = "旅行车", Watch = "手表", Watermelon = "西瓜", Welding = "焊接",
    Wet = "潮湿", Whetstone = "磨刀石", Whistle = "口哨", Wipes = "湿巾",
    Wired = "接线", Wound = "伤口", Wring = "拧干", Yourself = "自己", Zap = "电流声",

    Active = "活跃", Addicted = "成瘾", Weight = "体重", Decrease = "下降",
    Increase = "上升", Zomboid = "僵尸", Desperate = "绝望", Escape = "逃脱",
    Piano = "钢琴", Vocal = "人声", Failstate = "故障状态", Brush = "画笔",
    STONE = "石材", Sponge = "海绵", Easel = "画架", Tub = "浴缸",
    typing = "打字音效", tabas = "Tabas 音效", pickup = "拾音器",
    blood = "血液", buy = "购买", done = "完成", error = "错误",
    screw = "螺丝", sold = "售出", decapitate = "斩首",
    Beans = "豆子", Blacklist = "黑名单", Torch = "喷灯", Of = "的",
    Part = "部件", Walkman = "随身听", Lid = "盖子", Volume = "音量", Power = "电源",
    -- 家电/生活音效
    Appliance = "电器", Cleaning = "清洁", Drawing = "绘画", Injection = "注射",
    Mixing = "搅拌", Shatter = "破碎", Screw = "拧螺丝", Churn = "搅拌",
    Blender = "搅拌机", Candle = "蜡烛", Chainsaw = "电锯", Mop = "拖把",
    Disassemble = "拆解", Faucet = "水龙头", Fireworks = "烟花", Zipper = "拉链",
    Vaccuum = "吸尘器", Steam = "蒸汽", Suction = "抽吸", Shock = "电击",
    Shower = "淋浴", Common = "普通", Deluxe = "豪华", Comfy = "舒适",
    Squeak = "吱吱声", Splash = "水花", Hiss = "嘶嘶声", Shake = "摇晃",
    Falling = "倒地", Slicing = "切片", Grinding = "研磨", Hammering = "锤击",
    Breaking = "破裂", Bubbling = "冒泡", Blast = "爆响", Burst = "喷发",
    Flush = "冲水", Clogged = "堵塞", Toy = "玩具", Whisk = "打蛋器",
    Squeel = "尖叫声", Mag = "弹匣", Talk = "说话", Typing = "打字",
    Bath = "沐浴", Stretch = "伸展", Cheeree = "欢呼", Cry = "叫喊",
    Like = "喜欢", Attentive = "专注", Negative = "否定", No = "不",
    Yawn = "打哈欠", Hug = "拥抱", Chime = "钟声", Wind = "上弦",
    Appear = "出现", New = "新", Invention = "发明", Copy = "复制",
    Improved = "改进", Masterpiece = "杰作", Meditation = "冥想",
    Artwork = "图稿", Cut = "切割", Move = "移动", Wheels = "轮子",
    Cabinet = "橱柜", Ambt = "环境音", BEEP = "哔声", Gadget = "小装置",
    Pencil = "铅笔",
    -- 全大写键（音效脚本风格）
    MACHINE = "机器", BREAK = "损坏", CLOSE = "关闭", DING = "提示音",
    LOOP = "循环", ON = "开启", OPEN = "打开", WOOD = "木制", METAL = "金属",
    SHORT = "短", LONG = "长", FIZZ = "滋滋声",
    MALFUNCTION = "故障", START = "启动", STOP = "停止", WOOSH = "呼啸声",
    BOUNCE = "弹跳", SELECT = "选择",
    -- 小写键（模组音效风格）
    sting = "提示音", long = "长", short = "短", confusion = "困惑",
    mystical = "神秘", somber = "低沉", fail = "失败", mistery = "神秘",
    open = "打开", stop = "停止", bad = "糟糕", good = "良好",
    -- 界面/杂项
    Perform = "执行", Flies = "苍蝇", Buzz = "嗡嗡声", Shield = "盾牌",
}

for key, value in pairs(additionalWords) do
    words[key] = value
end

local soundFromItems = nil

local function containsNonASCII(text)
    return string.find(text, "[\128-\255]") ~= nil
end

local function addItemSound(index, sound, displayName, action)
    if sound and sound ~= "" and not index[sound] and containsNonASCII(displayName) then
        index[sound] = displayName .. "：" .. action
    end
end

local function buildItemSoundIndex()
    if soundFromItems ~= nil then return soundFromItems end
    soundFromItems = {}

    if not getScriptManager then return soundFromItems end
    local manager = getScriptManager()
    if not manager then return soundFromItems end
    local items = manager:getAllItems()
    if not items then return soundFromItems end

    for i = 0, items:size() - 1 do
        local item = items:get(i)
        local displayName = item:getDisplayName()
        addItemSound(soundFromItems, item:getSwingSound(), displayName, "挥动")
        addItemSound(soundFromItems, item:getImpactSound(), displayName, "击中")
        addItemSound(soundFromItems, item:getBreakSound(), displayName, "损坏")
        addItemSound(soundFromItems, item:getDropSound(), displayName, "掉落")
        addItemSound(soundFromItems, item:getCookingSound(), displayName, "烹饪")
        addItemSound(soundFromItems, item:getCustomEatSound(), displayName, "食用")
        addItemSound(soundFromItems, item:getFillFromDispenserSound(), displayName, "从饮水机装水")
        addItemSound(soundFromItems, item:getFillFromLakeSound(), displayName, "从湖中装水")
        addItemSound(soundFromItems, item:getFillFromTapSound(), displayName, "从水龙头装水")
        addItemSound(soundFromItems, item:getFillFromToiletSound(), displayName, "从马桶装水")
        addItemSound(soundFromItems, item:getCountDownSound(), displayName, "倒计时")
        addItemSound(soundFromItems, item:getBringToBearSound(), displayName, "举枪瞄准")
        addItemSound(soundFromItems, item:getAimReleaseSound(), displayName, "解除瞄准")
        addItemSound(soundFromItems, item:getEjectAmmoStartSound(), displayName, "开始退出弹药")
        addItemSound(soundFromItems, item:getEjectAmmoSound(), displayName, "退出弹药")
        addItemSound(soundFromItems, item:getEjectAmmoStopSound(), displayName, "停止退出弹药")
        addItemSound(soundFromItems, item:getInsertAmmoStartSound(), displayName, "开始装填弹药")
        addItemSound(soundFromItems, item:getInsertAmmoSound(), displayName, "装填弹药")
        addItemSound(soundFromItems, item:getInsertAmmoStopSound(), displayName, "停止装填弹药")
        addItemSound(soundFromItems, item:getEquipSound(), displayName, "装备")
        addItemSound(soundFromItems, item:getUnequipSound(), displayName, "卸下")
        addItemSound(soundFromItems, item:getExplosionSound(), displayName, "爆炸")
        addItemSound(soundFromItems, item:getOpenSound(), displayName, "打开")
        addItemSound(soundFromItems, item:getCloseSound(), displayName, "关闭")
        addItemSound(soundFromItems, item:getPutInSound(), displayName, "放入物品")
        addItemSound(soundFromItems, item:getPlaceOneSound(), displayName, "放入一个")
        addItemSound(soundFromItems, item:getPlaceMultipleSound(), displayName, "放入多个")
        addItemSound(soundFromItems, item:getShellFallSound(), displayName, "弹壳落地")
    end

    return soundFromItems
end

local function splitAnimalAction(remainder)
    local longestAction = nil
    for action, _ in pairs(animalActions) do
        if string.sub(remainder, -#action) == action then
            if not longestAction or #action > #longestAction then
                longestAction = action
            end
        end
    end
    if not longestAction then return nil, nil end
    return string.sub(remainder, 1, #remainder - #longestAction), animalActions[longestAction]
end

local function translateAnimal(name)
    local prefix, kind
    if string.sub(name, 1, 11) == "AnimalVoice" then
        prefix, kind = "AnimalVoice", "叫声"
    elseif string.sub(name, 1, 15) == "AnimalFootsteps" then
        prefix, kind = "AnimalFootsteps", "脚步"
    elseif string.sub(name, 1, 11) == "AnimalFoley" then
        prefix, kind = "AnimalFoley", "动作"
    end

    if prefix then
        local animalKey, action = splitAnimalAction(string.sub(name, #prefix + 1))
        local animal = animals[animalKey]
        if animal and action then
            return animal .. kind .. "：" .. action
        end
    end

    local ratPlace = string.match(name, "^AnimalRatScuttle(.+)$")
    if ratPlace and ratPlaces[ratPlace] then return "大鼠：" .. ratPlaces[ratPlace] end
    local material = string.match(name, "^AnimalThump(.+)$")
    if material and thumpMaterials[material] then return thumpMaterials[material] end
    local butcherAction = string.match(name, "^Butchering(.+)$")
    if butcherAction and butchering[butcherAction] then return butchering[butcherAction] end
    return nil
end

-- 乐器演奏曲目：乐器/风格 + 编号 + 英文歌名（保留原名）
local instruments = {
    Guitar = "吉他", Harmonica = "口琴", Saxophone = "萨克斯", Trumpet = "小号",
    Flute = "长笛", Violin = "小提琴", Banjo = "班卓琴", Keytar = "肩背键盘",
    Piano = "钢琴", Vocal = "人声",
}

local styleTokens = { "Electric", "Acoustic", "Duet", "Bass", "Vocal", "F", "M" }

local function parseStyle(style)
    local parts = {}
    local i = 1
    while i <= #style do
        local found = nil
        for _, token in ipairs(styleTokens) do
            if string.sub(style, i, i + #token - 1) == token then
                found = token
                break
            end
        end
        if not found then return nil end
        table.insert(parts, found)
        i = i + #found
    end
    return parts
end

local function translateSong(name)
    for instrument in pairs(instruments) do
        if string.sub(name, 1, #instrument) == instrument then
            local rest = string.sub(name, #instrument + 1)
            local digitStart, digitEnd = string.find(rest, "%d%d")
            if digitStart then
                local title = string.sub(rest, digitEnd + 1)
                if title ~= "" and string.match(string.sub(title, 1, 1), "[%u%d]") then
                    local parts = parseStyle(string.sub(rest, 1, digitStart - 1))
                    if parts then
                        local has = {}
                        for _, part in ipairs(parts) do has[part] = true end
                        local base = instruments[instrument]
                        if instrument == "Vocal" then
                            if has.F then base = "女声"
                            elseif has.M then base = "男声"
                            else base = "人声" end
                        elseif instrument == "Guitar" then
                            if has.Electric and has.Bass then base = "电贝斯"
                            elseif has.Electric then base = "电吉他"
                            elseif has.Acoustic then base = "原声吉他" end
                        end
                        if has.Duet then base = base .. "二重奏" end
                        if has.Vocal and instrument ~= "Vocal" then base = base .. "（人声）" end
                        local spaced = string.gsub(title, "(%l)(%u)", "%1 %2")
                        spaced = string.gsub(spaced, "(%d)(%u)", "%1 %2")
                        return base .. " " .. string.sub(rest, digitStart, digitEnd) .. "：" .. spaced
                    end
                end
            end
        end
    end
    return nil
end

-- 取水音效：从水源装水到容器
local waterSources = {
    Dispenser = "饮水机", Lake = "湖中", Tap = "水龙头", Toilet = "马桶", River = "河中",
}
local waterContainers = {
    Bottle = "瓶子", Ceramic = "陶瓷容器", Glass = "玻璃容器", MetalBig = "金属大容器",
    MetalMedium = "金属中容器", PlasticBig = "塑料大容器", PlasticMedium = "塑料中容器",
    Small = "小容器",
}

local function translateWater(name)
    if string.sub(name, 1, 12) ~= "GetWaterFrom" then return nil end
    local rest = string.sub(name, 13)
    for source in pairs(waterSources) do
        if string.sub(rest, 1, #source) == source then
            local remainder = string.sub(rest, #source + 1)
            local result = "从" .. waterSources[source] .. "装水"
            if waterContainers[remainder] then
                return result .. "到" .. waterContainers[remainder]
            end
            if remainder ~= "" then
                return result .. "到" .. tokenize(remainder)
            end
            return result
        end
    end
    return nil
end

-- 抱起/放下/抚摸动物
local function translatePickup(name)
    local action, dead, animalKey = string.match(name, "^(PickUp|PutDown|Pet)Animal(Dead?)(.*)$")
    if not action then return nil end
    local animal = animals[animalKey]
    if not animal then return nil end
    local actionCN = action == "PickUp" and "抱起" or (action == "PutDown" and "放下" or "抚摸")
    local deadCN = dead == "Dead" and "死去的" or ""
    return actionCN .. deadCN .. animal
end

-- AW 武器：型号保持原名，加中文用途说明
local awParts = {
    Charge = "拉机柄", Critical = "危急", Core = "核心枪声", Dist = "远处分层枪声",
    DryFire = "空枪击发", Far = "远距离枪声", FCG = "击发机构", Fire = "射击",
    MagClick = "弹匣卡入", MagHit = "拍击弹匣", MagIn = "插入弹匣", MagOut = "取出弹匣",
    Mech = "机械声", NPC = "非玩家角色枪声", Med = "中距离", Mid = "中等",
    Reload = "换弹", Start = "开始换弹", Sup = "消音枪声", Last = "最后一发", Warn = "警告",
}

local function translateAW(name)
    if string.sub(name, 1, 3) ~= "AW_" then return nil end
    local tokens = {}
    for token in string.gmatch(name, "[^_]+") do
        table.insert(tokens, token)
    end
    if #tokens < 3 then return "AW 武器音效：" .. name end
    local details = {}
    for i = 3, #tokens do
        table.insert(details, awParts[tokens[i]] or words[tokens[i]] or tokens[i])
    end
    return "AW " .. tokens[2] .. "：" .. table.concat(details, " - ")
end

local function tokenize(name)
    local text = name
    local translatedPhrases = {}
    for _, pair in ipairs(phrases) do
        local marker = " QZPHRASE" .. tostring(#translatedPhrases + 1) .. " "
        local changed, count = string.gsub(text, pair[1], marker)
        if count > 0 then
            text = changed
            table.insert(translatedPhrases, pair[2])
        end
    end

    text = string.gsub(text, "(%l)(%u)", "%1 %2")
    text = string.gsub(text, "(%u)(%u%l)", "%1 %2")
    text = string.gsub(text, "(%d)(%u)", "%1 %2")
    text = string.gsub(text, "[_/%-%:]+", " ")

    local result = {}
    local position = 1
    while true do
        local tokenStart, tokenEnd = string.find(text, "[%w]+", position)
        if not tokenStart then break end
        local token = string.sub(text, tokenStart, tokenEnd)
        local phraseNumber = string.match(token, "^QZPHRASE(%d+)$")
        if phraseNumber then
            table.insert(result, translatedPhrases[tonumber(phraseNumber)])
        else
            table.insert(result, words[token] or token)
        end
        position = tokenEnd + 1
    end
    return table.concat(result, " - ")
end

function AdvancedSoundCN.translate(name)
    if type(name) ~= "string" or name == "" then return name end
    if containsNonASCII(name) then return name end
    if exact[name] then return exact[name] end

    local animal = translateAnimal(name)
    if animal then return animal end

    local song = translateSong(name)
    if song then return song end

    local water = translateWater(name)
    if water then return water end

    local pickup = translatePickup(name)
    if pickup then return pickup end

    local aw = translateAW(name)
    if aw then return aw end

    local itemLabel = buildItemSoundIndex()[name]
    if itemLabel then return itemLabel end

    local translated = tokenize(name)
    if translated == "" then return "未命名音效" end
    return translated
end

local function isSimplifiedChinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name() == "CN"
end

if not AdvancedSoundCN.patched then
    AdvancedSoundCN.patched = true

    local originalAddPage = ISGameSounds.addPage
    function ISGameSounds:addPage(name)
        if isSimplifiedChinese() then name = AdvancedSoundCN.translate(name) end
        return originalAddPage(self, name)
    end

    local originalAddVolumeControl = ISGameSounds.addVolumeControl
    function ISGameSounds:addVolumeControl(x, y, w, h, name, volume, target, onchange)
        if isSimplifiedChinese() then name = AdvancedSoundCN.translate(name) end
        return originalAddVolumeControl(self, x, y, w, h, name, volume, target, onchange)
    end

    print("[" .. MOD_TAG .. "] advanced-sound translation hook installed")
end

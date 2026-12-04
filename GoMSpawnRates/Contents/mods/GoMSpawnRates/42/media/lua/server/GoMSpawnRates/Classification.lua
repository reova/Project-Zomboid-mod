-- GoM Spawn Rate Extension - Classification Data
--
-- Explicit full-type sets for every category, derived from the GoM 42.16
-- distribution injection (ItemInsertion.lua) and its attached-optional pool
-- (MarzWeapons/OnCreate/AttachmentPointsTable.lua).
--
-- standalone = full types GoM injects into regular container/vehicle/bag loot.
-- attached   = full types that may appear as optional spawn-attached parts.
-- Item names are stored without the "MarzGuns." prefix.
--
-- This file deliberately avoids name guessing: every classification is an
-- explicit, audited list.

GoMSpawnRates = GoMSpawnRates or {}
GoMSpawnRates.Classification = GoMSpawnRates.Classification or {}

local Classification = GoMSpawnRates.Classification

local CATEGORIES = {
    -- Weapons
    {
        id = "assault_rifle",
        sandboxKey = "Mult_AssaultRifle",
        standalone = {
            "M16A1", "M16A2", "M16A2_M203", "M16A3", "AR15", "FNC", "CAR15",
            "XM177", "M4A1", "M4", "G36C", "G36", "AK74", "AKS74U", "ASVAL",
            "FAMAS", "AK47",
        },
        attached = {},
    },
    {
        id = "battle_rifle",
        sandboxKey = "Mult_BattleRifle",
        standalone = { "M14", "M1_GARAND", "FAL", "G3" },
        attached = {},
    },
    {
        id = "bolt_rifle",
        sandboxKey = "Mult_BoltRifle",
        standalone = { "MOSIN", "M24", "M1903" },
        attached = {},
    },
    {
        id = "semi_auto_rifle",
        sandboxKey = "Mult_SemiAutoRifle",
        standalone = { "SVD", "SKS", "PSG1" },
        attached = {},
    },
    {
        id = "lever_rifle",
        sandboxKey = "Mult_LeverRifle",
        standalone = { "W1894", "M1895", "W1887", "W1873", "W1873_CARBINE" },
        attached = {},
    },
    {
        id = "lmg",
        sandboxKey = "Mult_LMG",
        standalone = { "M60", "BAR" },
        attached = {},
    },
    {
        id = "pistol",
        sandboxKey = "Mult_Pistol",
        standalone = { "M92FS", "M93R", "HIPOWER", "P226", "M1911", "USP", "DEAGLE" },
        attached = {},
    },
    {
        id = "revolver",
        sandboxKey = "Mult_Revolver",
        standalone = { "SW629", "PYTHON", "RHINO", "MP412", "COLT_SINGLE", "DETECTIVE_38" },
        attached = {},
    },
    {
        id = "shotgun",
        sandboxKey = "Mult_Shotgun",
        standalone = {
            "MOSSBERG_590", "TRENCHGUN", "BENELLI_M4", "SPAS12", "STEVENS_555",
            "DOUBLEBARREL", "AA12", "REMINGTON_870",
        },
        attached = {},
    },
    {
        id = "smg",
        sandboxKey = "Mult_SMG",
        standalone = { "THOMPSON", "MP5", "MP5SD", "MP5A2", "MP5K", "TEC9", "MAC10" },
        attached = {},
    },
    {
        id = "launcher",
        sandboxKey = "Mult_Launcher",
        standalone = { "M79" },
        attached = {},
    },
    {
        id = "explosives",
        sandboxKey = "Mult_Explosives",
        standalone = { "M67", "M18", "M14_Incendiary" },
        attached = {},
    },
    {
        id = "melee",
        sandboxKey = "Mult_Melee",
        standalone = { "K98_BAYONET", "M5_BAYONET", "M9_BAYONET" },
        attached = { "M5_Bayonet_Attachment", "M9_Bayonet_Attachment" },
    },

    -- Attachments
    {
        id = "muzzle_device",
        sandboxKey = "Mult_MuzzleDevices",
        standalone = {
            "AR_Muzzle_Mount_Device", "AK_Muzzle_Mount_Device",
            "Pistol_Muzzle_Mount_Device", "45_Muzzle_Mount_Device",
            "LR2_Compensator", "LX_Flashhider", "Trix42_Muzzlebreak",
        },
        attached = {},
    },
    {
        id = "suppressor",
        sandboxKey = "Mult_Suppressors",
        standalone = {
            "MKI_Suppressor", "NDR_Suppressor", "PBS-1_Suppressor",
            "Shh9_Suppressor", "M&P_Suppressor", "P45_Suppressor",
        },
        attached = {},
    },
    {
        id = "reflex_sight",
        sandboxKey = "Mult_ReflexSights",
        standalone = {
            "ReflexS2_Sight", "Kobra_Sight", "OKP3_Sight", "JS14_Sight",
            "EXPS3_Sight", "EXPS1_Sight", "Aimpoint_Sight", "PL4_Sight",
            "PS1_Sight", "PM2_Sight",
        },
        attached = {
            "ReflexS2_Sight", "Kobra_Sight", "OKP3_Sight", "JS14_Sight",
            "EXPS3_Sight", "EXPS1_Sight", "Aimpoint_Sight", "PL4_Sight",
            "PS1_Sight", "PM2_Sight",
        },
    },
    {
        id = "low_power_scope",
        sandboxKey = "Mult_LowPowerScopes",
        standalone = { "Booster_Scope", "LR4X_Scope", "TA28_Scope", "ElcanX2_Scope" },
        attached = { "LR4X_Scope", "TA28_Scope", "ElcanX2_Scope" },
    },
    {
        id = "high_power_scope",
        sandboxKey = "Mult_HighPowerScopes",
        standalone = { "TR06X_Scope", "PSO1_Scope", "LR10X_Scope", "LRX12X_Scope", "PRL1_Scope" },
        attached = { "TR06X_Scope", "PSO1_Scope", "LR10X_Scope", "LRX12X_Scope", "PRL1_Scope" },
    },
    {
        id = "rail",
        sandboxKey = "Mult_Rails",
        standalone = {
            "Picatinny_Rail", "AK_Mount", "Sniper_Mount", "Beretta_Mount",
            "Colt_Mount", "Heavy_Pistol_Rail",
        },
        attached = {},
    },
    {
        id = "bipod",
        sandboxKey = "Mult_Bipods",
        standalone = { "Bipod_Folded" },
        attached = { "Bipod_Deployed", "Bipod_Folded" },
    },
    {
        id = "shellholder",
        sandboxKey = "Mult_Shellholder",
        standalone = { "Shellholder" },
        attached = {},
    },
    {
        id = "m203",
        sandboxKey = "Mult_M203",
        standalone = { "M203" },
        attached = {},
    },
    {
        id = "foregrip",
        sandboxKey = "Mult_Foregrips",
        standalone = {},
        attached = { "Stub_Foregrip", "MKC_Foregrip", "MK2_Foregrip" },
    },
    {
        id = "pointer",
        sandboxKey = "Mult_Pointers",
        standalone = {},
        attached = {
            "PJ-3_Laser", "PX1_Laser", "TR-1_Laser", "LP_Light", "TL_Light",
            "AimRight_Laser", "LRX-7_Laser", "BrightPoint-5_Light", "SR7_Light",
        },
    },
    {
        id = "custom_stock",
        sandboxKey = "Mult_CustomStocks",
        standalone = {},
        attached = { "Beretta_Stock_Deployed", "Beretta_Stock_Folded" },
    },
    {
        id = "repair_pack",
        sandboxKey = "Mult_RepairPacks",
        standalone = { "RepairPack" },
        attached = {},
    },
    {
        id = "speedloader",
        sandboxKey = "Mult_SpeedLoaders",
        standalone = { "357SpeedLoader6_PYTHON", "762x54StripperClip5_MOSIN" },
        attached = {},
    },

    -- Magazines (attached optional pool only; GoM does not inject magazines
    -- into regular containers beyond the two speedloader items above).
    {
        id = "attached_magazine",
        sandboxKey = "Mult_AttachedMagazines",
        standalone = {},
        attached = {
            "12GMagazine8_AA12", "12GMagazine20_AA12",
            "3006Clip8", "3006Magazine20_BAR",
            "45Magazine7_M1911", "45Magazine12_USP", "45Magazine20_USP",
            "45Magazine20_THOMPSON", "45Magazine30_THOMPSON", "45Magazine30_MAC10",
            "50Magazine8_DEAGLE", "50Magazine12_DEAGLE",
            "545x39Magazine30_Bakelite",
            "556x45Magazine20_STANAG", "556x45Magazine25_STANAG",
            "556x45Magazine30_STANAG", "556x45Magazine30_G36",
            "762x39Magazine30",
            "762x51Magazine20_M14", "762x51Magazine20_FAL",
            "762x51Magazine20_G3", "762x51Magazine5_M24", "762x51Magazine5_PSG1",
            "762x54Magazine10_SVD",
            "9x19Magazine10_P226", "9x19Magazine13_HIPOWER",
            "9x19Magazine15_M92FS", "9x19Magazine18_M93R",
            "9x19Magazine18_VP70M", "9x19Magazine20_MP5",
            "9x19Magazine20_TEC9", "9x19Magazine25_MP5",
            "9x19Magazine30_M92FS", "9x19Magazine30_MP5",
            "9x19Magazine30_VP70M", "9x39Magazine30",
        },
    },
    {
        id = "attached_large_magazine",
        sandboxKey = "Mult_AttachedLargeMagazines",
        standalone = {},
        attached = {
            "45Magazine100_THOMPSON", "45Magazine40_MAC10",
            "545x39Magazine45_Bakelite", "545x39Magazine100_Drum",
            "556x45Magazine50_STANAG", "556x45Magazine60_STANAG",
            "556x45Magazine75_STANAG", "556x45Magazine100_STANAG",
            "556x45Magazine150_STANAG", "762x39Magazine75",
            "762x51Box100_M60", "9x19Magazine50_M92FS",
            "9x19Magazine60_M93R", "9x19Magazine60_MP5",
            "9x19Magazine100_MP5",
        },
    },

    -- Ammunition (Box + Carton; 40mm categories are Box-only)
    { id = "ammo_9x19", sandboxKey = "Mult_Ammo_9x19", standalone = { "9x19_Box", "9x19_Carton" } },
    { id = "ammo_38", sandboxKey = "Mult_Ammo_38", standalone = { "38_Box", "38_Carton" } },
    { id = "ammo_45", sandboxKey = "Mult_Ammo_45", standalone = { "45_Box", "45_Carton" } },
    { id = "ammo_357", sandboxKey = "Mult_Ammo_357", standalone = { "357_Box", "357_Carton" } },
    { id = "ammo_44", sandboxKey = "Mult_Ammo_44", standalone = { "44_Box", "44_Carton" } },
    { id = "ammo_308", sandboxKey = "Mult_Ammo_308", standalone = { "308_Box", "308_Carton" } },
    { id = "ammo_762x51", sandboxKey = "Mult_Ammo_762x51", standalone = { "762x51_Box", "762x51_Carton" } },
    { id = "ammo_223", sandboxKey = "Mult_Ammo_223", standalone = { "223_Box", "223_Carton" } },
    { id = "ammo_556x45", sandboxKey = "Mult_Ammo_556x45", standalone = { "556x45_Box", "556x45_Carton" } },
    {
        id = "ammo_556x45_hp",
        sandboxKey = "Mult_Ammo_556x45_HP",
        standalone = { "556x45_Box_HollowPoint", "556x45_Carton_HollowPoint" },
    },
    {
        id = "ammo_556x45_ap",
        sandboxKey = "Mult_Ammo_556x45_AP",
        standalone = { "556x45_Box_ArmorPiercing", "556x45_Carton_ArmorPiercing" },
    },
    {
        id = "ammo_556x45_ss",
        sandboxKey = "Mult_Ammo_556x45_SS",
        standalone = { "556x45_Box_Subsonic", "556x45_Carton_Subsonic" },
    },
    {
        id = "ammo_556x45_op",
        sandboxKey = "Mult_Ammo_556x45_OP",
        standalone = { "556x45_Box_Overpressured", "556x45_Carton_Overpressured" },
    },
    { id = "ammo_3030", sandboxKey = "Mult_Ammo_3030", standalone = { "3030_Box", "3030_Carton" } },
    {
        id = "ammo_12g_buckshot",
        sandboxKey = "Mult_Ammo_12G_Buckshot",
        standalone = { "12Gauge_Box_Buckshot", "12Gauge_Carton_Buckshot" },
    },
    {
        id = "ammo_12g_slug",
        sandboxKey = "Mult_Ammo_12G_Slug",
        standalone = { "12Gauge_Box_Slug", "12Gauge_Carton_Slug" },
    },
    {
        id = "ammo_40mm_buckshot",
        sandboxKey = "Mult_Ammo_40mm_Buckshot",
        standalone = { "40mm_Box_Buckshot" },
    },
    { id = "ammo_40mm_he", sandboxKey = "Mult_Ammo_40mm_HE", standalone = { "40mm_Box_HE" } },
    {
        id = "ammo_40mm_incendiary",
        sandboxKey = "Mult_Ammo_40mm_Incendiary",
        standalone = { "40mm_Box_Incendiary" },
    },
    { id = "ammo_50", sandboxKey = "Mult_Ammo_50", standalone = { "50_Box", "50_Carton" } },
    { id = "ammo_4570", sandboxKey = "Mult_Ammo_4570", standalone = { "4570_Box", "4570_Carton" } },
    { id = "ammo_762x39", sandboxKey = "Mult_Ammo_762x39", standalone = { "762x39_Box", "762x39_Carton" } },
    { id = "ammo_9x39", sandboxKey = "Mult_Ammo_9x39", standalone = { "9x39_Box", "9x39_Carton" } },
    { id = "ammo_545x39", sandboxKey = "Mult_Ammo_545x39", standalone = { "545x39_Box", "545x39_Carton" } },
    { id = "ammo_762x54", sandboxKey = "Mult_Ammo_762x54", standalone = { "762x54_Box", "762x54_Carton" } },
    { id = "ammo_3006", sandboxKey = "Mult_Ammo_3006", standalone = { "3006_Box", "3006_Carton" } },
}

local reverse = {}

for _, category in ipairs(CATEGORIES) do
    category.standalone = category.standalone or {}
    category.attached = category.attached or {}
    for _, item in ipairs(category.standalone) do
        reverse["MarzGuns." .. item] = category
    end
    for _, item in ipairs(category.attached) do
        reverse["MarzGuns." .. item] = category
    end
end

Classification.categories = CATEGORIES
Classification.reverse = reverse

function Classification.getCategory(fullType)
    return reverse[fullType]
end

GoMSpawnRates.Classification = Classification

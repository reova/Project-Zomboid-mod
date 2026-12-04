-- GoM Spawn Rate Extension 2.0 behavioral tests for the new GunsOfMarz API.

local assertions = 0
local originalPrint = print

local function assertTrue(value, message)
    assertions = assertions + 1
    if not value then error(message or "assertTrue failed") end
end

local function assertEqual(expected, actual, message)
    assertions = assertions + 1
    if expected ~= actual then
        error((message or "assertEqual failed") .. ": expected=" .. tostring(expected) ..
            " actual=" .. tostring(actual))
    end
end

local function assertApprox(expected, actual, message)
    assertions = assertions + 1
    if math.abs(expected - actual) > 0.000001 then
        error((message or "assertApprox failed") .. ": expected=" .. tostring(expected) ..
            " actual=" .. tostring(actual))
    end
end

local capturedLogs = {}
print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
    capturedLogs[#capturedLogs + 1] = table.concat(parts, "\t")
end

local randomValues = {}
local function queueRandom(...)
    randomValues = { ... }
end

function newrandom()
    return {
        random = function(self, first, second)
            local value = table.remove(randomValues, 1)
            if second ~= nil then
                if value == nil then return first end
                if value < first then return first end
                if value > second then return second end
                return value
            end
            if value == nil then return 1 end
            if value < 1 then return 1 end
            if value > first then return first end
            return value
        end,
    }
end

local tickHandlers = {}
local postHandler = nil
Events = {
    OnTick = {
        Add = function(fn) tickHandlers[fn] = true end,
        Remove = function(fn) tickHandlers[fn] = nil end,
    },
    OnPostDistributionMerge = {
        Add = function(fn) postHandler = fn end,
    },
}

SandboxVars = {
    GoMSpawnRates = {},
    MarzGuns = {
        VanillaWeaponReplacement = true,
        VanillaAmmoReplacement = true,
        VanillaAttachmentReplacement = true,
    },
}

ProceduralDistributions = { list = {} }
VehicleDistributions = {}
SuburbsDistributions = {}
BagsAndContainers = {}

local function makeItem(fullType, parent)
    local item = {
        fullType = fullType,
        modData = {},
        parent = parent,
        replacement = nil,
        bonuses = nil,
    }
    function item:getFullType() return self.fullType end
    function item:getModData() return self.modData end
    function item:getWorldItem() return {} end
    function item:getContainer()
        if not self.parent then return nil end
        return { getParent = function() return self.parent end }
    end
    return item
end

function instanceItem(fullType)
    return makeItem(fullType)
end

function instanceof(object, className)
    return object and object.className == className
end

local ItemSpawnCore = { SPAWNER_ITEM_MODDATA_KEY = "SpawnerItemType" }
function ItemSpawnCore.newDeferredQueue()
    return { mark = function() end, clear = function() end }
end
function ItemSpawnCore.resolve(item, entry, computeFn, queue, resolveFn)
    local replacement, bonuses = computeFn(item, entry)
    item.replacement = replacement
    item.bonuses = bonuses
end

local SpawnerTable = {
    ItemSpawnerMap = {
        ["MarzGuns.World_Mixed_Test_Spawner"] = {
            {
                { items = { "MarzGuns.M16A1", "MarzGuns.M14" }, amountChance = 1 },
                { items = { "MarzGuns.MKI_Suppressor" }, amountChance = 1 },
                { items = { "MarzGuns.9x19_Box" }, amountChance = 1 },
            },
        },
        ["MarzGuns.World_Assault_Test_Spawner"] = {
            { { items = { "MarzGuns.M16A1" }, amountChance = 1 } },
        },
    },
}

local VanillaTable = {
    VanillaWeaponMap = {
        ["Base.AssaultRifle"] = {
            { { items = { "MarzGuns.M16A1" }, amountChance = 1 } },
        },
    },
    VanillaMagazineMap = {},
    VanillaAmmoMap = {
        ["Base.Bullets9mmBox"] = {
            { { items = { "MarzGuns.9x19_Box" }, amountChance = 1 } },
        },
    },
    VanillaAttachmentMap = {
        ["Base.AmmoStraps"] = {
            { { items = { "MarzGuns.Rem700_Sling", "MarzGuns.ReflexS2_Sight" }, amountChance = 1 } },
        },
    },
}

local originalCalls = { select = 0, compute = 0, vanilla = 0, vanillaCompute = 0, vanillaType = 0 }
MarzGuns_OnCreate = {
    SelectItem = function(item) originalCalls.select = originalCalls.select + 1; item.original = true end,
    ComputeSpawnerItem = function(item) originalCalls.compute = originalCalls.compute + 1; return "original-spawner" end,
    VanillaReplace = function(item) originalCalls.vanilla = originalCalls.vanilla + 1; item.originalVanilla = true end,
    ComputeVanillaReplacement = function(item) originalCalls.vanillaCompute = originalCalls.vanillaCompute + 1; return "original-vanilla" end,
    ComputeVanillaReplacementType = function(fullType) originalCalls.vanillaType = originalCalls.vanillaType + 1; return "original-type" end,
}
local originalComputeSpawnerRef = MarzGuns_OnCreate.ComputeSpawnerItem
local originalComputeVanillaRef = MarzGuns_OnCreate.ComputeVanillaReplacement
local originalComputeVanillaTypeRef = MarzGuns_OnCreate.ComputeVanillaReplacementType

local originalRequire = require
require = function(name)
    if name == "MarzWeapons/OnCreate/ItemSpawnCore" then return ItemSpawnCore end
    if name == "MarzWeapons/OnCreate/ItemSpawnerTable" then return SpawnerTable end
    if name == "MarzWeapons/OnCreate/VanillaReplacerTable" then return VanillaTable end
    if name == "MarzWeapons/OnCreate/ItemSpawner" then return true end
    if name == "MarzWeapons/OnCreate/VanillaReplacer" then return true end
    if name == "MarzWeapons/OnCreate/AttachmentPointsTable" then return MarzGuns_AttachmentPointsTable end
    return originalRequire(name)
end

MarzGuns_AttachmentPointsTable = { weaponAttachmentTablesAndChances = {} }

local root = "Contents/mods/GoMSpawnRatesGunsOfMarz/42/media/lua/server/GoMSpawnRates/"
dofile(root .. "Classification.lua")
dofile(root .. "AttachedParts.lua")
dofile(root .. "Distributions.lua")
dofile(root .. "SpawnerAdapter.lua")

assertTrue(type(postHandler) == "function", "distribution event registered")
assertEqual(originalComputeSpawnerRef, MarzGuns_OnCreate.ComputeSpawnerItem,
    "zombie ComputeSpawnerItem callback identity preserved")
assertEqual(originalComputeVanillaRef, MarzGuns_OnCreate.ComputeVanillaReplacement,
    "vanilla compute callback identity preserved")
assertEqual(originalComputeVanillaTypeRef, MarzGuns_OnCreate.ComputeVanillaReplacementType,
    "vanilla type callback identity preserved")

local function reset(options)
    SandboxVars.GoMSpawnRates = options or {}
    ProceduralDistributions.list = {}
    VehicleDistributions = {}
    SuburbsDistributions = {}
    BagsAndContainers = {}
    MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances = {}
    GoMSpawnRates.loggedUnknown = {}
    capturedLogs = {}
    randomValues = {}
end

local function stats()
    return {
        scaled = 0, removed = 0, skipped = 0, unknown = 0,
        attachedScaled = 0, spawnersScaled = 0, spawnersRemoved = 0,
    }
end

assertEqual("bolt_rifle", GoMSpawnRates.Classification.getCategory("MarzGuns.REMINGTON_700").id, "Remington 700 classified")
assertEqual("semi_auto_rifle", GoMSpawnRates.Classification.getCategory("MarzGuns.MINI_14").id, "Mini-14 classified")
assertEqual("attached_magazine", GoMSpawnRates.Classification.getCategory("MarzGuns.223Magazine30_Mini14").id, "Mini-14 magazine classified")
assertEqual("sling", GoMSpawnRates.Classification.getCategory("MarzGuns.Rem700_Sling").id, "new sling classified")
assertEqual("pistol", GoMSpawnRates.Classification.getCategory("MarzGuns.VP70M").id, "VP70M classified")
assertEqual("shotgun", GoMSpawnRates.Classification.getCategory("MarzGuns.TOZ34").id, "TOZ34 classified")
assertEqual(48, #GoMSpawnRates.Classification.categories, "only active new-GoM categories are exposed")
local seenCategories = {}
for _, category in ipairs(GoMSpawnRates.Classification.categories) do
    for _, list in ipairs({ category.standalone or {}, category.attached or {} }) do
        for _, name in ipairs(list) do
            local prior = seenCategories[name]
            if prior then
                assertEqual(prior, category.id, "item cannot cross category boundaries: " .. name)
            else
                seenCategories[name] = category.id
            end
        end
    end
end

-- Multiplier 1 delegates byte-for-byte behavior to GoM.
reset()
local item = makeItem("MarzGuns.World_Mixed_Test_Spawner")
MarzGuns_OnCreate.SelectItem(item)
assertEqual(1, originalCalls.select, "default spawner delegates to GoM")
assertTrue(item.original, "original callback ran")
local vanilla = makeItem("Base.Bullets9mmBox")
MarzGuns_OnCreate.VanillaReplace(vanilla)
assertEqual(1, originalCalls.vanilla, "default vanilla replacement delegates to GoM")

-- Direct entries and homogeneous spawners scale across regular-loot tables.
reset({ Mult_AssaultRifle = 2, Mult_Ammo_9x19 = 0.5 })
ProceduralDistributions.list[1] = { items = {
    "MarzGuns.World_Assault_Test_Spawner", 10,
    "MarzGuns.9x19_Box", 2,
    "Base.Hammer", 4,
} }
VehicleDistributions[1] = { items = { "MarzGuns.World_Assault_Test_Spawner", 3 } }
local s = stats()
GoMSpawnRates.applyDistributionScale(s)
assertApprox(20, ProceduralDistributions.list[1].items[2], "assault spawner doubled")
assertApprox(1, ProceduralDistributions.list[1].items[4], "ammo direct entry halved")
assertApprox(6, VehicleDistributions[1].items[2], "vehicle spawner doubled")
assertEqual(4, ProceduralDistributions.list[1].items[6], "base item untouched")
assertEqual(3, s.scaled, "three weights scaled")
assertEqual(2, s.spawnersScaled, "two scaled pairs are spawners")

-- Mixed-spawner placeholder weight uses the mean primary multiplier.
reset({ Mult_AssaultRifle = 2, Mult_BattleRifle = 0.5 })
ProceduralDistributions.list[1] = { items = { "MarzGuns.World_Mixed_Test_Spawner", 8 } }
s = stats()
GoMSpawnRates.applyDistributionScale(s)
assertApprox(10, ProceduralDistributions.list[1].items[2], "mixed mean 1.25 applied")

-- All primary candidates at 0 remove the placeholder pair.
reset({ Mult_AssaultRifle = 0 })
ProceduralDistributions.list[1] = { items = {
    "Base.Hammer", 2,
    "MarzGuns.World_Assault_Test_Spawner", 10,
    "Base.Nails", 3,
} }
s = stats()
GoMSpawnRates.applyDistributionScale(s)
assertEqual(4, #ProceduralDistributions.list[1].items, "zero spawner pair removed")
assertEqual("Base.Hammer", ProceduralDistributions.list[1].items[1], "left neighbor intact")
assertEqual("Base.Nails", ProceduralDistributions.list[1].items[3], "right neighbor intact")
assertEqual(1, s.spawnersRemoved, "spawner removal counted")

-- Weighted candidate selection excludes zero-rate primary categories.
reset({ Mult_AssaultRifle = 0, Mult_BattleRifle = 2 })
queueRandom(1)
item = makeItem("MarzGuns.World_Mixed_Test_Spawner")
MarzGuns_OnCreate.SelectItem(item)
assertEqual("MarzGuns.M14", item.replacement.fullType, "zero assault candidate cannot resolve")

-- Bonus multipliers scale copies while primary rate remains independent.
reset({ Mult_Suppressors = 3 })
queueRandom(1, 1, 1, 1)
item = makeItem("MarzGuns.World_Mixed_Test_Spawner")
MarzGuns_OnCreate.SelectItem(item)
local suppressors = 0
for _, bonus in ipairs(item.bonuses or {}) do
    if bonus.fullType == "MarzGuns.MKI_Suppressor" then suppressors = suppressors + 1 end
end
assertEqual(3, suppressors, "one original suppressor draw becomes three copies")

reset({ Mult_Suppressors = 0, Mult_Ammo_9x19 = 0 })
queueRandom(1, 1, 1, 1)
item = makeItem("MarzGuns.World_Mixed_Test_Spawner")
MarzGuns_OnCreate.SelectItem(item)
assertEqual(0, #(item.bonuses or {}), "zero bonus categories suppress bundled bonuses")

-- Zombie-attached spawners stay on GoM's original path.
reset({ Mult_AssaultRifle = 0 })
item = makeItem("MarzGuns.World_Assault_Test_Spawner", { className = "IsoZombie" })
MarzGuns_OnCreate.SelectItem(item)
assertEqual(2, originalCalls.select, "zombie-attached spawner delegates to GoM")

-- Vanilla replacements: 0 retains vanilla, >1 remains one-for-one.
reset({ Mult_Ammo_9x19 = 0 })
vanilla = makeItem("Base.Bullets9mmBox")
MarzGuns_OnCreate.VanillaReplace(vanilla)
assertEqual(nil, vanilla.replacement, "ammo zero keeps vanilla ammo")
assertEqual(1, originalCalls.vanilla, "zero replacement does not call original")

reset({ Mult_Ammo_9x19 = 2 })
queueRandom(1, 1)
vanilla = makeItem("Base.Bullets9mmBox")
MarzGuns_OnCreate.VanillaReplace(vanilla)
assertEqual("MarzGuns.9x19_Box", vanilla.replacement.fullType, "replacement above one resolves")
assertEqual(0, #(vanilla.bonuses or {}), "one vanilla item never duplicates primary replacement")

-- Fractional replacement can decline and retain the vanilla item.
reset({ Mult_Ammo_9x19 = 0.5 })
queueRandom(1, 9000)
vanilla = makeItem("Base.Bullets9mmBox")
MarzGuns_OnCreate.VanillaReplace(vanilla)
assertEqual(nil, vanilla.replacement, "fractional roll can retain vanilla")

-- Mixed vanilla attachment pools respect category weights.
reset({ Mult_Slings = 5, Mult_ReflexSights = 0 })
queueRandom(1, 1, 1)
vanilla = makeItem("Base.AmmoStraps")
MarzGuns_OnCreate.VanillaReplace(vanilla)
assertEqual("MarzGuns.Rem700_Sling", vanilla.replacement.fullType, "zero reflex candidate excluded")

-- New attached optionals scale, preserve mounts, and never alter required parts.
reset({ Mult_Slings = 2, Mult_AttachedMagazines = 0 })
MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances = {
    ["MarzGuns.MINI_14"] = {
        required = { "MarzGuns.Bolt_Lock" },
        optionals = {
            "MarzGuns.Rem700_Sling:10:SLING",
            "MarzGuns.223Magazine30_Mini14:50:MAG",
        },
    },
}
s = stats()
GoMSpawnRates.applyAttachedScale(MarzGuns_AttachmentPointsTable, s)
local attached = MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances["MarzGuns.MINI_14"]
assertEqual("MarzGuns.Rem700_Sling:20:SLING", attached.optionals[1], "sling chance doubled")
assertEqual("MarzGuns.223Magazine30_Mini14:0:MAG", attached.optionals[2], "Mini-14 mag disabled")
assertEqual("MarzGuns.Bolt_Lock", attached.required[1], "required part untouched")

-- Unknown direct items are logged once and left unchanged.
reset({ Mult_AssaultRifle = 2 })
ProceduralDistributions.list[1] = { items = {
    "MarzGuns.NEW_UNKNOWN", 7,
    "MarzGuns.NEW_UNKNOWN", 3,
} }
s = stats()
GoMSpawnRates.applyDistributionScale(s)
assertEqual(7, ProceduralDistributions.list[1].items[2], "unknown weight unchanged")
assertEqual(1, s.unknown, "unknown logged once")

reset({ Mult_Pistol = 99, Mult_Shotgun = -2 })
assertEqual(10, GoMSpawnRates.getMultiplier("Mult_Pistol"), "upper clamp")
assertEqual(0, GoMSpawnRates.getMultiplier("Mult_Shotgun"), "lower clamp")
assertEqual(1, GoMSpawnRates.getMultiplier("Mult_Revolver"), "missing defaults to one")

print = originalPrint
originalPrint("GoMSpawnRatesGunsOfMarz behavior tests passed: " .. tostring(assertions) .. " assertions")

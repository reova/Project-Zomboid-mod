-- GoM Spawn Rate Extension 2.0 - GunsOfMarz spawner/replacer adapter
--
-- The new GoM publishes placeholder items which resolve later through
-- ItemSpawnerTable. Distribution weights alone cannot control mixed spawners,
-- so this adapter applies category weights to both the placeholder frequency
-- and its eventual candidate selection.
--
-- Invariants:
--   * every relevant multiplier == 1 delegates to GoM's original functions;
--   * zombie-attached spawners delegate to GoM and stay outside this mod's
--     regular-loot scope;
--   * unknown candidates are left at multiplier 1 and logged once;
--   * vanilla replacement can be reduced/disabled, but values above 1 cannot
--     create more than one replacement from one vanilla item.

GoMSpawnRates = GoMSpawnRates or {}

local ItemSpawnCore = require("MarzWeapons/OnCreate/ItemSpawnCore")
local SpawnerTable = require("MarzWeapons/OnCreate/ItemSpawnerTable")
local VanillaReplacerTable = require("MarzWeapons/OnCreate/VanillaReplacerTable")

-- Ensure the original public callbacks exist before capturing them.
require("MarzWeapons/OnCreate/ItemSpawner")
require("MarzWeapons/OnCreate/VanillaReplacer")

local Adapter = GoMSpawnRates.SpawnerAdapter or {}
local r = newrandom()
local WEIGHT_PRECISION = 10000

local originalSelectItem = MarzGuns_OnCreate.SelectItem
local originalVanillaReplace = MarzGuns_OnCreate.VanillaReplace

local spawnerQueue = ItemSpawnCore.newDeferredQueue()
local vanillaQueue = ItemSpawnCore.newDeferredQueue()

local function multiplierForType(fullType)
    -- Current GoM 42.20.3 contains this misspelled replacement candidate.
    -- Treat it as .357 for multiplier purposes without claiming it is a real
    -- script item; at multiplier 1 the strict original-callback path remains.
    if fullType == "MarzGuns.bullet_357" then
        if not Adapter.loggedBroken357 then
            Adapter.loggedBroken357 = true
            print("[GoMSpawnRates] WARNING: GunsOfMarz candidate MarzGuns.bullet_357 does not exist; treating its rate as .357 Magnum.")
        end
        return GoMSpawnRates.getMultiplier("Mult_Ammo_357")
    end
    local category = GoMSpawnRates.Classification.getCategory(fullType)
    if not category then
        GoMSpawnRates.logUnknown(fullType)
        return 1
    end
    return GoMSpawnRates.getMultiplier(category.sandboxKey)
end

local function listMean(list)
    if not list or #list == 0 then return 0 end
    local total = 0
    for i = 1, #list do
        total = total + multiplierForType(list[i])
    end
    return total / #list
end

local function entryMean(entry)
    local primary = entry and entry[1]
    return listMean(primary and primary.items)
end

local function mapMean(entries)
    if not entries or #entries == 0 then return 0 end
    local total = 0
    for i = 1, #entries do
        total = total + entryMean(entries[i])
    end
    return total / #entries
end

local function allDefault(entries)
    if not entries then return true end
    for i = 1, #entries do
        local entry = entries[i]
        for optionIndex = 1, #entry do
            local items = entry[optionIndex] and entry[optionIndex].items
            for itemIndex = 1, #(items or {}) do
                if multiplierForType(items[itemIndex]) ~= 1 then
                    return false
                end
            end
        end
    end
    return true
end

local function weightedPick(list, weightFn)
    if not list or #list == 0 then return nil end
    local weights = {}
    local total = 0
    for i = 1, #list do
        local rawWeight = weightFn(list[i])
        if rawWeight < 0 then rawWeight = 0 end
        local weight = math.floor(rawWeight * WEIGHT_PRECISION + 0.5)
        weights[i] = weight
        total = total + weight
    end
    if total <= 0 then return nil end

    local roll = r:random(total)
    if roll < 1 then roll = 1 end
    local cumulative = 0
    for i = 1, #list do
        cumulative = cumulative + weights[i]
        if roll <= cumulative then
            return list[i]
        end
    end
    return list[#list]
end

local function selectedPrimaryType(spawnerItem, candidates)
    local modData = spawnerItem:getModData()
    local selected = modData[ItemSpawnCore.SPAWNER_ITEM_MODDATA_KEY]
    if selected then return selected end

    selected = weightedPick(candidates, multiplierForType)
    if selected then
        modData[ItemSpawnCore.SPAWNER_ITEM_MODDATA_KEY] = selected
    end
    return selected
end

local function stochasticCopies(multiplier)
    if multiplier <= 0 then return 0 end
    local copies = math.floor(multiplier)
    local fraction = multiplier - copies
    if fraction > 0 then
        local threshold = math.floor(fraction * WEIGHT_PRECISION + 0.5)
        local roll = r:random(WEIGHT_PRECISION)
        if roll < 1 then roll = 1 end
        if roll <= threshold then copies = copies + 1 end
    end
    return copies
end

local function cappedReplacementChance(multiplier)
    if multiplier > 1 then return 1 end
    return multiplier
end

local function rollScaledOptionItems(bonusItems, option)
    local list = option and option.items
    local maxCount = option and option.amountChance
    if not list or #list == 0 or not maxCount or maxCount <= 0 then return end

    local count = r:random(0, maxCount)
    for _ = 1, count do
        -- Keep GoM's original uniform candidate draw, then scale copies for
        -- that candidate. This multiplies each item's expected bonus count.
        local selectedType = list[r:random(#list)]
        local copies = stochasticCopies(multiplierForType(selectedType))
        for _copy = 1, copies do
            local item = instanceItem(selectedType)
            if item then bonusItems[#bonusItems + 1] = item end
        end
    end
end

local function computeWeighted(spawnerItem, entry, replacementChance)
    if not entry or #entry == 0 then return nil end
    if replacementChance then
        if replacementChance <= 0 then return nil end
        if replacementChance < 1 then
            local threshold = math.floor(replacementChance * WEIGHT_PRECISION + 0.5)
            local roll = r:random(WEIGHT_PRECISION)
            if roll < 1 then roll = 1 end
            if roll > threshold then return nil end
        end
    end

    local selectedType = selectedPrimaryType(spawnerItem, entry[1].items)
    if not selectedType then return nil end
    local newItem = instanceItem(selectedType)
    if not newItem then return nil end

    local bonusItems = {}
    for i = 2, #entry do
        rollScaledOptionItems(bonusItems, entry[i])
    end
    return newItem, bonusItems
end

local function isZombieAttached(item)
    local container = item and item:getContainer()
    local parent = container and container:getParent()
    return parent and type(instanceof) == "function" and instanceof(parent, "IsoZombie")
end

local function resolveSpawnerItem(item)
    local entries = SpawnerTable.ItemSpawnerMap[item:getFullType()]
    if not entries then return end
    local selectedEntry = weightedPick(entries, entryMean)
    if not selectedEntry then return end
    ItemSpawnCore.resolve(item, selectedEntry, function(spawnerItem, entry)
        return computeWeighted(spawnerItem, entry)
    end, spawnerQueue, resolveSpawnerItem)
end

local function getVanillaEntries(fullType)
    local vars = (SandboxVars and SandboxVars.MarzGuns) or {}
    local weapon = VanillaReplacerTable.VanillaWeaponMap[fullType]
    local magazine = VanillaReplacerTable.VanillaMagazineMap[fullType]
    local ammo = VanillaReplacerTable.VanillaAmmoMap[fullType]
    local attachment = VanillaReplacerTable.VanillaAttachmentMap[fullType]
    return (vars.VanillaWeaponReplacement and (weapon or magazine))
        or (vars.VanillaAmmoReplacement and ammo)
        or (vars.VanillaAttachmentReplacement and attachment)
end

local function resolveVanillaItem(item)
    local entries = getVanillaEntries(item:getFullType())
    if not entries then return end
    local mean = mapMean(entries)
    local selectedEntry = weightedPick(entries, entryMean)
    if not selectedEntry then return end
    ItemSpawnCore.resolve(item, selectedEntry, function(spawnerItem, entry)
        return computeWeighted(spawnerItem, entry, cappedReplacementChance(mean))
    end, vanillaQueue, resolveVanillaItem)
end

function Adapter.getSpawnerMultiplier(fullType)
    local entries = SpawnerTable.ItemSpawnerMap[fullType]
    if not entries then return nil end
    return mapMean(entries)
end

function Adapter.isSpawnerDefault(fullType)
    return allDefault(SpawnerTable.ItemSpawnerMap[fullType])
end

function Adapter.getSpawnerTable()
    return SpawnerTable.ItemSpawnerMap
end

if not Adapter.installed then
    function MarzGuns_OnCreate.SelectItem(item)
        if not item then return end
        local entries = SpawnerTable.ItemSpawnerMap[item:getFullType()]
        if not entries or isZombieAttached(item) or allDefault(entries) then
            return originalSelectItem(item)
        end
        return resolveSpawnerItem(item)
    end

    function MarzGuns_OnCreate.VanillaReplace(item)
        if not item then return end
        local entries = getVanillaEntries(item:getFullType())
        if not entries or isZombieAttached(item) or allDefault(entries) then
            return originalVanillaReplace(item)
        end
        return resolveVanillaItem(item)
    end

    Adapter.installed = true
end

GoMSpawnRates.SpawnerAdapter = Adapter

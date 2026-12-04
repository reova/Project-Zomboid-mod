-- GoM Spawn Rate Extension - Regular Loot Distribution Scaler
--
-- Runs after GoM's own OnPostDistributionMerge handler (this Mod declares
-- loadModAfter=GunsOfMarz, so its event handler is registered afterwards).
--
-- Direct items use their category multiplier. New-GoM placeholder spawners use
-- the average multiplier of their primary candidates; SpawnerAdapter then
-- applies weighted candidate selection so each primary category receives the
-- requested relative rate. multiplier == 0 removes the pair. multiplier == 1
-- leaves the table completely untouched (strict no-op).
--
-- Zombie attached weapons (AttachedWeaponDefinitions) and data.weapons lists
-- are intentionally not modified.

GoMSpawnRates = GoMSpawnRates or {}

local MARZGUNS_PREFIX = "MarzGuns."

local DISTRIBUTION_TABLE_SOURCES = {
    { name = "Procedural", source = function() return ProceduralDistributions.list end },
    { name = "Vehicle", source = function() return VehicleDistributions end },
    { name = "Suburbs", source = function() return SuburbsDistributions end },
    { name = "BagsAndContainers", source = function() return BagsAndContainers end },
}

GoMSpawnRates.loggedUnknown = GoMSpawnRates.loggedUnknown or {}

function GoMSpawnRates.logUnknown(itemId, stats)
    if not GoMSpawnRates.loggedUnknown[itemId] then
        GoMSpawnRates.loggedUnknown[itemId] = true
        print("[GoMSpawnRates] WARNING: unclassified MarzGuns full type: " .. tostring(itemId))
        if stats then
            stats.unknown = (stats.unknown or 0) + 1
        end
    end
end

function GoMSpawnRates.getMultiplier(sandboxKey)
    local group = SandboxVars and SandboxVars.GoMSpawnRates
    if not group then
        return 1
    end
    local value = tonumber(group[sandboxKey])
    if not value then
        return 1
    end
    if value <= 0 then
        return 0
    end
    if value > 10 then
        return 10
    end
    return value
end

local function scalePair(items, index, weight, multiplier, stats, isSpawner)
    if multiplier == 0 then
        table.remove(items, index + 1)
        table.remove(items, index)
        stats.removed = stats.removed + 1
        if isSpawner then stats.spawnersRemoved = (stats.spawnersRemoved or 0) + 1 end
        return false
    end
    if multiplier ~= 1 then
        items[index + 1] = weight * multiplier
        stats.scaled = stats.scaled + 1
        if isSpawner then stats.spawnersScaled = (stats.spawnersScaled or 0) + 1 end
    end
    return true
end

local function scaleData(data, stats)
    if not data.items then
        return
    end

    local items = data.items
    local index = 1
    while index < #items do
        local itemId = items[index]
        if type(itemId) == "string" and string.sub(itemId, 1, #MARZGUNS_PREFIX) == MARZGUNS_PREFIX then
            local weight = tonumber(items[index + 1])
            local spawnerMultiplier = GoMSpawnRates.SpawnerAdapter
                and GoMSpawnRates.SpawnerAdapter.getSpawnerMultiplier(itemId)
            if spawnerMultiplier ~= nil then
                if weight then
                    if scalePair(items, index, weight, spawnerMultiplier, stats, true) then
                        index = index + 2
                    end
                else
                    stats.skipped = stats.skipped + 1
                    index = index + 2
                end
            else
                local category = GoMSpawnRates.Classification.getCategory(itemId)
                if category then
                    local multiplier = GoMSpawnRates.getMultiplier(category.sandboxKey)
                    if weight then
                        if scalePair(items, index, weight, multiplier, stats, false) then
                            index = index + 2
                        end
                    else
                        stats.skipped = stats.skipped + 1
                        index = index + 2
                    end
                else
                    -- New full type added by a GoM update: diagnose, never guess.
                    GoMSpawnRates.logUnknown(itemId, stats)
                    index = index + 2
                end
            end
        else
            index = index + 2
        end
    end
end

function GoMSpawnRates.applyDistributionScale(stats)
    for _, source in ipairs(DISTRIBUTION_TABLE_SOURCES) do
        local ok, tableRef = pcall(source.source)
        if ok and tableRef then
            for _, data in pairs(tableRef) do
                scaleData(data, stats)
            end
        else
            print("[GoMSpawnRates] WARNING: distribution table not available: " .. source.name)
        end
    end
end

function GoMSpawnRates.applyAll()
    if GoMSpawnRates_Applied then
        return
    end

    local stats = {
        scaled = 0,
        removed = 0,
        skipped = 0,
        unknown = 0,
        attachedScaled = 0,
        spawnersScaled = 0,
        spawnersRemoved = 0,
    }

    if not GoMSpawnRates.Classification then
        print("[GoMSpawnRates] ERROR: classification data not loaded; scale aborted.")
        return
    end

    GoMSpawnRates.applyDistributionScale(stats)
    if GoMSpawnRates.applyAttachedScaleFromGoM then
        GoMSpawnRates.applyAttachedScaleFromGoM(stats)
    end

    GoMSpawnRates_Applied = true
    print(string.format(
        "[GoMSpawnRates] applied: %d weights scaled (%d spawners), %d removed (%d spawners), %d skipped, %d unknown, %d attached chances scaled",
        stats.scaled, stats.spawnersScaled, stats.removed, stats.spawnersRemoved,
        stats.skipped, stats.unknown, stats.attachedScaled))
end

Events.OnPostDistributionMerge.Add(function()
    GoMSpawnRates.applyAll()
end)

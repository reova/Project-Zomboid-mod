-- GoM Spawn Rate Extension - Attached Optional Parts Scaler
--
-- Scales the percentage of optional spawn-attached parts/magazines in GoM's
-- AttachmentPointsTable. Only entries listed under 'optionals' are rewritten:
--   newChance = clamp(originalChance * multiplier, 0, 100)
-- 'required' / integrated attachments are never modified. When every
-- multiplier is 1 the strings remain byte-for-byte identical (strict no-op).
-- Entries that are unclassified after a GoM update are logged once and left
-- untouched instead of being silently miscategorized.

GoMSpawnRates = GoMSpawnRates or {}

local function clampChance(value)
    if value < 0 then
        return 0
    end
    if value > 100 then
        return 100
    end
    return value
end

local function roundChance(value)
    return math.floor(value * 1000 + 0.5) / 1000
end

function GoMSpawnRates.applyAttachedScale(attachmentTable, stats)
    local weaponsTable = attachmentTable and attachmentTable.weaponAttachmentTablesAndChances
    if not weaponsTable then
        print("[GoMSpawnRates] WARNING: MarzGuns AttachmentPointsTable has no weaponAttachmentTablesAndChances; attached optional chances were NOT scaled.")
        return
    end

    for _, entry in pairs(weaponsTable) do
        local optionals = entry.optionals
        if optionals then
            for index, text in ipairs(optionals) do
                local itemType, chanceText, mount = string.match(text, "^([^:]+):([^:]+):([^:]+)$")
                local hasMount = true
                if not itemType then
                    itemType, chanceText = string.match(text, "^([^:]+):([^:]+)$")
                    hasMount = false
                end
                if not itemType then
                    -- Entry without any percentage follows GoM's parser default: 100.
                    itemType = text
                    chanceText = nil
                    hasMount = false
                end

                local category = GoMSpawnRates.Classification.getCategory(itemType)
                local chance = tonumber(chanceText)
                if not chance then
                    chance = 100
                end

                if category then
                    local multiplier = GoMSpawnRates.getMultiplier(category.sandboxKey)
                    if multiplier ~= 1 then
                        local newChance = roundChance(clampChance(chance * multiplier))
                        if hasMount then
                            optionals[index] = itemType .. ":" .. tostring(newChance) .. ":" .. mount
                        else
                            optionals[index] = itemType .. ":" .. tostring(newChance)
                        end
                        stats.attachedScaled = stats.attachedScaled + 1
                    end
                else
                    -- New optional part added by a GoM update: diagnose once.
                    GoMSpawnRates.logUnknown(itemType, stats)
                end
            end
        end
    end
end

function GoMSpawnRates.applyAttachedScaleFromGoM(stats)
    local attachmentTable = MarzGuns_AttachmentPointsTable
    if not attachmentTable then
        local ok, mod = pcall(require, "MarzWeapons/OnCreate/AttachmentPointsTable")
        if ok and type(mod) == "table" then
            attachmentTable = mod
        end
    end
    if not attachmentTable then
        print("[GoMSpawnRates] WARNING: could not load MarzWeapons/OnCreate/AttachmentPointsTable; attached optional chances were NOT scaled.")
        return
    end
    GoMSpawnRates.applyAttachedScale(attachmentTable, stats)
end

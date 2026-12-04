-- GoM Spawn Rate Extension - behavioral tests
-- Covers: multiplier 1 no-op, 0 removal, 0.5, 2, 10 clamp, duplicate
-- entries, the four distribution table types, enable-switch non-reinsertion,
-- attached standard/large magazine grouping, required parts untouched,
-- mount codes preserved, idempotency, unknown-item diagnostics, and ammo
-- Box+Carton handling.

local assertions = 0
local originalPrint = print

local function assertTrue(value, message)
    assertions = assertions + 1
    if not value then
        error(message or "assertTrue failed")
    end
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
    for index = 1, select("#", ...) do
        parts[index] = tostring(select(index, ...))
    end
    capturedLogs[#capturedLogs + 1] = table.concat(parts, "\t")
end

local registeredHandler = nil
Events = {
    OnPostDistributionMerge = {
        Add = function(fn)
            registeredHandler = fn
        end,
    },
}

SandboxVars = { GoMSpawnRates = {} }

ProceduralDistributions = { list = {} }
VehicleDistributions = {}
SuburbsDistributions = {}
BagsAndContainers = {}

MarzGuns_AttachmentPointsTable = {
    weaponAttachmentTablesAndChances = {},
}

dofile("Contents/mods/GoMSpawnRates/42/media/lua/server/GoMSpawnRates/Classification.lua")
dofile("Contents/mods/GoMSpawnRates/42/media/lua/server/GoMSpawnRates/AttachedParts.lua")
dofile("Contents/mods/GoMSpawnRates/42/media/lua/server/GoMSpawnRates/Distributions.lua")

assertTrue(type(registeredHandler) == "function", "OnPostDistributionMerge handler must be registered")

local function resetSandbox(defaults)
    SandboxVars.GoMSpawnRates = {}
    if defaults then
        for key, value in pairs(defaults) do
            SandboxVars.GoMSpawnRates[key] = value
        end
    end
end

local function clearTables()
    ProceduralDistributions.list = {}
    VehicleDistributions = {}
    SuburbsDistributions = {}
    BagsAndContainers = {}
    MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances = {}
end

local function resetRuntime(defaults)
    GoMSpawnRates_Applied = nil
    GoMSpawnRates.loggedUnknown = {}
    capturedLogs = {}
    clearTables()
    resetSandbox(defaults)
end

local function addEntry(tableRef, items, weapons)
    local data = { items = items }
    if weapons then
        data.weapons = weapons
    end
    tableRef[#tableRef + 1] = data
end

local function hasLogContaining(text)
    for _, line in ipairs(capturedLogs) do
        if string.find(line, text, 1, true) then
            return true
        end
    end
    return false
end

local function countLogContaining(text)
    local count = 0
    for _, line in ipairs(capturedLogs) do
        if string.find(line, text, 1, true) then
            count = count + 1
        end
    end
    return count
end

-- 1. Default multiplier 1 must be a strict no-op (identical arrays, no logs).
resetRuntime()
local beforeItems = {
    "Base.CannedFood", 4,
    "MarzGuns.M16A1", 0.3,
    "Base.Nails", 2,
    "MarzGuns.M16A1", 0.05,
    "MarzGuns.9x19_Box", 1,
}
addEntry(ProceduralDistributions.list, beforeItems, { "MarzGuns.M16A1" })
local beforeCopy = {}
for index, value in ipairs(beforeItems) do
    beforeCopy[index] = value
end

local stats = { scaled = 0, removed = 0, skipped = 0, unknown = 0, attachedScaled = 0 }
GoMSpawnRates.applyDistributionScale(stats)
GoMSpawnRates.applyAttachedScale(MarzGuns_AttachmentPointsTable, stats)
assertEqual(0, stats.scaled, "default 1 must not scale anything")
assertEqual(0, stats.removed, "default 1 must not remove anything")
assertEqual(0, stats.unknown, "default 1 must not log unknowns")
for index, value in ipairs(beforeCopy) do
    assertEqual(value, beforeItems[index], "default 1 must keep item pair intact")
end
assertEqual("MarzGuns.M16A1", beforeItems[7], "default 1 must keep duplicate entry")
assertEqual(0.05, beforeItems[8], "default 1 must keep duplicate weight")
assertEqual("MarzGuns.M16A1", ProceduralDistributions.list[1].weapons[1],
    "data.weapons must never be modified")

-- 2. 0.5 / 2 scaling across all four distribution table types.
resetRuntime({ Mult_AssaultRifle = 2, Mult_Ammo_9x19 = 0.5 })
addEntry(ProceduralDistributions.list, {
    "MarzGuns.M16A1", 0.3,
    "MarzGuns.M16A1", 0.05,
    "Base.Twigs", 6,
})
addEntry(VehicleDistributions, { "MarzGuns.M16A1", 0.1 })
addEntry(SuburbsDistributions, { "MarzGuns.9x19_Box", 1, "MarzGuns.9x19_Carton", 2 })
addEntry(BagsAndContainers, { "MarzGuns.M16A1", 0.2, "MarzGuns.40mm_Box_HE", 0.05 })
stats = { scaled = 0, removed = 0, skipped = 0, unknown = 0, attachedScaled = 0 }
GoMSpawnRates.applyDistributionScale(stats)
assertEqual(6, stats.scaled, "six MarzGuns weights should be scaled (40mm HE keeps default 1)")
assertEqual(0, stats.removed, "no removals in 0.5/2 scenario")
assertApprox(0.6, ProceduralDistributions.list[1].items[2], "assault rifle weight doubled")
assertApprox(0.1, ProceduralDistributions.list[1].items[4], "duplicate assault rifle weight doubled")
assertEqual(6, ProceduralDistributions.list[1].items[6], "vanilla item weight untouched")
assertApprox(0.2, VehicleDistributions[1].items[2], "vehicle table scaled")
assertApprox(0.5, SuburbsDistributions[1].items[2], "9x19 Box halved")
assertApprox(1, SuburbsDistributions[1].items[4], "9x19 Carton halved")
assertApprox(0.4, BagsAndContainers[1].items[2], "bag table scaled")
assertApprox(0.05, BagsAndContainers[1].items[4], "40mm HE unchanged when ammo category untouched")

-- 3. Multiplier 0 removes the item/weight pair without disturbing neighbours.
resetRuntime({ Mult_Pistol = 0 })
addEntry(ProceduralDistributions.list, {
    "Base.LeadPipe", 1,
    "MarzGuns.M1911", 0.5,
    "MarzGuns.M92FS", 0.7,
    "Base.Hammer", 2,
})
stats = { scaled = 0, removed = 0, skipped = 0, unknown = 0, attachedScaled = 0 }
GoMSpawnRates.applyDistributionScale(stats)
assertEqual(2, stats.removed, "two pistol entries removed")
assertEqual(4, #ProceduralDistributions.list[1].items, "removal must keep neighbours aligned")
assertEqual("Base.LeadPipe", ProceduralDistributions.list[1].items[1], "first neighbour preserved")
assertEqual(1, ProceduralDistributions.list[1].items[2], "first neighbour weight preserved")
assertEqual("Base.Hammer", ProceduralDistributions.list[1].items[3], "last neighbour preserved")
assertEqual(2, ProceduralDistributions.list[1].items[4], "last neighbour weight preserved")

-- 4. A disabled (never injected) item is not re-added by the scaler.
resetRuntime({ Mult_AssaultRifle = 2, Mult_Shotgun = 0 })
addEntry(ProceduralDistributions.list, { "MarzGuns.M16A1", 0.3 })
stats = { scaled = 0, removed = 0, skipped = 0, unknown = 0, attachedScaled = 0 }
GoMSpawnRates.applyDistributionScale(stats)
assertEqual(1, stats.scaled, "existing entry scaled")
for _, item in ipairs(ProceduralDistributions.list[1].items) do
    assertTrue(item ~= "MarzGuns.VP70M", "disabled weapon must not be re-added")
    assertTrue(item ~= "MarzGuns.TOZ34", "uninjected shotgun must not be re-added")
end
assertEqual(2, #ProceduralDistributions.list[1].items, "scaler must never insert new pairs")

-- 5. Attached optional scaling: standard vs large magazines, mount codes,
--    required parts untouched, 10 -> clamp 100.
resetRuntime({
    Mult_AttachedMagazines = 2,
    Mult_AttachedLargeMagazines = 0.5,
    Mult_ReflexSights = 10,
})
MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances = {
    ["MarzGuns.M16A1"] = {
        required = { "MarzGuns.Bolt_Lock" },
        optionals = {
            "MarzGuns.556x45Magazine30_STANAG:30:PRU",
            "MarzGuns.556x45Magazine150_STANAG:1:PRU",
            "MarzGuns.ReflexS2_Sight:15:PRU",
        },
    },
    ["MarzGuns.M92FS"] = {
        required = { "MarzGuns.Slide_Lock" },
        optionals = {
            "MarzGuns.9x19Magazine15_M92FS:50",
            "MarzGuns.9x19Magazine50_M92FS:5",
            "MarzGuns.PL4_Sight:5:BM",
        },
    },
    ["MarzGuns.TOZ34"] = {
        required = { "MarzGuns.Barrel_Close" },
    },
}
stats = { scaled = 0, removed = 0, skipped = 0, unknown = 0, attachedScaled = 0 }
GoMSpawnRates.applyAttachedScale(MarzGuns_AttachmentPointsTable, stats)
local m16 = MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances["MarzGuns.M16A1"]
assertEqual("MarzGuns.Bolt_Lock", m16.required[1], "required attachment must be untouched")
assertEqual("MarzGuns.556x45Magazine30_STANAG:60:PRU", m16.optionals[1],
    "standard magazine chance doubled, mount code preserved")
assertEqual("MarzGuns.556x45Magazine150_STANAG:0.5:PRU", m16.optionals[2],
    "large magazine chance halved")
assertEqual("MarzGuns.ReflexS2_Sight:100:PRU", m16.optionals[3],
    "reflex sight chance 15x10 clamped to 100")
local m92 = MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances["MarzGuns.M92FS"]
assertEqual("MarzGuns.9x19Magazine15_M92FS:100", m92.optionals[1],
    "standard pistol magazine chance doubled (no mount, no suffix)")
assertEqual("MarzGuns.9x19Magazine50_M92FS:2.5", m92.optionals[2],
    "large pistol magazine chance halved")
assertEqual("MarzGuns.PL4_Sight:50:BM", m92.optionals[3],
    "pistol sight chance 5x10 = 50, mount code preserved")
assertEqual(6, stats.attachedScaled, "six optional entries scaled")
local toz = MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances["MarzGuns.TOZ34"]
assertEqual("MarzGuns.Barrel_Close", toz.required[1], "weapon without optionals untouched")

-- 6. Idempotency: the event handler must not re-scale within one startup.
resetRuntime({ Mult_AssaultRifle = 2 })
addEntry(ProceduralDistributions.list, { "MarzGuns.M16A1", 0.3 })
registeredHandler()
assertTrue(GoMSpawnRates_Applied == true, "applied flag must be set")
assertApprox(0.6, ProceduralDistributions.list[1].items[2], "first application doubles weight")
registeredHandler()
assertApprox(0.6, ProceduralDistributions.list[1].items[2],
    "second application must not double again")

-- 7. Unknown full types are diagnosed once and never silently miscategorized.
resetRuntime({ Mult_AssaultRifle = 2 })
addEntry(ProceduralDistributions.list, {
    "MarzGuns.NEW_GUN_X", 0.5,
    "MarzGuns.M16A1", 0.3,
})
MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances = {
    ["MarzGuns.M16A1"] = {
        required = { "MarzGuns.Bolt_Lock" },
        optionals = { "MarzGuns.NEW_ATTACH_X:5" },
    },
}
stats = { scaled = 0, removed = 0, skipped = 0, unknown = 0, attachedScaled = 0 }
GoMSpawnRates.applyDistributionScale(stats)
GoMSpawnRates.applyAttachedScale(MarzGuns_AttachmentPointsTable, stats)
assertEqual(1, stats.scaled, "known item still scaled")
assertEqual(2, stats.unknown, "one unknown distribution item and one unknown attached item")
assertEqual(0.5, ProceduralDistributions.list[1].items[2], "unknown distribution item left intact")
assertEqual("MarzGuns.NEW_ATTACH_X:5",
    MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances["MarzGuns.M16A1"].optionals[1],
    "unknown attached item left intact")
assertEqual(1, countLogContaining("MarzGuns.NEW_GUN_X"), "unknown gun logged exactly once")
assertEqual(1, countLogContaining("MarzGuns.NEW_ATTACH_X"), "unknown attachment logged exactly once")

-- 8. Ammo multiplier 0 removes both Box and Carton of that caliber.
resetRuntime({ Mult_Ammo_40mm_HE = 0 })
addEntry(ProceduralDistributions.list, {
    "MarzGuns.40mm_Box_HE", 0.05,
    "MarzGuns.40mm_Box_Buckshot", 0.05,
    "MarzGuns.3006_Box", 0.3,
})
stats = { scaled = 0, removed = 0, skipped = 0, unknown = 0, attachedScaled = 0 }
GoMSpawnRates.applyDistributionScale(stats)
assertEqual(1, stats.removed, "40mm HE box removed")
assertEqual("MarzGuns.40mm_Box_Buckshot", ProceduralDistributions.list[1].items[1],
    "40mm buckshot stays")
assertEqual("MarzGuns.3006_Box", ProceduralDistributions.list[1].items[3],
    "30-06 stays")

-- 9. Multiplier helper clamps to [0, 10].
resetRuntime({ Mult_Pistol = 99, Mult_Shotgun = -3, Mult_SMG = 0 })
assertEqual(10, GoMSpawnRates.getMultiplier("Mult_Pistol"), "99 clamped to 10")
assertEqual(0, GoMSpawnRates.getMultiplier("Mult_Shotgun"), "-3 clamped to 0")
assertEqual(0, GoMSpawnRates.getMultiplier("Mult_SMG"), "0 stays 0")
assertEqual(1, GoMSpawnRates.getMultiplier("Mult_Revolver"), "missing option defaults to 1")

-- 10. Default-1 attached strings remain byte-for-byte identical.
resetRuntime()
MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances = {
    ["MarzGuns.M16A1"] = {
        required = { "MarzGuns.Bolt_Lock" },
        optionals = {
            "MarzGuns.556x45Magazine20_STANAG:50:PRU",
            "MarzGuns.Bipod_Folded:5:PRD",
            "MarzGuns.Stub_Foregrip:10",
        },
    },
}
local originalStrings = {}
for index, text in ipairs(MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances["MarzGuns.M16A1"].optionals) do
    originalStrings[index] = text
end
stats = { scaled = 0, removed = 0, skipped = 0, unknown = 0, attachedScaled = 0 }
GoMSpawnRates.applyAttachedScale(MarzGuns_AttachmentPointsTable, stats)
assertEqual(0, stats.attachedScaled, "default 1 must not scale attached strings")
for index, text in ipairs(MarzGuns_AttachmentPointsTable.weaponAttachmentTablesAndChances["MarzGuns.M16A1"].optionals) do
    assertEqual(originalStrings[index], text, "attached string must stay byte-for-byte identical")
end

originalPrint("GoMSpawnRates behavior tests passed: " .. tostring(assertions) .. " assertions")

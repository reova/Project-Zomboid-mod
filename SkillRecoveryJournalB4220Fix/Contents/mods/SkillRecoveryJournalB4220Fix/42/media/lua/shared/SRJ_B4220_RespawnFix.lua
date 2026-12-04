require "SRJ_B4220_LedgerFix"
local SRJ = require "Skill Recovery Journal Main"

if not SRJ or not SRJ.modDataHandler then
    print("SRJ B42.20 Fix ERROR: Skill Recovery Journal did not initialize")
    return
end

local handler = SRJ.modDataHandler
local PATCH_VERSION = 1
local PATCH_KEY = "SRJB4220FixVersion"
local MODERN_KEY = "SRJB4220ReadXPVersion"

-- These values describe the current life. Build 42.20 can retain them when a
-- local player respawns, which makes SRJ think the new character already read
-- every XP point that the previous character transcribed.
local LIFE_BOUND_KEYS = {
    "recoveryJournalXpLog",
    "readXP",
    "readXPDisplay",
    "SRJLifeStamp",
    "readFlatXP",
    "flatXP",
    "deductedXP",
    "SRJSkillsInit",
    "SRJTraitSkillsInit",
    "SRJStartingXP",
    "SRJPassiveLevelsCaptured",
}

local function clearTable(data, keepPatchMarker)
    if type(data) ~= "table" then return end

    for key in pairs(data) do
        if not keepPatchMarker or key ~= PATCH_KEY then
            data[key] = nil
        end
    end
end

local function getPlayerSRJData(player)
    if not player or not player.getModData then return nil end

    local root = player:getModData()
    if not root then return nil end

    root.SRJ = root.SRJ or {}
    return root.SRJ
end

local function resetPlayerLifeState(player, reason)
    local playerData = getPlayerSRJData(player)
    if not playerData then return false end

    for _, key in ipairs(LIFE_BOUND_KEYS) do
        playerData[key] = nil
    end
    playerData[PATCH_KEY] = PATCH_VERSION
    playerData[MODERN_KEY] = 1

    print("SRJ B42.20 Fix: reset life-bound state (" .. tostring(reason) .. ")")
    return true
end

local function migratePlayerOnce(player, playerIndex)
    local playerData = getPlayerSRJData(player)
    if not playerData then return false end
    if playerData[PATCH_KEY] == PATCH_VERSION then
        -- Upgrading 1.0 must not erase legitimate deductions/starting levels again.
        if playerData[MODERN_KEY] ~= 1 then
            playerData.readXP = nil
            playerData.readXPDisplay = nil
            playerData.SRJLifeStamp = nil
            playerData[MODERN_KEY] = 1
            return true
        end
        return false
    end

    -- Existing saves may already contain the copied ledger. Reset it exactly
    -- once when this patch is first installed, then rebuild starting levels.
    resetPlayerLifeState(player, "one-time migration")
    if handler.initStartingXP then
        handler.initStartingXP(playerIndex or 0, player)
    end
    return true
end

local function resetServerLedger(player, reason)
    if not isServer() or not player then return end
    if not handler.getLedgerKey or not handler.getServerReadXP then return end

    local ledgerKey = handler.getLedgerKey(player)
    local ledger = handler.getServerReadXP(ledgerKey)
    clearTable(ledger, false)
    ledger.kills = {}
    ledger.lifeAge = 0
    ledger[PATCH_KEY] = PATCH_VERSION

    if handler.saveServerLedger then
        handler.saveServerLedger(player)
    end
    print("SRJ B42.20 Fix: reset server ledger (" .. tostring(reason) .. ")")
end

local function onCreatePlayer(playerIndex, player)
    player = player or getSpecificPlayer(playerIndex)
    migratePlayerOnce(player, playerIndex)
end

local function onPlayerDeath(player)
    resetPlayerLifeState(player, "player death")
    resetServerLedger(player, "player death")
    if SRJ.ledger and SRJ.ledger.clearLegacyReadXPOnDeath then
        SRJ.ledger.clearLegacyReadXPOnDeath(player)
    end
end

Events.OnCreatePlayer.Add(onCreatePlayer)
Events.OnPlayerDeath.Add(onPlayerDeath)
if Events.OnCharacterDeath then
    Events.OnCharacterDeath.Add(function(character)
        if instanceof(character, "IsoPlayer") then onPlayerDeath(character) end
    end)
end

-- Guard against unusual load orders and hot-reloads where OnCreatePlayer has
-- already fired before this add-on is initialized.
local originalGetReadXP = handler.getReadXP
if originalGetReadXP then
handler.getReadXP = function(player)
    migratePlayerOnce(player, player and player.getPlayerNum and player:getPlayerNum() or 0)
    return originalGetReadXP(player)
end
end

local originalGetReadFlatXP = handler.getReadFlatXP
if originalGetReadFlatXP then
handler.getReadFlatXP = function(player)
    migratePlayerOnce(player, player and player.getPlayerNum and player:getPlayerNum() or 0)
    return originalGetReadFlatXP(player)
end
end

-- The upstream server ledger migration relies only on character age. Add an
-- explicit one-time marker so already-stuck multiplayer accounts recover too.
local originalReconcileLedgerAge = handler.reconcileLedgerAge
if originalReconcileLedgerAge then
handler.reconcileLedgerAge = function(player, ledger)
    if ledger and ledger[PATCH_KEY] ~= PATCH_VERSION then
        clearTable(ledger, false)
        ledger.kills = {}
        ledger.lifeAge = player and player:getHoursSurvived() or 0
        ledger[PATCH_KEY] = PATCH_VERSION
        print("SRJ B42.20 Fix: migrated server ledger")
    end

    originalReconcileLedgerAge(player, ledger)
    if ledger then
        ledger[PATCH_KEY] = PATCH_VERSION
    end
end
end

print("SRJ B42.20 Fix: respawn support loaded (1.1.0)")

local serverMode = false
local currentPlayer = nil

local function event()
    local value = { handlers = {} }
    value.Add = function(callback)
        table.insert(value.handlers, callback)
    end
    return value
end

Events = {
    OnCreatePlayer = event(),
    OnPlayerDeath = event(),
}

function isServer()
    return serverMode
end

function getSpecificPlayer(_)
    return currentPlayer
end

local serverLedgers = {}
local initCalls = 0
local saveCalls = 0

local handler = {}

function handler.getPlayerModData(player)
    local root = player:getModData()
    root.SRJ = root.SRJ or {}
    return root.SRJ
end

function handler.initStartingXP(_, player)
    initCalls = initCalls + 1
    local data = handler.getPlayerModData(player)
    data.SRJSkillsInit = { Fitness = 1 }
end

function handler.getReadXP(player)
    local data = handler.getPlayerModData(player)
    data.recoveryJournalXpLog = data.recoveryJournalXpLog or {}
    data.recoveryJournalXpLog.kills = data.recoveryJournalXpLog.kills or {}
    return data.recoveryJournalXpLog
end

function handler.getReadFlatXP(player)
    local data = handler.getPlayerModData(player)
    data.readFlatXP = data.readFlatXP or {}
    return data.readFlatXP
end

function handler.getLedgerKey(player)
    return player.username or "sp"
end

function handler.getServerReadXP(key)
    serverLedgers[key] = serverLedgers[key] or { kills = {} }
    return serverLedgers[key]
end

function handler.saveServerLedger(_)
    saveCalls = saveCalls + 1
end

function handler.reconcileLedgerAge(player, ledger)
    ledger.lifeAge = math.max(player:getHoursSurvived(), ledger.lifeAge or 0)
end

local SRJ = { modDataHandler = handler }
local luaRequire = require
function require(name)
    if name == "SRJ_B4220_LedgerFix" then return true end
    if name == "Skill Recovery Journal Main" then
        return SRJ
    end
    return luaRequire(name)
end

local function player(data, username)
    local value = {
        modData = { SRJ = data or {} },
        username = username,
        hours = 0,
    }

    function value:getModData() return self.modData end
    function value:getPlayerNum() return 0 end
    function value:getHoursSurvived() return self.hours end
    return value
end

local patchPath = arg[1] or
    "SkillRecoveryJournalB4220Fix/Contents/mods/SkillRecoveryJournalB4220Fix/42/media/lua/shared/SRJ_B4220_RespawnFix.lua"
dofile(patchPath)

assert(#Events.OnCreatePlayer.handlers == 1, "OnCreatePlayer hook missing")
assert(#Events.OnPlayerDeath.handlers == 1, "OnPlayerDeath hook missing")

-- An already-affected save is repaired once, without touching unrelated data.
local affected = player({
    recoveryJournalXpLog = { Axe = 1200, kills = { Zombie = 3 } },
    readFlatXP = { Axe = 20 },
    flatXP = { Axe = 20 },
    deductedXP = { Cooking = 50 },
    SRJSkillsInit = { Axe = 2 },
    unrelated = "keep",
})
currentPlayer = affected
Events.OnCreatePlayer.handlers[1](0, affected)

local affectedData = affected:getModData().SRJ
assert(affectedData.recoveryJournalXpLog == nil, "stale read ledger survived migration")
assert(affectedData.readFlatXP == nil, "stale flat read ledger survived migration")
assert(affectedData.flatXP == nil, "stale flat XP survived migration")
assert(affectedData.deductedXP == nil, "stale TV/VHS deduction survived migration")
assert(affectedData.SRJSkillsInit.Fitness == 1, "starting XP was not rebuilt")
assert(affectedData.unrelated == "keep", "unrelated SRJ data was removed")
assert(affectedData.SRJB4220FixVersion == 1, "migration marker missing")
assert(initCalls == 1, "starting XP migration should run exactly once")

-- Loading the same living character again must not reset legitimate read state.
affectedData.recoveryJournalXpLog = { Axe = 900, kills = {} }
Events.OnCreatePlayer.handlers[1](0, affected)
assert(affectedData.recoveryJournalXpLog.Axe == 900, "ordinary reload cleared the ledger")
assert(initCalls == 1, "ordinary reload reran migration")

-- Death clears every value that belongs only to the old life.
affectedData.readFlatXP = { Axe = 10 }
affectedData.readXP = { Axe = 800, flat = { Axe = 10 }, kills = {} }
affectedData.flatXP = { Axe = 10 }
affectedData.deductedXP = { Cooking = 10 }
Events.OnPlayerDeath.handlers[1](affected)
assert(affectedData.recoveryJournalXpLog == nil, "death did not clear read XP")
assert(affectedData.readXP == nil, "death did not clear modern read XP")
assert(affectedData.readFlatXP == nil, "death did not clear read flat XP")
assert(affectedData.flatXP == nil, "death did not clear flat XP")
assert(affectedData.deductedXP == nil, "death did not clear deductions")
assert(affectedData.SRJSkillsInit == nil, "death did not clear starting levels")
assert(affectedData.SRJB4220FixVersion == 1, "death lost the patch marker")

-- The wrapped getter covers a hot-load where OnCreatePlayer already fired.
local hotLoaded = player({ recoveryJournalXpLog = { Cooking = 500, kills = {} } })
local hotLedger = handler.getReadXP(hotLoaded)
assert(hotLedger.Cooking == nil, "getter fallback did not migrate stale data")
assert(hotLedger.kills ~= nil, "upstream read-XP initializer was not preserved")

-- Multiplayer death and first-use migration clear the account ledger too.
serverMode = true
local online = player({ SRJB4220FixVersion = 1 }, "tester")
serverLedgers.tester = { Axe = 1500, ["flat|Axe"] = 30, kills = { Zombie = 5 }, lifeAge = 8 }
Events.OnPlayerDeath.handlers[1](online)
assert(serverLedgers.tester.Axe == nil, "server XP ledger survived death")
assert(serverLedgers.tester["flat|Axe"] == nil, "server flat-XP ledger survived death")
assert(serverLedgers.tester.lifeAge == 0, "server age was not reset")
assert(serverLedgers.tester.SRJB4220FixVersion == 1, "server marker missing")
assert(saveCalls == 1, "server ledger was not saved")

local legacyLedger = { Axe = 700, kills = { Zombie = 1 }, lifeAge = 4 }
online.hours = 1
handler.reconcileLedgerAge(online, legacyLedger)
assert(legacyLedger.Axe == nil, "legacy server ledger was not migrated")
assert(legacyLedger.SRJB4220FixVersion == 1, "legacy server marker missing")
assert(legacyLedger.lifeAge == 1, "legacy server age was not rebuilt")

print("PASS: SRJ Build 42.20 respawn fix lifecycle tests")

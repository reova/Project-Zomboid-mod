-- Patch the existing public ledger table so upstream event/UI references stay valid.
local SRJ = require 'Skill Recovery Journal Main'
if not SRJ or not SRJ.ledger or not SRJ.modDataHandler then return end
local ledger, handler = SRJ.ledger, SRJ.modDataHandler
if ledger.SRJB4220StorageVersion then return end
local JSON = require 'SRJ_B4220_Json'
local Storage = require 'SRJ_B4220_Storage'
handler.jsonEncode, handler.jsonDecode = JSON.encode, JSON.decode
local store
local function storage()
    if isClient() then error('SRJ Fix: client cannot access authoritative files') end
    if not store then store = Storage.new() end
    return store
end
local function account(player)
    local value = player:getUsername()
    return value and value ~= '' and value or 'sp'
end
local function route(player)
    return (isServer() or isClient()) and account(player) or 'SinglePlayer'
end
local function clone(value)
    if type(value) ~= 'table' then return value end
    local result = {}
    for k, v in pairs(value) do result[k] = clone(v) end
    return result
end
local recordTables = {'identity', 'gainedXP', 'flatGainedXP', 'learnedRecipes', 'kills', 'pModData', 'lastInteracted', 'usedXP'}
local function normalize(record)
    for _, key in ipairs(recordTables) do
        if record[key] == nil then record[key] = {} end
        if type(record[key]) ~= 'table' then error('SRJ Fix: invalid journal field ' .. key) end
    end
    record.usedXP.flat = record.usedXP.flat or {}
    return record
end
local function mergeMaximum(destination, source)
    for key, value in pairs(source) do
        if type(value) == 'number' then
            destination[key] = math.max(type(destination[key]) == 'number' and destination[key] or 0, value)
        elseif (key == 'flat' or key == 'kills') and type(value) == 'table' then
            destination[key] = destination[key] or {}
            mergeMaximum(destination[key], value)
        end
    end
end

function ledger.migrateReadXPIfNeeded(player)
    if isClient() then return end
    local key = route(player)
    local data = storage().load(key)
    if type(data.readXP) ~= 'table' then return end
    local md = handler.getPlayerModData(player)
    local merged = clone(handler.getReadXP(player))
    for _, oldLife in pairs(data.readXP) do
        if type(oldLife) == 'table' then mergeMaximum(merged, oldLife) end
    end
    -- Preserve the on-disk migration block if saving fails.
    local previous = data.readXP
    data.readXP = nil
    local ok, reason = pcall(storage().save, key)
    if not ok then data.readXP = previous error(reason) end
    md.readXP, md.SRJLifeStamp = merged, nil
end

function ledger.clearLegacyReadXPOnDeath(player)
    if isClient() then return end
    local key = route(player)
    local data = storage().load(key)
    if data.readXP ~= nil then
        local old = data.readXP
        data.readXP = nil
        local ok, reason = pcall(storage().save, key)
        if not ok then data.readXP = old error(reason) end
    end
end

function ledger.getReadXP(player)
    if isClient() then return nil end
    ledger.migrateReadXPIfNeeded(player)
    return handler.getReadXP(player)
end
function ledger.getReadXPAny(player)
    return isClient() and handler.getReadXP(player) or ledger.getReadXP(player)
end

function ledger.getJournalRecord(item, player)
    local root = item:getModData()
    root.SRJ = root.SRJ or {}
    local itemData = root.SRJ
    if isClient() then return normalize(clone(itemData.display or {})) end
    local key = itemData.routingKey or route(player)
    local records = storage().load(key).journals
    if itemData.ledgerID then
        local record = records[itemData.ledgerID]
        if not record then
            error('SRJ Fix: journal record missing; original ledger preserved for recovery: ' .. tostring(itemData.ledgerID))
        end
        itemData.routingKey = key
        return normalize(record)
    end
    local id
    repeat
        id = key .. '-' .. tostring(getTimestampMs()) .. '-' .. tostring(ZombRand(1, 2147483647))
    until not records[id]
    local migrated = itemData.gainedXP or itemData.author or itemData.ID
    local record = normalize({})
    local transferred = {'author', 'gainedXP', 'flatGainedXP', 'learnedRecipes', 'kills', 'pModData', 'renamedJournal'}
    if migrated then
        for _, field in ipairs(transferred) do
            if itemData[field] ~= nil then record[field] = clone(itemData[field]) end
        end
        record.identity = clone(itemData.ID or {})
        normalize(record)
    end
    local recovered
    if migrated then recovered = ledger.getReadXP(player) end
    records[id] = record
    local ok, reason = pcall(storage().save, key)
    if not ok then records[id] = nil error(reason) end
    -- Link the item only after its authoritative record has been verified on disk.
    itemData.ledgerID, itemData.routingKey, itemData.owner = id, key, account(player)
    if migrated then
        recovered.flat = recovered.flat or {}
        mergeMaximum(recovered, record.gainedXP)
        mergeMaximum(recovered.flat, record.flatGainedXP)
        for _, field in ipairs(transferred) do itemData[field] = nil end
        itemData.ID, itemData.recoveryJournalXpLog = nil, nil
    end
    return record
end

function ledger.saveAll()
    if not isClient() and store then store.saveAll() end
end
function ledger.save(player)
    -- A reader can interact with another account's journal. Persist every changed route.
    ledger.saveAll()
end

-- Keep upstream display, interaction, permission and XP calculations. Their calls
-- to this same ledger table now use the safe store.
local function adminCopy(username, id)
    if isClient() then return nil end
    local data = storage().load(username)
    return clone(id and data.journals[id] or data)
end
function ledger.adminGetFullLedger(username) return adminCopy(username) end
function ledger.adminGetJournalRecord(username, id)
    if isClient() then return nil end
    return clone(storage().load(username).journals[id])
end
function ledger.adminLedgerExists(username)
    return not isClient() and storage().exists(username)
end
function ledger.adminSaveJournalRecord(username, id, record)
    if isClient() then return false, 'not_authoritative' end
    if type(id) ~= 'string' or type(record) ~= 'table' then return false, 'bad_args' end
    if not storage().exists(username) then return false, 'no_existing_ledger' end
    local data = storage().load(username)
    if not data.journals[id] then return false, 'no_existing_record' end
    local old = data.journals[id]
    data.journals[id] = normalize(clone(record))
    local ok, reason = pcall(storage().save, username)
    if not ok then data.journals[id] = old return false, tostring(reason) end
    return true
end
function ledger.adminDeleteJournalRecord(username, id)
    if isClient() or type(id) ~= 'string' then return false end
    local data = storage().load(username)
    local old = data.journals[id]
    if not old then return false end
    data.journals[id] = nil
    local ok = pcall(storage().save, username)
    if not ok then data.journals[id] = old end
    return ok
end

ledger.SRJB4220StorageVersion = 1
print('SRJ B42.20 Fix: Unicode ledger storage installed (1.1.0)')

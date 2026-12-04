local production = '../Contents/mods/SkillRecoveryJournalB4220Fix/42/media/lua/shared/'
local audit = '../../reports/srj-unicode-audit-2026-09-03/'
local upstream = audit .. 'upstream/Contents/mods/Skill Recovery Journal/42.20.1/media/lua/shared/'
local JSON = loadModule(production .. 'SRJ_B4220_Json.lua')
local checks = 0
local function check(value, description)
    assert(value, description)
    checks = checks + 1
    print('PASS', description)
end
local function fails(fn, description) check(not pcall(fn), description) end
local function count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
local disk, writes, failPath, silentPath, readFailure, readerClosed, byteReads
local server, client, stamp = true, false, 10000
local main, modules
function isClient() return client end
function isServer() return server end
function getDebug() return false end
function getFileSeparator() return '/' end
function getCurrentSaveName() return '/fixture/Multiplayer/test' end
function getTimestampMs() stamp = stamp + 1 return stamp end
function ZombRand() return 42 end
function syncItemModData() end
function getFileWriter(path, create, append)
    if path == failPath then return nil end
    local value = append and disk[path] or ''
    writes[path] = (writes[path] or 0) + 1
    return {
        write=function(self, text) value = value .. text end,
        close=function() disk[path] = path == silentPath and '{broken' or value end,
    }
end
function getFileReader(path)
    if not disk[path] then return nil end
    local text, pos = disk[path], 1
    return {
        readLine=function()
            if path == readFailure then error('simulated read failure') end
            if pos > #text then return nil end
            local last = text:find('\n', pos, true)
            local value = text:sub(pos, last and last-1 or #text)
            pos = last and last+1 or #text+1
            return value:gsub('\r$', '')
        end,
        close=function() readerClosed = readerClosed + 1 end,
    }
end
function getFileInput(path)
    if not disk[path] then return nil end
    local bytes, pos = utf8Bytes(disk[path]), 0
    return {read=function() byteReads=byteReads+1 pos=pos+1 return bytes[pos] or -1 end, close=function() end}
end
function require(name)
    if name == 'Skill Recovery Journal Main' then return main end
    if name == 'Skill Recovery Journal ModData' then return main.modDataHandler end
    if modules[name] then return modules[name] end
    local result = loadModule(production .. name .. '.lua')
    modules[name] = result or true
    return result
end
local function boot(version, preserve, unpatched)
    if not preserve then disk, writes = {}, {} end
    failPath, silentPath, readFailure, readerClosed, byteReads = nil, nil, nil, 0, 0
    modules = {SRJ_B4220_Json=JSON}
    main = {modDataHandler=loadModule((version == 'old' and audit .. 'before-sept01/' or upstream) .. 'Skill Recovery Journal ModData.lua')}
    main.ledger = loadModule((version == 'old' and audit .. 'before-sept01/' or upstream) .. 'Skill Recovery Journal Ledger.lua')
    local original = {ledger=main.ledger, sync=main.ledger.syncDisplay, touch=main.ledger.touchInteraction, canRead=main.ledger.canRead}
    if not unpatched then require('SRJ_B4220_LedgerFix') end
    return main, original
end
local function player(name)
    local md = {}
    return {getUsername=function() return name end, getModData=function() return md end,
        getHoursSurvived=function() return 2 end, getPlayerNum=function() return 0 end,
        getX=function() return 5 end, getY=function() return 6 end, getZ=function() return 0 end}
end
local function item()
    local md = {}
    return {getModData=function() return md end, getID=function() return 10 end}
end
local prefix = 'SkillRecoveryJournal/Multiplayer/test/'

for _, text in ipairs({'Alice', U.chinese, U.cyrillic, U.accent, U.accentNext, U.emoji, 'a"b\\c\n\r\t' .. string.char(0,8,12,31)}) do
    check(JSON.decode(JSON.encode(text)) == text, 'native Unicode/control round trip: ' .. toUnicodeUnits(text))
    check(not JSON.encode(text):find('[\128-\255]'), 'encoded JSON uses ASCII')
end
check(JSON.decode('"\\ud83d\\ude00"') == U.emoji, 'surrogate pair decoded as native emoji')
check(JSON.decode('"' .. U.chinese .. '"') == U.chinese, 'raw UTF-8 reader text accepted')
check(JSON.decode('{"n":-1.25e+3,"yes":true,"a":[1,2]}').n == -1250, 'nested JSON values/numbers')
for _, text in ipairs({'{"x":1}junk','{"x":1,}','{"x":1,"x":2}','"\\uQQQQ"','[01]','[1e]','"a' .. string.char(1) .. 'b"'}) do
    fails(function() JSON.decode(text) end, 'reject invalid JSON: ' .. text)
end
local cycle={} cycle.self=cycle
fails(function() JSON.encode(cycle) end, 'reject cycles')
fails(function() JSON.encode(math.huge) end, 'reject non-finite XP')

for _, version in ipairs({'old','new'}) do
    for _, name in ipairs({'Alice', U.chinese, U.cyrillic, U.accentNext, U.emoji}) do
        local srj, original = boot(version)
        local p, journal = player(name), item()
        local record = srj.ledger.getJournalRecord(journal, p)
        record.author, record.gainedXP.Woodwork = U.chinese, 100
        record.flatGainedXP.Cooking = 2.5
        record.learnedRecipes[U.chinese] = true
        record.identity.username = name
        record.usedXP.Woodwork = 10
        srj.ledger.save(p)
        check(srj.ledger == original.ledger and srj.ledger.syncDisplay == original.sync and srj.ledger.touchInteraction == original.touch and srj.ledger.canRead == original.canRead, 'preserve upstream gameplay/table references: ' .. version)
        local path = prefix .. name .. '.json'
        local before = disk[path]
        for reload = 1, 4 do
            srj = boot(version, true)
            record = srj.ledger.getJournalRecord(journal, p)
            check(record.gainedXP.Woodwork == 100 and record.author == U.chinese and record.identity.username == name and record.learnedRecipes[U.chinese] and record.usedXP.Woodwork == 10, 'reload retains XP/identity/recipes/used XP: ' .. version .. '/' .. name .. '/' .. reload)
            srj.ledger.save(p)
            check(disk[path] == before and byteReads == 0, 'stable bytes and no byte-input loop')
        end
        srj.ledger.syncDisplay(journal,p)
        check(journal:getModData().SRJ.display.gainedXP.Woodwork == 100, 'upstream display sees patched storage')
    end
end

-- Migrate existing raw Unicode txt; retain it and ignore it once JSON exists.
local srj = boot('old', false, true)
local p, journal = player(U.chinese), item()
srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork = 300
srj.ledger.saveAll()
local txt = prefix .. U.chinese .. '.txt'
local originalText = disk[txt]
srj = boot('new', true)
check(srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork == 300, 'legacy raw Chinese ledger retains record')
srj.ledger.saveAll()
check(disk[txt] == originalText, 'legacy txt retained unchanged')
disk[txt] = '{"journals":{},"migrated":true}'
srj = boot('new',true)
check(srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork == 300, 'empty txt migration marker cannot shadow JSON')

-- A failed file migration must retain the only original txt.
srj=boot('old',false,true)
p,journal=player('Alice'),item()
srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork=250
srj.ledger.saveAll()
local legacyCopy=disk[prefix .. 'Alice.txt']
srj=boot('new',true)
srj.ledger.getJournalRecord(journal,p)
failPath=prefix .. 'Alice.json'
fails(function() srj.ledger.saveAll() end,'failed JSON migration reports error')
check(disk[prefix .. 'Alice.txt']==legacyCopy and disk[prefix .. 'Alice.json']==nil,'failed JSON migration retains original txt')
failPath=nil
srj.ledger.saveAll()
check(JSON.decode(disk[prefix .. 'Alice.json']).journals[journal:getModData().SRJ.ledgerID].gainedXP.Woodwork==250,'file migration retries with XP intact')

-- Migrating a legacy item must persist before removing its original data.
srj = boot('new')
p, journal = player('Alice'), item()
journal:getModData().SRJ = {author=U.chinese, ID={username='Alice'}, gainedXP={Woodwork=400}, learnedRecipes={Recipe=true}}
failPath = prefix .. 'Alice.json'
fails(function() srj.ledger.getJournalRecord(journal,p) end, 'failed item migration raises an error')
check(journal:getModData().SRJ.gainedXP.Woodwork == 400 and journal:getModData().SRJ.ledgerID == nil, 'failed item migration leaves item data intact')
failPath = nil
check(srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork == 400, 'item migration retries successfully')
check(journal:getModData().SRJ.gainedXP == nil and p:getModData().SRJ.readXP.Woodwork == 400, 'successful item migration preserves upstream already-read protection')

-- Failed primary writes retain both a verified prior backup and a pending new copy.
local path = prefix .. 'Alice.json'
local previous = disk[path]
srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork = 500
silentPath = path
fails(function() srj.ledger.saveAll() end, 'silent primary truncation detected')
check(disk[prefix .. 'Alice.srjfix-backup'] == previous, 'verified previous content preserved in backup')
check(JSON.decode(disk[prefix .. 'Alice.srjfix-pending']).journals[journal:getModData().SRJ.ledgerID].gainedXP.Woodwork == 500, 'pending copy preserves newest XP')

srj = boot('new')
disk[path] = '{broken'
fails(function() srj.ledger.getJournalRecord(item(),player('Alice')) end, 'corrupt JSON blocks journal access')
check(disk[path] == '{broken' and count(writes)==0, 'corrupt JSON never replaced with empty state')
disk[path] = string.rep('x',8*1024*1024+1)
fails(function() srj.ledger.getJournalRecord(item(),player('Alice')) end, 'oversized ledger rejected before parsing')
check(readerClosed == 2, 'readers close after parse rejection and oversize failure')
disk[path] = '{}'
readFailure = path
fails(function() srj.ledger.getJournalRecord(item(),player('Alice')) end, 'read exception propagated')
check(readerClosed == 3, 'reader closes on read exception')

-- Missing historic IDs must not silently create an empty replacement record.
srj=boot('new')
disk[path]='{"journals":{"unrelated":{"gainedXP":{"Axe":9}}}}'
journal=item()
journal:getModData().SRJ={ledgerID='missing',routingKey='Alice'}
fails(function() srj.ledger.getJournalRecord(journal,player('Alice')) end,'missing historic record is reported')
check(count(writes)==0,'missing record does not overwrite ledger')

-- Reading another account's journal must save the owner route.
srj = boot('new')
p, journal = player('Alice'), item()
srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork=20
local other=player('Bob')
srj.ledger.getJournalRecord(journal,other).usedXP.Woodwork=10
srj.ledger.save(other)
check(JSON.decode(disk[path]).journals[journal:getModData().SRJ.ledgerID].usedXP.Woodwork==10, 'cross-account interaction persists owner journal')
local copy=srj.ledger.adminGetFullLedger('Alice')
copy.journals[journal:getModData().SRJ.ledgerID].gainedXP.Woodwork=99
check(srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork==20, 'admin returns detached copy')
check(srj.ledger.adminSaveJournalRecord('Alice',journal:getModData().SRJ.ledgerID,copy.journals[journal:getModData().SRJ.ledgerID]), 'admin edit works')
check(not srj.ledger.adminSaveJournalRecord('Alice','unknown',{}), 'admin cannot invent records')
check(srj.ledger.adminDeleteJournalRecord('Alice',journal:getModData().SRJ.ledgerID), 'admin delete persists')

-- Client paths perform no file access; original UI functions remain available.
srj=boot('new')
client=true
journal=item()
journal:getModData().SRJ={display={gainedXP={Woodwork=90}}}
check(srj.ledger.getJournalRecord(journal,player('Alice')).gainedXP.Woodwork==90, 'client uses display mirror')
srj.ledger.saveAll()
check(count(writes)==0, 'client never writes authoritative files')
client=false

-- Single-player routing remains independent of character names.
srj=boot('new')
server=false
p,journal=player(U.chinese),item()
srj.ledger.getJournalRecord(journal,p).gainedXP.Woodwork=88
srj.ledger.saveAll()
check(disk[prefix .. 'SinglePlayer.json']~=nil, 'single-player keeps shared route')
srj=boot('new',true)
check(srj.ledger.getJournalRecord(journal,player('new life')).gainedXP.Woodwork==88, 'single-player new character retains journal record')
server=true

-- Modern lifecycle and upgrading an already-installed v1 marker.
srj=boot('new')
local death, create, characterDeath
function instanceof(value, class) return class=='IsoPlayer' and value.getUsername~=nil end
Events={OnCreatePlayer={Add=function(fn) create=fn end},OnPlayerDeath={Add=function(fn) death=fn end},OnCharacterDeath={Add=function(fn) characterDeath=fn end}}
loadModule(production .. 'SRJ_B4220_RespawnFix.lua')
p=player('Alice')
p:getModData().SRJ={SRJB4220FixVersion=1,readXP={Woodwork=100},deductedXP={Cooking=50},SRJSkillsInit={Axe=2}}
create(0,p)
check(p:getModData().SRJ.readXP==nil and p:getModData().SRJ.deductedXP.Cooking==50 and p:getModData().SRJ.SRJSkillsInit.Axe==2,'upgrade only resets newly supported read-XP fields')
p:getModData().SRJ.readXP={Woodwork=12}
create(0,p)
check(p:getModData().SRJ.readXP.Woodwork==12,'ordinary reload does not reset modern XP')
death(p)
check(p:getModData().SRJ.readXP==nil,'death resets modern readXP')
p:getModData().SRJ.readXP={Woodwork=15}
characterDeath(p)
check(p:getModData().SRJ.readXP==nil,'server character-death event resets modern readXP')
characterDeath({})
check(true,'non-player character death ignored')
check(srj.modDataHandler.getReadFlatXP==nil and srj.modDataHandler.reconcileLedgerAge==nil,'do not invent removed upstream functions')

-- Run existing legacy lifecycle regression unchanged apart from added integration stub.
arg={production .. 'SRJ_B4220_RespawnFix.lua'}
function dofile(path) return loadModule(path) end
loadModule('test_respawn_fix.lua')
print('ALL_FIX_CHECKS_PASSED',checks)

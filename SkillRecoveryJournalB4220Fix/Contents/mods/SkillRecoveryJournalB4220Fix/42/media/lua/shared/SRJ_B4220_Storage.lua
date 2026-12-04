-- Independent persistence adapter for the SRJ ledger format. No global IO hooks.
local JSON = require 'SRJ_B4220_Json'
local Storage = {}
local LIMIT = 8 * 1024 * 1024

function Storage.read(path)
    local reader
    local ok, value = pcall(function()
        reader = getFileReader(path, false)
        if not reader then return nil end
        local lines, size = {}, 0
        while true do
            local line = reader:readLine()
            if line == nil then break end
            size = size + #line + 1
            if size > LIMIT then error('ledger exceeds 8M characters; preserve and repair offline') end
            lines[#lines + 1] = line
        end
        return table.concat(lines, '\n')
    end)
    if reader then
        local closed, reason = pcall(function() reader:close() end)
        if not closed then error('SRJ Fix: close failed: ' .. tostring(reason)) end
    end
    if not ok then error('SRJ Fix: read failed for ' .. path .. ': ' .. tostring(value)) end
    return value
end

local function writeVerified(path, text)
    local writer
    local ok, reason = pcall(function()
        writer = getFileWriter(path, true, false)
        if not writer then error('cannot open writer') end
        writer:write(text)
    end)
    if writer then
        local closed, failure = pcall(function() writer:close() end)
        if not closed then ok, reason = false, failure end
    end
    if not ok then error('SRJ Fix: write failed for ' .. path .. ': ' .. tostring(reason)) end
    if Storage.read(path) ~= text then error('SRJ Fix: write verification failed for ' .. path) end
end

local function filename(username)
    local name = tostring(username or ''):gsub('%.%.', ''):gsub('[<>:"/\\|%?%*%c]', '_'):gsub('[%s%.]+$', '')
    if name == '' then name = '_unclaimed' end
    local upper = name:upper()
    if upper == 'CON' or upper == 'PRN' or upper == 'AUX' or upper == 'NUL' or upper:match('^COM[1-9]$') or upper:match('^LPT[1-9]$') then
        name = '_' .. name
    end
    return name:sub(1, 100)
end

function Storage.new()
    local cache, paths = {}, {}
    local separator = getFileSeparator()
    local parts = {}
    for part in (getCurrentSaveName() or ''):gsub('\\', '/'):gmatch('[^/]+') do parts[#parts + 1] = part end
    if #parts < 2 then error('SRJ Fix: save identity unavailable; refusing unscoped ledger IO') end
    local directory = 'SkillRecoveryJournal' .. separator .. parts[#parts - 1] .. separator .. parts[#parts] .. separator
    local api = {}
    local function base(key)
        local path = directory .. filename(key)
        if paths[path] and paths[path] ~= key then error('SRJ Fix: colliding account filenames') end
        paths[path] = key
        return path
    end
    local function parse(raw, path)
        local ok, value = pcall(JSON.decode, raw)
        if not ok or type(value) ~= 'table' or type(value.journals) ~= 'table' then
            error('SRJ Fix: invalid ledger preserved: ' .. path)
        end
        if value.migrated == true then return nil end
        for id, record in pairs(value.journals) do
            if type(id) ~= 'string' or type(record) ~= 'table' then error('SRJ Fix: invalid journal record preserved: ' .. path) end
        end
        return value
    end
    function api.load(key)
        if cache[key] then return cache[key].data end
        local stem = base(key)
        local raw = Storage.read(stem .. '.json')
        local data, original
        if raw ~= nil then
            data = parse(raw, stem .. '.json')
            original = raw
        else
            raw = Storage.read(stem .. '.txt')
            if raw ~= nil then data = parse(raw, stem .. '.txt') end
        end
        -- A migrated marker alone cannot recover deleted data. It is never a source to save.
        cache[key] = {data = data or {journals = {}}, original = original, exists = data ~= nil, legacy = raw ~= nil and original == nil}
        return cache[key].data
    end
    function api.exists(key) api.load(key) return cache[key].exists end
    function api.save(key)
        local entry = cache[key]
        if not entry then return end
        local stem = base(key)
        local text = JSON.encode(entry.data)
        if #text > LIMIT then error('SRJ Fix: encoded ledger too large') end
        if text == entry.original then return end
        -- Reject external changes instead of overwriting a file we did not load.
        local current = Storage.read(stem .. '.json')
        if current ~= entry.original then error('SRJ Fix: ledger changed on disk; reload before saving') end
        writeVerified(stem .. '.srjfix-pending', text)
        if current ~= nil then writeVerified(stem .. '.srjfix-backup', current) end
        writeVerified(stem .. '.json', text)
        entry.original, entry.exists, entry.legacy = text, true, false
        -- The .txt is deliberately retained byte-for-byte; the .json wins next load.
    end
    function api.saveAll()
        local errors = {}
        for key in pairs(cache) do
            local ok, reason = pcall(api.save, key)
            if not ok then errors[#errors + 1] = tostring(reason) end
        end
        if #errors > 0 then error(table.concat(errors, '\n')) end
    end
    return api
end

return Storage

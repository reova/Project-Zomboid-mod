-- Pure import engine. All persistent access is supplied by the bootstrap.
-- ASCII source is intentional: B42 Kahlua treats source literals differently
-- from UTF-8 file input. Catalog strings use UTF-16 code-unit hex instead.
local Engine = {}
Engine.STATE = "CNModPresets/state.cfg"
Engine.GUARD = "CNModPresets/initialized.txt"
Engine.FOLDERS = "ModFolders.cfg"
local GUARD_TEXT = "CNModPresets-state-v1\n"

local function check(value, message)
    if not value then error("CNModPresets: " .. message) end
    return value
end

local function keys(value)
    local result = {}
    for key in pairs(value) do result[#result + 1] = key end
    table.sort(result)
    return result
end

function Engine.encode(value)
    local result = {}
    value:gsub(".", function(c)
        result[#result + 1] = string.format("%X", string.byte(c))
    end)
    return table.concat(result, ",")
end

function Engine.decode(value)
    check(type(value) == "string" and value ~= "", "empty encoded string")
    check(not value:find("[^%x,]") and not value:find(",,")
        and value:sub(1, 1) ~= "," and value:sub(-1) ~= ",", "invalid hex string")
    local result = {}
    for token in value:gmatch("[^,]+") do
        local code = tonumber(token, 16)
        check(#token <= 4 and code and code > 0 and code <= 65535, "invalid code unit")
        result[#result + 1] = string.char(code)
    end
    return table.concat(result)
end

function Engine.safeId(id)
    if type(id) ~= "string" or id == "" or id:find('[%c<>:"|?*]')
        or id:sub(1, 1) == "/" or id:sub(1, 1) == "\\" then return false end
    local path = id:gsub("\\", "/")
    if path:find("//") or path:sub(-1) == "/" then return false end
    for part in path:gmatch("[^/]+") do
        if part == "." or part == ".." or part:find("[. ]$") then return false end
        local stem = part:match("^[^.]+"):upper()
        if stem == "CON" or stem == "PRN" or stem == "AUX" or stem == "NUL"
            or stem:match("^COM[1-9]$") or stem:match("^LPT[1-9]$") then return false end
    end
    return true
end

local function checksum(text)
    local a, b = 1, 0
    for i = 1, #text do
        a = (a + string.byte(text, i)) % 65521
        b = (b + a) % 65521
    end
    return string.format("%08X", b * 65536 + a)
end

function Engine.readState(raw)
    local state = { revision = 0, groups = {}, seen = {} }
    if raw == nil then return state end
    local body, digest = raw:match("^(.*)checksum=(%x+)\n$")
    check(body and checksum(body) == digest, "state checksum failed; no automatic import")
    local format, revision
    for line in body:gmatch("[^\n]+") do
        if line == "format=1" then
            check(not format, "duplicate state header")
            format = true
        elseif line:match("^revision=%d+$") then
            check(not revision, "duplicate state revision")
            revision = tonumber(line:sub(10))
            check(revision >= 1 and revision % 1 == 0, "invalid state revision")
        elseif line:match("^group=") then
            local key, id = line:match("^group=([%w_]+)|(%d+)$")
            check(key and not state.groups[key], "invalid or duplicate group state")
            state.groups[key] = tonumber(id)
        elseif line:match("^seen=") then
            local id = Engine.decode(line:sub(6))
            check(not state.seen[id], "duplicate seen id")
            state.seen[id] = true
        else
            error("CNModPresets: unsupported state record")
        end
    end
    check(format and revision, "incomplete state")
    state.revision = revision
    return state
end

function Engine.writeState(state)
    local lines = { "format=1", "revision=" .. tostring(state.revision) }
    for _, key in ipairs(keys(state.groups)) do
        lines[#lines + 1] = "group=" .. key .. "|" .. tostring(state.groups[key])
    end
    for _, id in ipairs(keys(state.seen)) do lines[#lines + 1] = "seen=" .. Engine.encode(id) end
    local body = table.concat(lines, "\n") .. "\n"
    return body .. "checksum=" .. checksum(body) .. "\n"
end

function Engine.readFolders(raw)
    local cfg = { folders = {}, byId = {}, members = {}, nextId = 1 }
    if raw == nil or raw == "" then return cfg end
    local version, nextId
    for line in raw:gmatch("[^\n]+") do
        if line == "version=2" then
            check(not version, "duplicate folder version")
            version = true
        elseif line:match("^next=%d+$") then
            check(not nextId, "duplicate folder counter")
            nextId = tonumber(line:sub(6))
        elseif line:match("^folder=") then
            local id, expanded, name = line:match("^folder=(%d+)|([01])|(.*)$")
            id = tonumber(id)
            check(id and id > 0 and not cfg.byId[id], "invalid folder id")
            local folder = { id = id, expanded = expanded, name = Engine.decode(name) }
            check(not folder.name:find("%c"), "invalid folder name")
            cfg.folders[#cfg.folders + 1] = folder
            cfg.byId[id] = folder
            cfg.nextId = math.max(cfg.nextId, id + 1)
        elseif line:match("^member=") then
            local id, folder = line:match("^member=(.-)|(%d+)$")
            check(id, "invalid folder membership")
            id = Engine.decode(id)
            check(cfg.members[id] == nil, "duplicate folder membership")
            cfg.members[id] = tonumber(folder)
        else
            error("CNModPresets: unsupported ModFolders config; leave it unchanged")
        end
    end
    check(version and nextId, "ModFolders v2 required; open ModFolders once then restart")
    cfg.nextId = math.max(cfg.nextId, nextId)
    return cfg
end

function Engine.writeFolders(cfg)
    local lines = { "version=2", "next=" .. tostring(cfg.nextId) }
    for _, folder in ipairs(cfg.folders) do
        lines[#lines + 1] = "folder=" .. tostring(folder.id) .. "|" .. folder.expanded
            .. "|" .. Engine.encode(folder.name)
    end
    for _, id in ipairs(keys(cfg.members)) do
        lines[#lines + 1] = "member=" .. Engine.encode(id) .. "|" .. tostring(cfg.members[id])
    end
    return table.concat(lines, "\n") .. "\n"
end

local function verifiedWrite(io, path, value)
    io.write(path, value)
    check(io.read(path) == value, "write verification failed: " .. path)
end

local function backup(io, path, value)
    if value == nil then return end
    local previous = io.read(path)
    check(previous == nil or previous == value, "backup already exists with different content")
    if previous == nil then verifiedWrite(io, path, value) end
end

function Engine.run(data, installed, io)
    check(data.format == 1, "unsupported catalog")
    local rawState, rawFolders, guard = io.read(Engine.STATE), io.read(Engine.FOLDERS), io.read(Engine.GUARD)
    check(guard == nil or guard == GUARD_TEXT, "invalid initialization guard")
    check(rawState ~= nil or guard == nil, "state was removed; preserving user configuration")
    local state = Engine.readState(rawState)
    local cfg = Engine.readFolders(rawFolders)
    local stats = { processed = 0, tags = 0, assignments = 0, folders = 0,
        preservedTags = 0, preservedAssignments = 0, suppressed = 0 }
    local changed, cfgChanged = false, false
    local tags, definitions = {}, {}
    for _, group in ipairs(data.groups) do
        check(not definitions[group.key], "duplicate catalog group")
        definitions[group.key] = Engine.decode(group.name)
    end
    -- Zero is a permanent tombstone, not a request to recreate a folder.
    for key, id in pairs(state.groups) do
        if id > 0 and not cfg.byId[id] then
            state.groups[key], changed = 0, true
        end
    end
    local checkedIds = {}
    for _, record in ipairs(data.mods) do
        local id = Engine.decode(record.id)
        check(not checkedIds[id] and definitions[record.group], "invalid catalog entry")
        checkedIds[id] = true
        if installed[id] and not state.seen[id] then
            check(Engine.safeId(id), "unsafe mod id")
            state.seen[id], changed = true, true
            stats.processed = stats.processed + 1
            if record.note then
                local note = Engine.decode(record.note)
                check(not note:find("%c"), "multiline note")
                local path = "ModTag/" .. id .. ".txt"
                if io.read(path) == nil then
                    tags[#tags + 1] = { path = path, content = note .. "\n" }
                else
                    stats.preservedTags = stats.preservedTags + 1
                end
            end
            if cfg.members[id] ~= nil then
                stats.preservedAssignments = stats.preservedAssignments + 1
                -- Adopt a named folder if possible, never infer ownership from
                -- one member: users may intentionally put that member elsewhere.
            else
                local groupId = state.groups[record.group]
                if groupId == nil then
                    for _, folder in ipairs(cfg.folders) do
                        if folder.name == definitions[record.group] then groupId = folder.id; break end
                    end
                    if not groupId and #cfg.folders < 99 then
                        groupId = cfg.nextId
                        cfg.nextId = groupId + 1
                        local folder = { id = groupId, expanded = "0", name = definitions[record.group] }
                        cfg.folders[#cfg.folders + 1], cfg.byId[groupId] = folder, folder
                        stats.folders, cfgChanged = stats.folders + 1, true
                    end
                    groupId = groupId or 0
                    state.groups[record.group] = groupId
                end
                if groupId > 0 then
                    cfg.members[id], cfgChanged = groupId, true
                    stats.assignments = stats.assignments + 1
                else
                    stats.suppressed = stats.suppressed + 1
                end
            end
        end
    end
    -- Record existing same-name folders even when all current members were
    -- already classified, so a later rename/delete is respected for new mods.
    if stats.processed > 0 then
        for key, name in pairs(definitions) do
            if state.groups[key] == nil then
                for _, folder in ipairs(cfg.folders) do
                    if folder.name == name then state.groups[key] = folder.id; break end
                end
            end
        end
    end
    if not changed then return stats end
    local revision = state.revision + 1
    local backupRoot = "CNModPresets/backups/" .. tostring(revision) .. "/"
    backup(io, backupRoot .. "state-before.cfg", rawState)
    if cfgChanged then backup(io, backupRoot .. "ModFolders-before.cfg", rawFolders) end
    check(io.read(Engine.STATE) == rawState and io.read(Engine.FOLDERS) == rawFolders,
        "configuration changed during import; nothing overwritten")
    if guard == nil then verifiedWrite(io, Engine.GUARD, GUARD_TEXT) end
    state.revision = revision
    -- Consume first. An interrupted import must never reinterpret a later
    -- user deletion as missing defaults. Failures therefore stop, not replay.
    verifiedWrite(io, Engine.STATE, Engine.writeState(state))
    if cfgChanged then
        check(io.read(Engine.FOLDERS) == rawFolders, "folder configuration changed; import stopped")
        verifiedWrite(io, Engine.FOLDERS, Engine.writeFolders(cfg))
    end
    for _, tag in ipairs(tags) do
        if io.read(tag.path) == nil then
            verifiedWrite(io, tag.path, tag.content)
            stats.tags = stats.tags + 1
        else
            stats.preservedTags = stats.preservedTags + 1
        end
    end
    return stats
end

return Engine

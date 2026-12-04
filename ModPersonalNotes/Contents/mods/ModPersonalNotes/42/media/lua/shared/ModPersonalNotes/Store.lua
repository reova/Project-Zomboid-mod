local Store = { cache = {}, errors = {}, MAX_LENGTH = 20000 }

-- Kahlua strings contain UTF-16 code units. Keep persistence ASCII so line
-- breaks, Chinese and surrogate pairs survive the game's file interface.
function Store.encode(value)
    local parts = {}
    for i = 1, #value do parts[i] = string.format("%04X", string.byte(value, i)) end
    return table.concat(parts)
end

function Store.decode(value)
    assert(#value % 4 == 0 and not value:find("[^%x]"), "Invalid note encoding")
    local parts = {}
    for i = 1, #value, 4 do parts[#parts + 1] = string.char(tonumber(value:sub(i, i + 3), 16)) end
    return table.concat(parts)
end

function Store.path(id)
    local a, b = 0, 0
    for i = 1, #id do
        local unit = string.byte(id, i)
        a = (a * 31 + unit) % 4294967296
        b = (b * 131 + unit) % 4294967296
    end
    return "ModPersonalNotes/" .. string.format("%08X%08X", a, b) .. ".txt"
end

function Store.read(path)
    local reader = getFileReader(path, false)
    if not reader then
        assert(not cacheFileExists(path), "Cannot read " .. path)
        return nil
    end
    local ok, result = pcall(function()
        local lines = {}
        local line = reader:readLine()
        while line ~= nil do
            lines[#lines + 1] = line
            line = reader:readLine()
        end
        return table.concat(lines, "\n")
    end)
    reader:close()
    if not ok then error(result) end
    return result
end

function Store.write(path, value)
    local writer = getFileWriter(path, true, false)
    assert(writer, "Cannot write " .. path)
    local ok, err = pcall(function() writer:write(value) end)
    writer:close()
    if not ok then error(err) end
    assert(Store.read(path) == value, "Note write verification failed")
end

function Store.pack(id, note)
    local body = Store.encode(id) .. "\n" .. Store.encode(note)
    return "ModPersonalNotes:1\n" .. body .. "\nEND:" .. Store.path(body):match("/([%x]+)%.txt$")
end

function Store.unpack(id, raw)
    local encodedId, encodedNote, digest = raw:match("^ModPersonalNotes:1\n([%x]+)\n([%x]*)\nEND:([%x]+)$")
    assert(encodedId and Store.decode(encodedId) == id, "Invalid note or mismatched Mod ID")
    assert(Store.path(encodedId .. "\n" .. encodedNote):match("/([%x]+)%.txt$") == digest, "Damaged note")
    return Store.decode(encodedNote)
end

function Store.get(id)
    if Store.cache[id] ~= nil then return Store.cache[id], Store.errors[id] end
    local ok, note = pcall(function()
        local path = Store.path(id)
        local raw = Store.read(path)
        if raw == nil then
            assert(Store.read(path .. ".bak.txt") == nil, "Primary note missing; reading backup")
            return ""
        end
        return Store.unpack(id, raw)
    end)
    if not ok then
        Store.errors[id] = tostring(note)
        local backupOK, backup = pcall(function()
            local raw = Store.read(Store.path(id) .. ".bak.txt")
            return raw and Store.unpack(id, raw) or ""
        end)
        note = backupOK and backup or ""
        print("[ModPersonalNotes] " .. Store.errors[id])
    end
    Store.cache[id] = note
    return note, Store.errors[id]
end

function Store.save(id, note)
    local ok, err = pcall(function()
        assert(type(id) == "string" and id ~= "", "Missing Mod ID")
        assert(type(note) == "string" and #note <= Store.MAX_LENGTH, "Note too long")
        local path = Store.path(id)
        local previous = Store.read(path)
        if previous then
            -- Never replace a valid backup with an interrupted primary write.
            local valid = pcall(Store.unpack, id, previous)
            if valid then Store.write(path .. ".bak.txt", previous)
            else
                local backup = Store.read(path .. ".bak.txt")
                assert(backup, "Damaged note has no valid backup")
                Store.unpack(id, backup)
            end
        else
            local backup = Store.read(path .. ".bak.txt")
            if backup then Store.unpack(id, backup)
            else Store.write(path .. ".bak.txt", Store.pack(id, note)) end
        end
        Store.write(path, Store.pack(id, note))
    end)
    if not ok then
        print("[ModPersonalNotes] Save failed: " .. tostring(err))
        return false, tostring(err)
    end
    Store.cache[id], Store.errors[id] = note, nil
    return true
end

function Store.contains(text, query)
    return type(text) == "string" and string.find(string.lower(text), query, 1, true) ~= nil
end

return Store

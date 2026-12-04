-- JSON for PZ's Java-backed strings. byte()/char() operate on UTF-16 units.
local JSON = {}
local MAX_DEPTH = 128

local function quote(value)
    local out = {'"'}
    for index = 1, #value do
        local unit = value:byte(index)
        if unit == 34 then out[#out + 1] = '\\"'
        elseif unit == 92 then out[#out + 1] = '\\\\'
        elseif unit < 32 or unit >= 127 then
            out[#out + 1] = string.format('\\u%04x', unit)
        else out[#out + 1] = string.char(unit) end
    end
    out[#out + 1] = '"'
    return table.concat(out)
end

function JSON.encode(value)
    local visiting = {}
    local function encode(v, depth)
        if depth > MAX_DEPTH then error('SRJ JSON: nesting limit') end
        local kind = type(v)
        if kind == 'nil' then return 'null' end
        if kind == 'boolean' then return v and 'true' or 'false' end
        if kind == 'string' then return quote(v) end
        if kind == 'number' then
            if v ~= v or v == math.huge or v == -math.huge then error('SRJ JSON: non-finite number') end
            return v == math.floor(v) and string.format('%.0f', v) or tostring(v)
        end
        if kind ~= 'table' then error('SRJ JSON: unsupported ' .. kind) end
        if visiting[v] then error('SRJ JSON: cycle') end
        visiting[v] = true
        local count, array = 0, true
        for key in pairs(v) do
            count = count + 1
            if type(key) ~= 'number' or key < 1 or key ~= math.floor(key) then array = false end
        end
        array = array and count > 0 and count == #v
        local parts = {}
        if array then
            for index = 1, count do parts[index] = encode(v[index], depth + 1) end
        else
            local keys, seen = {}, {}
            for key in pairs(v) do
                if type(key) ~= 'string' and type(key) ~= 'number' then error('SRJ JSON: unsupported key') end
                local text = tostring(key)
                if seen[text] then error('SRJ JSON: duplicate object key') end
                seen[text] = true
                keys[#keys + 1] = {text, key}
            end
            table.sort(keys, function(a, b) return a[1] < b[1] end)
            for _, key in ipairs(keys) do parts[#parts + 1] = quote(key[1]) .. ':' .. encode(v[key[2]], depth + 1) end
        end
        visiting[v] = nil
        return (array and '[' or '{') .. table.concat(parts, ',') .. (array and ']' or '}')
    end
    return encode(value, 0)
end

function JSON.decode(text)
    if type(text) ~= 'string' then error('SRJ JSON: expected text') end
    local pos, length = 1, #text
    if text:byte(1) == 65279 then pos = 2 end
    local function fail() error('SRJ JSON: invalid input at ' .. tostring(pos)) end
    local function skip()
        while pos <= length do
            local c = text:byte(pos)
            if c ~= 32 and c ~= 9 and c ~= 10 and c ~= 13 then break end
            pos = pos + 1
        end
    end
    local escapes = {['"']='"', ['\\']='\\', ['/']='/', b=string.char(8), f=string.char(12), n='\n', r='\r', t='\t'}
    local function stringValue()
        if text:sub(pos, pos) ~= '"' then fail() end
        pos = pos + 1
        local chunks, start = {}, pos
        while pos <= length do
            local unit = text:byte(pos)
            if unit == 34 or unit == 92 then
                chunks[#chunks + 1] = text:sub(start, pos - 1)
                if unit == 34 then pos = pos + 1 return table.concat(chunks) end
                pos = pos + 1
                local escape = text:sub(pos, pos)
                if escape == 'u' then
                    local hex = text:sub(pos + 1, pos + 4)
                    if #hex ~= 4 or not hex:match('^%x%x%x%x$') then fail() end
                    -- Surrogate pairs remain two Java char units, exactly as in the game.
                    chunks[#chunks + 1] = string.char(tonumber(hex, 16))
                    pos = pos + 5
                else
                    if not escapes[escape] then fail() end
                    chunks[#chunks + 1] = escapes[escape]
                    pos = pos + 1
                end
                start = pos
            elseif unit < 32 then fail()
            else pos = pos + 1 end
        end
        fail()
    end
    local parse
    parse = function(depth)
        if depth > MAX_DEPTH then error('SRJ JSON: nesting limit') end
        skip()
        local c = text:sub(pos, pos)
        if c == '"' then return stringValue() end
        if c == '{' or c == '[' then
            local object, close = c == '{', c == '{' and '}' or ']'
            local result, seen, index = {}, {}, 1
            pos = pos + 1
            skip()
            if text:sub(pos, pos) == close then pos = pos + 1 return result end
            while true do
                skip()
                local key = index
                if object then
                    key = stringValue()
                    if seen[key] then error('SRJ JSON: duplicate key') end
                    seen[key] = true
                    skip()
                    if text:sub(pos, pos) ~= ':' then fail() end
                    pos = pos + 1
                end
                result[key] = parse(depth + 1)
                index = index + 1
                skip()
                local delimiter = text:sub(pos, pos)
                pos = pos + 1
                if delimiter == close then return result end
                if delimiter ~= ',' then fail() end
            end
        end
        for _, token in ipairs({'true', 'false', 'null'}) do
            if text:sub(pos, pos + #token - 1) == token then
                pos = pos + #token
                if token == 'null' then return nil end
                return token == 'true'
            end
        end
        local start = pos
        if c == '-' then pos = pos + 1 end
        c = text:sub(pos, pos)
        if c == '0' then pos = pos + 1
        elseif c:match('^[1-9]$') then
            repeat pos = pos + 1 until not text:sub(pos, pos):match('^%d$')
        else fail() end
        if text:sub(pos, pos) == '.' then
            pos = pos + 1
            if not text:sub(pos, pos):match('^%d$') then fail() end
            repeat pos = pos + 1 until not text:sub(pos, pos):match('^%d$')
        end
        c = text:sub(pos, pos)
        if c == 'e' or c == 'E' then
            pos = pos + 1
            c = text:sub(pos, pos)
            if c == '+' or c == '-' then pos = pos + 1 end
            if not text:sub(pos, pos):match('^%d$') then fail() end
            repeat pos = pos + 1 until not text:sub(pos, pos):match('^%d$')
        end
        local value = tonumber(text:sub(start, pos - 1))
        if not value or value == math.huge or value == -math.huge then fail() end
        return value
    end
    local value = parse(0)
    skip()
    if pos <= length then fail() end
    return value
end

return JSON

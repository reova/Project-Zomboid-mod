CustomSandboxSettingsShare = CustomSandboxSettingsShare or {}

local Codec = CustomSandboxSettingsShare.Codec or {}
CustomSandboxSettingsShare.Codec = Codec

Codec.FORMAT_PREFIX = "PZCSS2"
Codec.LEGACY_FORMAT_PREFIX = "PZCSS1"
Codec.MAX_INPUT_LENGTH = 524288
Codec.MAX_SHARE_LENGTH = 60000
Codec.MAX_ENTRY_COUNT = 10000
Codec.MAX_LZW_CODE = 65535

local ADLER_MOD = 65521
local CODE_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local CODE_VALUES = {}
for index = 1, #CODE_ALPHABET do
    CODE_VALUES[string.sub(CODE_ALPHABET, index, index)] = index - 1
end

local function adler32(text)
    local a = 1
    local b = 0
    for index = 1, #text do
        a = (a + string.byte(text, index)) % ADLER_MOD
        b = (b + a) % ADLER_MOD
    end
    return string.format("%08X", b * 65536 + a)
end

local function isSafeByte(byte)
    return (byte >= 48 and byte <= 57) or
        (byte >= 65 and byte <= 90) or
        (byte >= 97 and byte <= 122) or
        byte == 45 or byte == 46 or byte == 95
end

local function percentEncode(text)
    text = tostring(text or "")
    local output = {}
    for index = 1, #text do
        local byte = string.byte(text, index)
        if isSafeByte(byte) then
            output[#output + 1] = string.char(byte)
        elseif byte <= 255 then
            output[#output + 1] = string.format("%%%02X", byte)
        elseif byte <= 65535 then
            output[#output + 1] = string.format("%%u%04X", byte)
        else
            output[#output + 1] = string.format("%%U%08X", byte)
        end
    end
    return table.concat(output)
end

local function hexValue(character)
    local byte = string.byte(character)
    if byte >= 48 and byte <= 57 then return byte - 48 end
    if byte >= 65 and byte <= 70 then return byte - 55 end
    if byte >= 97 and byte <= 102 then return byte - 87 end
    return nil
end

local function percentDecode(text)
    local output = {}
    local index = 1
    while index <= #text do
        local byte = string.byte(text, index)
        if byte == 37 then
            local marker = string.sub(text, index + 1, index + 1)
            local digits = 2
            if marker == "u" then
                digits = 4
                index = index + 1
            elseif marker == "U" then
                digits = 8
                index = index + 1
            end
            if index + digits > #text then return nil end
            local value = 0
            for offset = 1, digits do
                local digit = hexValue(string.sub(text, index + offset, index + offset))
                if digit == nil then return nil end
                value = value * 16 + digit
            end
            if value > 1114111 or (value >= 55296 and value <= 57343) then return nil end
            output[#output + 1] = string.char(value)
            index = index + digits + 1
        elseif isSafeByte(byte) then
            output[#output + 1] = string.char(byte)
            index = index + 1
        else
            return nil
        end
    end
    return table.concat(output)
end

local function trim(text)
    return (string.gsub(tostring(text or ""), "^%s*(.-)%s*$", "%1"))
end

-- LZW is applied to the already ASCII-safe payload. Each 16-bit dictionary
-- code is represented by exactly three URL-safe characters, avoiding binary
-- bytes and clipboard-hostile symbols in the final share string.
local function lzwCompress(text)
    if text == "" then return "", 0 end

    local dictionary = {}
    for code = 0, 255 do dictionary[string.char(code)] = code end
    local nextCode = 256
    local output = {}
    local bitBuffer = 0
    local bitCount = 0
    local codeWidth = 9
    local codeCount = 0

    local function emit(code)
        bitBuffer = bitBuffer + code * (2 ^ bitCount)
        bitCount = bitCount + codeWidth
        codeCount = codeCount + 1
        while bitCount >= 6 do
            local value = bitBuffer % 64
            output[#output + 1] = string.sub(CODE_ALPHABET, value + 1, value + 1)
            bitBuffer = math.floor(bitBuffer / 64)
            bitCount = bitCount - 6
        end
    end

    local phrase = string.sub(text, 1, 1)
    for index = 2, #text do
        local character = string.sub(text, index, index)
        local combined = phrase .. character
        if dictionary[combined] ~= nil then
            phrase = combined
        else
            emit(dictionary[phrase])
            if nextCode <= Codec.MAX_LZW_CODE then
                dictionary[combined] = nextCode
                nextCode = nextCode + 1
                if nextCode > 2 ^ codeWidth and codeWidth < 16 then
                    codeWidth = codeWidth + 1
                end
            end
            phrase = character
        end
    end
    emit(dictionary[phrase])
    if bitCount > 0 then
        output[#output + 1] = string.sub(CODE_ALPHABET, bitBuffer + 1, bitBuffer + 1)
    end
    return table.concat(output), codeCount
end

local function lzwDecompress(text, expectedLength, expectedCodeCount)
    if text == "" then
        if expectedLength == 0 and expectedCodeCount == 0 then return "" end
        return nil
    end
    if expectedCodeCount == nil or expectedCodeCount < 1 or
            expectedCodeCount > Codec.MAX_INPUT_LENGTH then return nil end

    local inputIndex = 1
    local bitBuffer = 0
    local bitCount = 0
    local codeWidth = 9
    local function readCode()
        while bitCount < codeWidth do
            if inputIndex > #text then return nil end
            local value = CODE_VALUES[string.sub(text, inputIndex, inputIndex)]
            if value == nil then return nil end
            bitBuffer = bitBuffer + value * (2 ^ bitCount)
            bitCount = bitCount + 6
            inputIndex = inputIndex + 1
        end
        local divisor = 2 ^ codeWidth
        local code = bitBuffer % divisor
        bitBuffer = math.floor(bitBuffer / divisor)
        bitCount = bitCount - codeWidth
        return code
    end

    local dictionary = {}
    for code = 0, 255 do dictionary[code] = string.char(code) end
    local nextCode = 256
    local phrase = dictionary[readCode()]
    if phrase == nil then return nil end
    local output = { phrase }
    local outputLength = #phrase

    for index = 2, expectedCodeCount do
        if nextCode >= 2 ^ codeWidth and codeWidth < 16 then
            codeWidth = codeWidth + 1
        end
        local code = readCode()
        if code == nil or code > Codec.MAX_LZW_CODE then return nil end
        local entry = dictionary[code]
        if entry == nil then
            if code ~= nextCode then return nil end
            entry = phrase .. string.sub(phrase, 1, 1)
        end
        outputLength = outputLength + #entry
        if outputLength > expectedLength or outputLength > Codec.MAX_INPUT_LENGTH then return nil end
        output[#output + 1] = entry
        if nextCode <= Codec.MAX_LZW_CODE then
            dictionary[nextCode] = phrase .. string.sub(entry, 1, 1)
            nextCode = nextCode + 1
        end
        phrase = entry
    end

    if outputLength ~= expectedLength or inputIndex <= #text or bitBuffer ~= 0 then return nil end
    return table.concat(output)
end

local function decodePayload(payload, expectedCount)
    if expectedCount == 0 then
        if payload ~= "" then return nil, "bad_count" end
        return {}, nil
    end
    if payload == "" or string.sub(payload, 1, 1) == ";" or
            string.sub(payload, -1) == ";" or string.find(payload, ";;", 1, true) then
        return nil, "malformed_entry"
    end

    local entries = {}
    local startIndex = 1
    while startIndex <= #payload do
        local separator = string.find(payload, ";", startIndex, true)
        local encodedEntry
        if separator then
            encodedEntry = string.sub(payload, startIndex, separator - 1)
            startIndex = separator + 1
        else
            encodedEntry = string.sub(payload, startIndex)
            startIndex = #payload + 1
        end

        local encodedName, encodedType, encodedValue = string.match(encodedEntry, "^([^=]*)=([^=]*)=(.*)$")
        if encodedName == nil then return nil, "malformed_entry" end
        local name = percentDecode(encodedName)
        local optionType = percentDecode(encodedType)
        local value = percentDecode(encodedValue)
        if name == nil or optionType == nil or value == nil or name == "" or optionType == "" then
            return nil, "malformed_encoding"
        end
        entries[#entries + 1] = { name = name, optionType = optionType, value = value }
        if #entries > Codec.MAX_ENTRY_COUNT then return nil, "bad_count" end
    end

    if #entries ~= expectedCount then return nil, "bad_count" end
    return entries, nil
end

function Codec.encodeOptions(options)
    if options == nil then return nil, "missing_options" end

    local entries = {}
    local okCount, count = pcall(function() return options:getNumOptions() end)
    if not okCount or type(count) ~= "number" then
        return nil, "unreadable_options"
    end

    for index = 0, count - 1 do
        local ok, entry = pcall(function()
            local option = options:getOptionByIndex(index)
            if option == nil then return nil end
            return {
                name = tostring(option:getName()),
                optionType = tostring(option:getType()),
                value = tostring(option:getValueAsString())
            }
        end)
        if not ok or entry == nil or entry.name == "" or entry.optionType == "" then
            return nil, "unreadable_option"
        end
        entries[#entries + 1] = entry
    end

    table.sort(entries, function(left, right)
        if left.name == right.name then return left.optionType < right.optionType end
        return left.name < right.name
    end)

    local encodedEntries = {}
    for index, entry in ipairs(entries) do
        encodedEntries[index] = percentEncode(entry.name) .. "=" ..
            percentEncode(entry.optionType) .. "=" .. percentEncode(entry.value)
    end

    local payload = table.concat(encodedEntries, ";")
    local compressed, codeCount = lzwCompress(payload)
    local mode = "L"
    local body = compressed
    if #compressed >= #payload then
        mode = "R"
        body = payload
        codeCount = 0
    end
    local shareString = Codec.FORMAT_PREFIX .. ":" .. adler32(payload) .. ":" ..
        tostring(#entries) .. ":" .. tostring(#payload) .. ":" .. mode .. ":" ..
        tostring(codeCount) .. ":" .. body
    if #shareString > Codec.MAX_SHARE_LENGTH then
        return nil, "compressed_too_long"
    end
    return shareString, #entries
end

function Codec.decode(text)
    text = trim(text)
    if text == "" then return nil, "empty" end
    if #text > Codec.MAX_INPUT_LENGTH then return nil, "too_long" end

    local checksum, countText, lengthText, mode, codeCountText, body = string.match(text,
        "^" .. Codec.FORMAT_PREFIX .. ":(%x%x%x%x%x%x%x%x):(%d+):(%d+):([LR]):(%d+):(.*)$")
    local payload
    if checksum ~= nil then
        local expectedLength = tonumber(lengthText)
        if expectedLength == nil or expectedLength < 0 or expectedLength > Codec.MAX_INPUT_LENGTH then
            return nil, "too_long"
        end
        if mode == "L" then
            payload = lzwDecompress(body, expectedLength, tonumber(codeCountText))
            if payload == nil then return nil, "bad_compression" end
        else
            if codeCountText ~= "0" or #body ~= expectedLength then return nil, "bad_compression" end
            payload = body
        end
    else
        checksum, countText, payload = string.match(text,
            "^" .. Codec.LEGACY_FORMAT_PREFIX .. ":(%x%x%x%x%x%x%x%x):(%d+):(.*)$")
        if checksum == nil then return nil, "bad_header" end
    end

    local expectedCount = tonumber(countText)
    if expectedCount == nil or expectedCount < 0 or expectedCount > Codec.MAX_ENTRY_COUNT then
        return nil, "bad_count"
    end
    if string.upper(checksum) ~= adler32(payload) then
        return nil, "bad_checksum"
    end

    return decodePayload(payload, expectedCount)
end

function Codec.importIntoOptions(text, options)
    local entries, decodeError = Codec.decode(text)
    if entries == nil then return nil, decodeError end
    if options == nil then return nil, "missing_options" end

    local result = {
        total = #entries,
        applied = 0,
        unknown = 0,
        typeMismatch = 0,
        invalid = 0,
        duplicate = 0
    }
    local seen = {}

    for _, entry in ipairs(entries) do
        if seen[entry.name] then
            result.duplicate = result.duplicate + 1
            result.invalid = result.invalid + 1
        else
            seen[entry.name] = true
            local okFind, option = pcall(function() return options:getOptionByName(entry.name) end)
            if not okFind or option == nil then
                result.unknown = result.unknown + 1
            else
                local okType, localType = pcall(function() return tostring(option:getType()) end)
                if not okType or localType ~= entry.optionType then
                    result.typeMismatch = result.typeMismatch + 1
                else
                    local okApply, valid = pcall(function()
                        if not option:isValidString(entry.value) then return false end
                        option:parse(entry.value)
                        return true
                    end)
                    if okApply and valid then
                        result.applied = result.applied + 1
                    else
                        result.invalid = result.invalid + 1
                    end
                end
            end
        end
    end

    return result, nil
end

Codec._adler32 = adler32
Codec._percentEncode = percentEncode
Codec._percentDecode = percentDecode
Codec._lzwCompress = lzwCompress
Codec._lzwDecompress = lzwDecompress

return Codec

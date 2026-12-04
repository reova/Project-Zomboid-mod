local assertions = 0

if string.rep == nil then
    function string.rep(value, count)
        local parts = {}
        for index = 1, count do parts[index] = value end
        return table.concat(parts)
    end
end

-- The lightweight workspace runner does not register table.sort. The real game
-- does, so provide a test-only implementation without changing production code.
if table.sort == nil then
    function table.sort(values, less)
        for left = 1, #values - 1 do
            for right = left + 1, #values do
                if less(values[right], values[left]) then
                    values[left], values[right] = values[right], values[left]
                end
            end
        end
    end
end

local function assertTrue(value, message)
    assertions = assertions + 1
    if not value then error(message or "assertTrue failed") end
end

local function assertEqual(expected, actual, message)
    assertions = assertions + 1
    if expected ~= actual then
        error((message or "assertEqual failed") .. ": expected=" .. tostring(expected) ..
            " actual=" .. tostring(actual))
    end
end

local function makeOption(name, optionType, value, validator)
    local option = {
        name = name,
        optionType = optionType,
        value = tostring(value)
    }

    function option:getName() return self.name end
    function option:getType() return self.optionType end
    function option:getValueAsString() return self.value end
    function option:isValidString(candidate)
        if validator then return validator(candidate) end
        return true
    end
    function option:parse(candidate) self.value = candidate end
    return option
end

local function makeOptions(optionList)
    local options = { list = optionList, byName = {} }
    for _, option in ipairs(optionList) do options.byName[option.name] = option end
    function options:getNumOptions() return #self.list end
    function options:getOptionByIndex(index) return self.list[index + 1] end
    function options:getOptionByName(name) return self.byName[name] end
    return options
end

dofile("Contents/mods/CustomSandboxSettingsShare/common/media/lua/shared/CustomSandboxSettingsShare/Codec.lua")
local Codec = CustomSandboxSettingsShare.Codec

local unicodeText = string.char(20013) .. string.char(25991)
local specialValue = "Base.Hammer;Mod.Item=2:" .. unicodeText .. "\nnext line%"
local source = makeOptions({
    makeOption("ZombieConfig.PopulationMultiplier", "double", "1.5"),
    makeOption("StarterKit", "boolean", "true"),
    makeOption("SomeMod.SpecialText", "string", specialValue),
    makeOption("StartMonth", "enum", "7")
})

local encoded, encodedCount = Codec.encodeOptions(source)
assertTrue(encoded ~= nil, "normal options should encode")
assertEqual(4, encodedCount, "encoded option count")
assertTrue(string.sub(encoded, 1, 7) == "PZCSS2:", "compressed format prefix")
assertTrue(string.find(encoded, unicodeText, 1, true) == nil, "Unicode text should be escaped")
assertTrue(string.find(encoded, "%u4E2D", 1, true) ~= nil, "Unicode code point encoding")

local decoded, decodeError = Codec.decode(encoded)
assertEqual(nil, decodeError, "round-trip decode error")
assertEqual(4, #decoded, "round-trip decoded count")
local decodedByName = {}
for _, entry in ipairs(decoded) do decodedByName[entry.name] = entry end
assertEqual(specialValue, decodedByName["SomeMod.SpecialText"].value,
    "special string value should round-trip")
assertEqual("string", decodedByName["SomeMod.SpecialText"].optionType,
    "option type should round-trip")

local reordered = makeOptions({ source.list[4], source.list[2], source.list[1], source.list[3] })
local reorderedEncoded = Codec.encodeOptions(reordered)
assertEqual(encoded, reorderedEncoded, "encoding must be deterministic regardless of enumeration order")

local damaged = string.sub(encoded, 1, #encoded - 1) ..
    (string.sub(encoded, -1) == "A" and "B" or "A")
local damagedEntries, damagedError = Codec.decode(damaged)
assertEqual(nil, damagedEntries, "damaged text should not decode")
assertEqual("bad_checksum", damagedError, "damaged text should fail checksum")

local targetKnown = makeOption("StarterKit", "boolean", "false",
    function(value) return value == "true" or value == "false" end)
local targetExtra = makeOption("ReceiverOnly.Option", "integer", "42")
local missingSource = makeOptions({
    makeOption("StarterKit", "boolean", "true"),
    makeOption("MissingMod.Difficulty", "integer", "9")
})
local missingEncoded = Codec.encodeOptions(missingSource)
local missingResult, missingError = Codec.importIntoOptions(missingEncoded,
    makeOptions({ targetKnown, targetExtra }))
assertEqual(nil, missingError, "missing-Mod import should not fail")
assertEqual(1, missingResult.applied, "known option should apply")
assertEqual(1, missingResult.unknown, "missing Mod option should be skipped")
assertEqual("true", targetKnown.value, "known value should change")
assertEqual("42", targetExtra.value, "receiver-only option should remain unchanged")

local validAfterFailures = makeOption("Valid.AfterFailures", "string", "old")
local strictInteger = makeOption("Strict.Integer", "integer", "3",
    function(value)
        local number = tonumber(value)
        return number ~= nil and number >= 0 and number <= 10 and math.floor(number) == number
    end)
local mismatchTarget = makeOption("Changed.Type", "boolean", "false")
local failureSource = makeOptions({
    makeOption("Changed.Type", "integer", "1"),
    makeOption("Strict.Integer", "integer", "99"),
    makeOption("Valid.AfterFailures", "string", "new")
})
local failureResult, failureError = Codec.importIntoOptions(Codec.encodeOptions(failureSource),
    makeOptions({ mismatchTarget, strictInteger, validAfterFailures }))
assertEqual(nil, failureError, "per-option failures should not abort import")
assertEqual(1, failureResult.typeMismatch, "type mismatch count")
assertEqual(1, failureResult.invalid, "invalid value count")
assertEqual(1, failureResult.applied, "later valid option should still apply")
assertEqual("false", mismatchTarget.value, "type mismatch should not mutate target")
assertEqual("3", strictInteger.value, "invalid value should not mutate target")
assertEqual("new", validAfterFailures.value, "valid option after failures should apply")

local duplicatePayload = "Duplicate=string=first;Duplicate=string=second"
local duplicateText = Codec.LEGACY_FORMAT_PREFIX .. ":" .. Codec._adler32(duplicatePayload) ..
    ":2:" .. duplicatePayload
local duplicateTarget = makeOption("Duplicate", "string", "old")
local duplicateResult = Codec.importIntoOptions(duplicateText, makeOptions({ duplicateTarget }))
assertEqual(1, duplicateResult.applied, "first duplicate record may apply")
assertEqual(1, duplicateResult.duplicate, "later duplicate record should be skipped")
assertEqual("first", duplicateTarget.value, "duplicate must not override first value")

local badEncodingPayload = "Name=string=%GG"
local badEncodingText = Codec.LEGACY_FORMAT_PREFIX .. ":" .. Codec._adler32(badEncodingPayload) ..
    ":1:" .. badEncodingPayload
local badEncodingEntries, badEncodingError = Codec.decode(badEncodingText)
assertEqual(nil, badEncodingEntries, "invalid percent encoding should fail")
assertEqual("malformed_encoding", badEncodingError, "invalid percent encoding error")

local wrongCount = string.gsub(encoded, "^(PZCSS2:%x%x%x%x%x%x%x%x:)%d+:", "%1999:")
local wrongCountEntries, wrongCountError = Codec.decode(wrongCount)
assertEqual(nil, wrongCountEntries, "wrong count should fail")
assertEqual("bad_count", wrongCountError, "wrong count error")

local whitespaceDecoded, whitespaceError = Codec.decode(" \r\n" .. encoded .. "\r\n ")
assertEqual(nil, whitespaceError, "outer whitespace should be accepted")
assertEqual(4, #whitespaceDecoded, "outer whitespace decode count")

local emptyOptions = makeOptions({})
local emptyEncoded, emptyCount = Codec.encodeOptions(emptyOptions)
assertEqual(0, emptyCount, "empty option count")
local emptyDecoded, emptyError = Codec.decode(emptyEncoded)
assertEqual(nil, emptyError, "empty option set should decode")
assertEqual(0, #emptyDecoded, "empty decoded option count")

local tooLongEntries, tooLongError = Codec.decode(string.rep("X", Codec.MAX_INPUT_LENGTH + 1))
assertEqual(nil, tooLongEntries, "oversized input should fail")
assertEqual("too_long", tooLongError, "oversized input error")

local largeOptionList = {}
for index = 1, 400 do
    largeOptionList[index] = makeOption(string.format("LargeMod.Option%04d", index),
        "string", string.rep("LongSandboxValue", 20))
end
local largeEncoded, largeCount = Codec.encodeOptions(makeOptions(largeOptionList))
assertTrue(largeEncoded ~= nil, "large Mod setup should encode")
assertEqual(400, largeCount, "large Mod setup option count")
assertTrue(string.sub(largeEncoded, 1, 7) == "PZCSS2:", "large setup should use compressed protocol")
assertTrue(#largeEncoded < 16000, "large regression fixture should compress to a manually copyable size")
assertTrue(#largeEncoded <= Codec.MAX_SHARE_LENGTH, "export must stay under the manual-copy safety cap")
local largeDecoded, largeDecodeError = Codec.decode(largeEncoded)
assertEqual(nil, largeDecodeError, "large Mod setup should decode")
assertEqual(400, #largeDecoded, "large Mod setup decoded count")

local legacyPayload = "Legacy.Option=string=still-supported"
local legacyText = Codec.LEGACY_FORMAT_PREFIX .. ":" .. Codec._adler32(legacyPayload) ..
    ":1:" .. legacyPayload
local legacyDecoded, legacyError = Codec.decode(legacyText)
assertEqual(nil, legacyError, "PZCSS1 strings should remain compatible")
assertEqual("still-supported", legacyDecoded[1].value, "legacy string value")

local damagedCompressed = string.sub(largeEncoded, 1, #largeEncoded - 1) .. "!"
local damagedCompressedEntries, damagedCompressedError = Codec.decode(damagedCompressed)
assertEqual(nil, damagedCompressedEntries, "damaged compressed text should not decode")
assertEqual("bad_compression", damagedCompressedError, "damaged compression error")

print("CustomSandboxSettingsShare codec tests passed: " .. tostring(assertions) .. " assertions")

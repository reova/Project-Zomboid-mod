require "LaoYu_VpHandsData"
-- Viewpoint 0.1.7 draws its inventory screen, pad prompts and radial modes from Lua with the English written into the code:
-- translate those exact texts where they are drawn (UI text calls, context menu options, radial slices and halo notices).
if LaoYuVpHandsLocalization then return end
local P = { cache = {}, count = 0 }
LaoYuVpHandsLocalization = P
local text, patterns = LaoYuVpHandsText or {}, LaoYuVpHandsPatterns or {}
local upper = {}
for source, key in pairs(text) do upper[string.upper(source)] = key end
local wrapped = setmetatable({}, { __mode = "k" })
local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name() == "CN"
end
-- a miss costs two table reads and a prefix compare, so nothing is cached for texts we do not own
local function lookup(value)
    local key = text[value] or upper[value]
    local format
    if not key then
        for _, row in ipairs(patterns) do
            if value:sub(1, #row[1]) == row[1] then
                local captured = { value:match(row[2]) }
                if captured[1] then key, format = row[3], captured; break end
            end
        end
        if not key then return nil end
    end
    if not chinese() then return nil end
    local zh = getText(key)
    if zh == key then return nil end
    return format and string.format(zh, unpack(format)) or zh
end
function P.text(value)
    if type(value) ~= "string" or value == "" then return value end
    local hit = P.cache[value]
    if hit and chinese() then return hit end
    local result = lookup(value)
    if not result then return value end
    if P.count >= 512 then P.cache, P.count = {}, 0 end
    P.cache[value], P.count = result, P.count + 1
    return result
end
local function labelled(owner, name)
    local previous = owner and owner[name]
    if type(previous) ~= "function" or wrapped[previous] then return end
    local function fn(self, label, ...) return previous(self, P.text(label), ...) end
    wrapped[fn] = true
    owner[name] = fn
end
-- QOL announces its notices (and those of Additional Features and Controller Support) through the halo text
local function halo(name)
    local previous = HaloTextHelper and HaloTextHelper[name]
    if type(previous) ~= "function" or wrapped[previous] then return end
    local function fn(player, label, ...) return previous(player, P.text(label), ...) end
    wrapped[fn] = true
    HaloTextHelper[name] = fn
end
function P.install()
    for _, name in ipairs({ "drawText", "drawTextCentre", "drawTextRight" }) do labelled(ISUIElement, name) end
    for _, name in ipairs({ "addGoodText", "addBadText", "addText" }) do halo(name) end
    labelled(ISContextMenu, "addOption")
    labelled(ISRadialMenu, "addSlice")
end
P.install()
for _, event in ipairs({ "OnGameBoot", "OnMainMenuEnter", "OnGameStart" }) do
    if Events and Events[event] and Events[event].Add then Events[event].Add(P.install) end
end

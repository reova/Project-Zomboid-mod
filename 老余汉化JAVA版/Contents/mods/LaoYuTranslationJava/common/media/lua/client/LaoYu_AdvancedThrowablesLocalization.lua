if LaoYuAdvancedThrowablesLocalization then return end
LaoYuAdvancedThrowablesLocalization = {}
local P = LaoYuAdvancedThrowablesLocalization
local fields = {
    state="state", charge="charge", mode="mode", live="live", source="source", kind="kind",
    material="material", fuse="fuse", behaviors="behaviors", mass="mass", hand="hand", third="third",
    hit="hit", speed="speed", v="v", bridge="bridge", models="models", viewpoint="viewpoint",
    aim="aim", age="age", gate="gate", visuals="visuals", vanillaFix="vanillaFix", fx="fx", particles="particles",
}
local cache, size = {}, 0
local function cn()
    return Translator and Translator.getLanguage and Translator.getLanguage():name() == "CN"
end
local function word(name)
    local key = "UI_LaoYu_VAT_Debug_" .. name
    local value = getText(key)
    return value ~= key and value or name
end
function P.translate(value)
    if not cn() or type(value) ~= "string" then return value end
    if cache[value] then return cache[value] end
    local out = value:gsub("([%a]+)=", function(name)
        return fields[name] and (word(fields[name]) .. "=") or (name .. "=")
    end)
    if out:sub(1,5) == "held " then out = word("held") .. " " .. out:sub(6) end
    out = out:gsub("java bridge missing", function() return word("JavaMissing") end)
        :gsub(": not throwable", function() return ": " .. word("NotThrowable") end)
        :gsub(" fuse ", function() return " " .. word("fuse") .. " " end)
    if size >= 256 then cache, size = {}, 0 end
    cache[value], size = out, size + 1
    return out
end
function P.install()
    if not VATOverlay or type(VATOverlay.drawText) ~= "function" then return end
    if VATOverlay.drawText == P.drawText then return end
    local previous = VATOverlay.drawText
    P.drawText = function(self, text, ...)
        return previous(self, P.translate(text), ...)
    end
    VATOverlay.drawText = P.drawText
end
P.install()
for _, event in ipairs({"OnGameBoot", "OnMainMenuEnter", "OnGameStart"}) do
    if Events and Events[event] then Events[event].Add(P.install) end
end

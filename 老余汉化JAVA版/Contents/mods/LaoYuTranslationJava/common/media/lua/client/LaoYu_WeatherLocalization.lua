if LaoYuWeatherLocalization then return end
-- True Weathers & Lighting: the wiper mode said over the player's head (built in its Java side, shown through HaloTextHelper).
local P={wrapped=setmetatable({}, {__mode="k"}),keys={
    ["Wipers: automatic"]="UI_LaoYu_Weather_Wipers_Automatic",
    ["Wipers: off"]="UI_LaoYu_Weather_Wipers_Off",
    ["Wipers: slow"]="UI_LaoYu_Weather_Wipers_Slow",
    ["Wipers: fast"]="UI_LaoYu_Weather_Wipers_Fast",
}}
LaoYuWeatherLocalization=P
local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name()=="CN"
end
function P.text(value)
    local key=type(value)=="string" and P.keys[value]
    if key and chinese() then return getText(key) end
    return value
end
function P.install()
    local mods=getActivatedMods and getActivatedMods()
    if not (mods and mods:contains("ViewpointTrueWeathers")) then return end
    if HaloTextHelper and type(HaloTextHelper.addText)=="function" and not P.wrapped[HaloTextHelper.addText] then
        local previous=HaloTextHelper.addText
        local function halo(player,text,...)
            return previous(player,P.text(text),...)
        end
        P.wrapped[halo]=true;HaloTextHelper.addText=halo
    end
end
P.install()
for _,name in ipairs({"OnGameBoot","OnMainMenuEnter","OnGameStart"}) do
    if Events and Events[name] and Events[name].Add then Events[name].Add(P.install) end
end

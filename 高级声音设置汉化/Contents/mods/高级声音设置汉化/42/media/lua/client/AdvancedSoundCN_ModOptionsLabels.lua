-- Only localize exact English labels in this mod's existing option objects.
-- No option values, callbacks, audio functions or shared UI classes are changed.
local labels = {
    horn = { "Horn Volume", "UI_AdvancedSoundCN_RollingRefuge_Horn" },
    reversing = { "Reversing Beeper Volume", "UI_AdvancedSoundCN_RollingRefuge_Reversing" },
    ladder = { "Ladder Climb Volume", "UI_AdvancedSoundCN_RollingRefuge_Ladder" },
    roofLanding = { "Roof Landing Volume", "UI_AdvancedSoundCN_RollingRefuge_RoofLanding" },
}

local function localizeVolumeLabels()
    if not getTextOrNull then return end
    local language = getTextOrNull("UI_AdvancedSoundCN_RollingRefuge_Horn")
    if not language or language == "Horn Volume" or language == "UI_AdvancedSoundCN_RollingRefuge_Horn" then return end
    local api = PZAPI and PZAPI.ModOptions
    if not api or not api.getOptions then return end
    local options = api:getOptions("RollingRefugeSoundVolumes")
    if not options or not options.getOption then return end
    for id, entry in pairs(labels) do
        local option = options:getOption(id)
        if option and option.name == entry[1] then
            option.name = entry[2]
        end
    end
    for _, entry in ipairs(options.data or {}) do
        if entry.type == "title" and entry.name == "Sound Volumes" then
            entry.name = "UI_AdvancedSoundCN_RollingRefuge_Volumes"
        end
    end
end

for _, name in ipairs({ "OnGameBoot", "OnMainMenuEnter", "OnGameStart" }) do
    if Events and Events[name] then Events[name].Add(localizeVolumeLabels) end
end

require = function() end

local currentLanguage = "CN"
Translator = {
    getLanguage = function()
        return { name = function() return currentLanguage end }
    end,
}
getText = function(key) return "ZH:" .. key end

local carOption = {
    type = "checkbox",
    id = "UpCarsID",
    name = "Climb Up",
    tooltip = "From the ground to the top of the vehicle.",
}
local titleRow = { type = "title", name = "Climbable Vehicles - Cars:" }
local comboOption = {
    type = "combobox",
    id = "clothesSortDir",
    name = "Clothing",
    values = { "Descending", "Ascending" },
}
local moodlesTopRow = {
    type = "description",
    text = "Select custom textures for moodles",
}
local moodlesBorderOption = {
    type = "combobox",
    id = "MoodleBorderSet",
    name = "Border texture pack:",
    tooltip = "tooltip",
    values = { "Default" },
}
local moodlesIconOption = {
    type = "combobox",
    id = "MoodleIconSet",
    name = "Moodle texture pack:",
    tooltip = "tooltip",
    values = { "Disabled", "Default" },
}
local moodlesBottomRow = {
    type = "description",
    text = "If new packs do not appear in the list, check if they are listed under the Moodles In Lua mod in Mod Order menu",
}

local carOptions = {
    modOptionsID = "WayMoreCarsOptionsID",
    name = "More vehicle features",
    data = { titleRow, carOption },
}
local itemOptions = {
    modOptionsID = "BravoItemDetails",
    name = "Item Details",
    data = { comboOption },
}
local moodlesOptions = {
    modOptionsID = "MoodlesInLua",
    name = "Moodles In Lua",
    data = { moodlesTopRow, moodlesBorderOption, moodlesIconOption, moodlesBottomRow },
}

PZAPI = {
    ModOptions = {
        Data = { carOptions, itemOptions, moodlesOptions },
        create = function(self, modOptionsID, name)
            local value = { modOptionsID = modOptionsID, name = name, data = {} }
            self.Data[#self.Data + 1] = value
            return value
        end,
    },
}
MainOptions = { addModOptionsPanel = function() return "panel" end }
Events = {
    OnMainMenuEnter = { Add = function() end },
    OnGameStart = { Add = function() end },
}

dofile("../build/laoyu-lua-test/ModOptions.lua")

assert(carOptions.name == "UI_LaoYu_ModOptionsTitle_WayMoreCarsOptionsID", "title key was not installed")
assert(string.find(titleRow.name, "ZH:UI_LaoYu_ModOptionsRow_", 1, true) == 1, "title row was not localized")
assert(string.find(carOption.name, "ZH:UI_LaoYu_ModOptionsText_", 1, true) == 1, "option name was not localized")
assert(string.find(carOption.tooltip, "ZH:UI_LaoYu_ModOptionsText_", 1, true) == 1, "option tooltip was not localized")
assert(comboOption.values[1] == "ZH:UI_LaoYu_ModOptionsValue_Common_Descending", "descending value was not localized")
assert(comboOption.values[2] == "ZH:UI_LaoYu_ModOptionsValue_Common_Ascending", "ascending value was not localized")
assert(moodlesOptions.name == "UI_LaoYu_ModOptionsTitle_MoodlesInLua", "Moodles In Lua title key was not installed")
assert(moodlesTopRow.text == "ZH:UI_LaoYu_ModOptionsRow_MoodlesInLua_SelectTextures", "Moodles In Lua top row was not localized")
assert(moodlesBottomRow.text == "ZH:UI_LaoYu_ModOptionsRow_MoodlesInLua_LoadOrder", "Moodles In Lua bottom row was not localized")
assert(moodlesBorderOption.name == "ZH:UI_LaoYu_ModOptionsText_MoodlesInLua_MoodleBorderSet_Name", "border option name was not localized")
assert(moodlesBorderOption.tooltip == "ZH:UI_LaoYu_ModOptionsText_MoodlesInLua_MoodleBorderSet_Tooltip", "border option tooltip was not localized")
assert(moodlesIconOption.name == "ZH:UI_LaoYu_ModOptionsText_MoodlesInLua_MoodleIconSet_Name", "icon option name was not localized")
assert(moodlesIconOption.tooltip == "ZH:UI_LaoYu_ModOptionsText_MoodlesInLua_MoodleIconSet_Tooltip", "icon option tooltip was not localized")
assert(moodlesBorderOption.values[1] == "ZH:UI_LaoYu_ModOptionsValue_Common_Default", "default border value was not localized")
assert(moodlesIconOption.values[1] == "ZH:UI_LaoYu_ModOptionsValue_Common_Disabled", "disabled icon value was not localized")
assert(moodlesIconOption.values[2] == "ZH:UI_LaoYu_ModOptionsValue_Common_Default", "default icon value was not localized")

currentLanguage = "EN"
_G.LaoYuModOptionsPatchV3.refresh()
assert(carOptions.name == "More vehicle features", "title was not restored outside Chinese")
assert(titleRow.name == "Climbable Vehicles - Cars:", "title row was not restored outside Chinese")
assert(carOption.name == "Climb Up", "option name was not restored outside Chinese")
assert(comboOption.values[1] == "Descending" and comboOption.values[2] == "Ascending", "combo values were not restored")
assert(moodlesOptions.name == "Moodles In Lua", "Moodles In Lua title was not restored outside Chinese")
assert(moodlesTopRow.text == "Select custom textures for moodles", "Moodles In Lua top row was not restored")
assert(moodlesBottomRow.text == "If new packs do not appear in the list, check if they are listed under the Moodles In Lua mod in Mod Order menu", "Moodles In Lua bottom row was not restored")
assert(moodlesBorderOption.name == "Border texture pack:" and moodlesBorderOption.tooltip == "tooltip", "border option was not restored")
assert(moodlesIconOption.name == "Moodle texture pack:" and moodlesIconOption.tooltip == "tooltip", "icon option was not restored")
assert(moodlesBorderOption.values[1] == "Default", "default border value was not restored")
assert(moodlesIconOption.values[1] == "Disabled" and moodlesIconOption.values[2] == "Default", "icon values were not restored")

print("Mod options localization behavior OK")

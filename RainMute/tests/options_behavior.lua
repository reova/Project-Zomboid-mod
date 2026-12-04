local appliedMuted = nil
local enforceCount = 0
local mainMenuCallback = nil
local gameStartCallback = nil
local renderTickCallback = nil

PZAPI = {
    ModOptions = {
        Data = {}
    }
}

function PZAPI.ModOptions:create(id, name)
    local created = { id = id, name = name }
    table.insert(self.Data, created)

    function created:addComboBox(optionID, optionName, tooltip)
        local combo = {
            id = optionID,
            name = optionName,
            tooltip = tooltip,
            selected = 1,
            values = {}
        }
        function combo:addItem(name, isSelected)
            table.insert(self.values, name)
            if isSelected then
                self.selected = #self.values
            end
        end
        function combo:getValue() return self.selected end
        function combo:setValue(value)
            self.selected = value
        end
        return combo
    end

    return created
end

function PZAPI.ModOptions:load()
end

Events = {
    OnMainMenuEnter = { Add = function(callback) mainMenuCallback = callback end },
    OnGameStart = { Add = function(callback) gameStartCallback = callback end },
    OnRenderTick = { Add = function(callback) renderTickCallback = callback end }
}

RainMute = {
    Native = {
        setMuted = function(value) appliedMuted = value end,
        enforce = function() enforceCount = enforceCount + 1 end
    }
}

local loaded, loadError = pcall(function()
    dofile("Contents/mods/RainMute/42/media/lua/client/RainMute_Options.lua")
end)
if not loaded then print("options load error: " .. tostring(loadError)) end
assert(loaded, "options script loads in mocked Kahlua environment")

assert(RainMuteMod.options ~= nil, "options object is registered")
assert(RainMuteMod.rainMode ~= nil, "rain mode option is registered")
assert(#RainMuteMod.rainMode.values == 2, "rain mode has exactly two choices")
assert(RainMuteMod.rainMode.values[1] == "UI_RainMute_Original", "first choice is original rain")
assert(RainMuteMod.rainMode.values[2] == "UI_RainMute_Muted", "second choice is muted rain")
assert(RainMuteMod.rainMode.selected == 1, "default mode is original rain")
assert(appliedMuted == false, "original mode applies muted=false on load")
assert(PZAPI.ModOptions.Data[1] == RainMuteMod.options, "rain options are promoted to the top of the Mods page")
assert(mainMenuCallback ~= nil, "main-menu apply callback is registered")
assert(gameStartCallback ~= nil, "game-start status callback is registered")
assert(renderTickCallback ~= nil, "render-tick enforcement callback is registered")

-- Switching to muted applies muted=true.
RainMuteMod.rainMode:setValue(2)
RainMuteMod.rainMode.onChange(RainMuteMod.rainMode, 2)
assert(appliedMuted == true, "muted choice applies muted=true")

-- Every rendered frame re-enforces the selected state.
renderTickCallback()
renderTickCallback()
assert(enforceCount == 2, "render tick re-enforces the rain mute")

-- Switching back to original restores rain.
RainMuteMod.rainMode:setValue(1)
RainMuteMod.rainMode.onChange(RainMuteMod.rainMode, 1)
assert(appliedMuted == false, "original choice applies muted=false")

-- Missing Java bridge fails safely instead of throwing.
RainMute.Native = nil
RainMuteMod.reportedMissingNative = false
assert(not RainMuteMod.apply(), "missing Java bridge fails safely")
assert(RainMuteMod.reportedMissingNative, "missing Java bridge is reported once")

-- Replacing the bridge recovers on the next apply.
RainMute.Native = {
    setMuted = function(value) appliedMuted = value end,
    enforce = function() enforceCount = enforceCount + 1 end
}
RainMuteMod.reportedMissingNative = false
assert(RainMuteMod.apply(), "restored Java bridge applies successfully")
assert(appliedMuted == false, "restored bridge keeps the original mode")

gameStartCallback()
print("RainMute two-mode options behavior: passed")

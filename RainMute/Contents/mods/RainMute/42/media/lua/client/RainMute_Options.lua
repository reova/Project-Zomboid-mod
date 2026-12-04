-- Rain Sound Mute - Project Zomboid Build 42.20+
--
-- ZombieBuddy Java bridge keeps the vanilla FMOD rain layer muted or restores
-- it. This file only owns the two-mode option and the per-frame enforcement.

local MOD_TAG = "RainMute"
local MOD_VERSION = "1.0.0"
local OPTIONS_ID = "RainMuteB4220"
local MODE_ORIGINAL = 1
local MODE_MUTED = 2

RainMuteMod = RainMuteMod or {}
RainMuteMod.version = MOD_VERSION
RainMuteMod.reportedMissingNative = false

local options = PZAPI.ModOptions:create(OPTIONS_ID, "UI_RainMute_Title")

-- The Build 42 Mods page is one long list. Keep this single option near the top.
if PZAPI.ModOptions.Data ~= nil then
    for index, candidate in ipairs(PZAPI.ModOptions.Data) do
        if candidate == options then
            table.remove(PZAPI.ModOptions.Data, index)
            table.insert(PZAPI.ModOptions.Data, 1, options)
            break
        end
    end
end

local rainMode = options:addComboBox("RainMode", "UI_RainMute_RainMode", "UI_RainMute_RainMode_Tooltip")
rainMode:addItem("UI_RainMute_Original", true)
rainMode:addItem("UI_RainMute_Muted")

RainMuteMod.options = options
RainMuteMod.rainMode = rainMode

local function isMuted()
    return rainMode:getValue() == MODE_MUTED
end

local function native()
    if RainMute ~= nil and RainMute.Native ~= nil then
        return RainMute.Native
    end
    return nil
end

function RainMuteMod.apply()
    local javaBridge = native()
    if javaBridge == nil then
        if not RainMuteMod.reportedMissingNative then
            print("[" .. MOD_TAG .. "] ERROR: ZombieBuddy Java bridge unavailable; rain sound is left as-is")
            RainMuteMod.reportedMissingNative = true
        end
        return false
    end

    local ok, err = pcall(function()
        javaBridge.setMuted(isMuted())
    end)
    if not ok then
        if not RainMuteMod.reportedMissingNative then
            print("[" .. MOD_TAG .. "] ERROR: unable to apply rain sound mode: " .. tostring(err))
            RainMuteMod.reportedMissingNative = true
        end
        return false
    end

    return true
end

function RainMuteMod.enforce()
    local javaBridge = native()
    if javaBridge == nil then
        return
    end

    local ok, err = pcall(function()
        javaBridge.enforce()
    end)
    if not ok and not RainMuteMod.reportedMissingNative then
        print("[" .. MOD_TAG .. "] ERROR: unable to enforce rain mute: " .. tostring(err))
        RainMuteMod.reportedMissingNative = true
    end
end

rainMode.onChange = function(option, value)
    RainMuteMod.reportedMissingNative = false
    RainMuteMod.apply()
end

function options:apply()
    RainMuteMod.reportedMissingNative = false
    RainMuteMod.apply()
end

local function reportStatus()
    RainMuteMod.reportedMissingNative = false
    RainMuteMod.apply()
    local modeName = isMuted() and "muted" or "original"
    print("[" .. MOD_TAG .. "] v" .. MOD_VERSION .. " active; rain sound mode=" .. modeName)
end

PZAPI.ModOptions:load()
RainMuteMod.apply()

Events.OnMainMenuEnter.Add(RainMuteMod.apply)
Events.OnGameStart.Add(reportStatus)
Events.OnRenderTick.Add(RainMuteMod.enforce)

print("[" .. MOD_TAG .. "] Lua runtime v" .. MOD_VERSION .. " loaded")

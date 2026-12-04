local tickHandler
local gameStartHandler

Events = {
    OnTick = {
        Add = function(fn) tickHandler = fn end,
        Remove = function(fn) if tickHandler == fn then tickHandler = nil end end,
    },
    OnMainMenuEnter = { Add = function() end },
    OnGameStart = { Add = function(fn) gameStartHandler = fn end },
}

Clipboard = {
    value = nil,
    setClipboard = function(value) Clipboard.value = value end,
}

local lastModal
ISModalDialog = {
    new = function(self, x, y, width, height, message)
        local modal = {
            x = x,
            y = y,
            width = width,
            height = height,
            message = message,
            initialise = function() end,
            addToUIManager = function(value) lastModal = value end,
        }
        return modal
    end,
}

getCore = function()
    return {
        getScreenWidth = function() return 1920 end,
        getScreenHeight = function() return 1080 end,
    }
end

local translations = {
    UI_LaoYu_PZPulse_CopySuccess = "CN_COPY_SUCCESS",
    UI_LaoYu_PZPulse_CopyProton = "CN_COPY_PROTON",
    UI_LaoYu_PZPulse_CopyFailed = "CN_COPY_FAILED",
}
getText = function(key) return translations[key] or key end

dofile("../build/laoyu-lua-test/PZPulse.lua")
assert(type(tickHandler) == "function", "late-load retry was not registered")

PZ_Pulse = {
    LANG_KEYS = {},
    buildLangJs = function() return "BASE_JS" end,
    copyDashboardUrl = function() error("upstream copy function should be replaced") end,
    dashboardUrl = function() return "file:///dashboard" end,
    isProton = function() return false end,
    closeUrlModal = function() end,
    onUrlModalClick = function() end,
    tr = function(key, fallback) return translations[key] or fallback end,
}

tickHandler()
assert(tickHandler == nil, "retry should remove itself after installation")
assert(#PZ_Pulse.LANG_KEYS == 3, "browser language keys were not appended")
assert(string.find(PZ_Pulse.buildLangJs(), "UI_LaoYu_PZPulse_OpenSettings", 1, true), "browser patch missing")

PZ_Pulse.copyDashboardUrl()
assert(Clipboard.value == "file:///dashboard", "dashboard URL was not copied")
assert(lastModal and lastModal.message == "CN_COPY_SUCCESS", "copy confirmation was not localized")
assert(lastModal.width == 380 and lastModal.height == 140, "copy modal geometry changed")

local overwritten = function() end
PZ_Pulse.copyDashboardUrl = overwritten
gameStartHandler()
assert(PZ_Pulse.copyDashboardUrl ~= overwritten, "event refresh did not repair an upstream overwrite")

print("PZ Pulse localization behavior OK")

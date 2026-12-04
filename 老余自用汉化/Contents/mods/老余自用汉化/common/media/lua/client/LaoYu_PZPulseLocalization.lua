-- PZ Pulse localization compatibility for player-facing strings that are not routed through
-- the target mod's UI.json. Chinese text stays in Translate/CN/UI.json; this file is ASCII-only.

local browserPairs = {
    { "UI_LaoYu_PZPulse_OpenSettings", "Open settings" },
    { "UI_LaoYu_PZPulse_WaitingForGameData", "Waiting for game data..." },
    { "UI_LaoYu_PZPulse_HealthValue", "Health {1}" },
}

local browserPatch = [=[
(function(){
  var map=(window.PZ_LANG&&window.PZ_LANG.s)||{};
  function T(key,fallback){var v=map[key];return typeof v==='string'&&v?v:fallback;}
  function patchLaoYuPZPulse(){
    var open=document.getElementById('drawer-open');
    var openText=T('UI_LaoYu_PZPulse_OpenSettings','Open settings');
    if(open&&open.title!==openText)open.title=openText;
    var empty=document.querySelector('#grid > .empty');
    if(empty&&/^Waiting for game data/i.test(empty.textContent||''))
      empty.textContent=T('UI_LaoYu_PZPulse_WaitingForGameData','Waiting for game data...');
    var bars=document.querySelectorAll('.hp-vbar[title]');
    for(var i=0;i<bars.length;i++){
      var m=/^Health\s+(\d+)%$/.exec(bars[i].title||'');
      if(m)bars[i].title=T('UI_LaoYu_PZPulse_HealthValue','Health {1}').replace('{1}',m[1])+'%';
    }
    var stamp=document.getElementById('stamp'),sm=/^last beat\s+(.+)$/i.exec(stamp&&stamp.textContent||'');
    if(sm)stamp.textContent=T('UI_PZ_Pulse_Hint_LastBeat','Last beat: ')+sm[1];
  }
  patchLaoYuPZPulse();
  if(window.PZ_LAOYU_CN_OBSERVER)window.PZ_LAOYU_CN_OBSERVER.disconnect();
  window.PZ_LAOYU_CN_OBSERVER=new MutationObserver(patchLaoYuPZPulse);
  window.PZ_LAOYU_CN_OBSERVER.observe(document.body,{subtree:true,childList:true,characterData:true,attributes:true,attributeFilter:['title']});
})();
]=]

local function translated(PC, key, fallback)
    if type(PC.tr) == "function" then
        local ok, value = pcall(PC.tr, key, fallback)
        if ok and value ~= nil then return value end
    end
    if type(getText) == "function" then
        local ok, value = pcall(getText, key)
        if ok and value ~= nil and value ~= key then return value end
    end
    return fallback
end

local function installBrowserLocalization(PC)
    if type(PC.LANG_KEYS) == "table" and not PC.LaoYuLangKeysInstalledV2 then
        local known = {}
        for _, pair in ipairs(PC.LANG_KEYS) do known[pair[1]] = true end
        for _, pair in ipairs(browserPairs) do
            if not known[pair[1]] then PC.LANG_KEYS[#PC.LANG_KEYS + 1] = pair end
        end
        PC.LaoYuLangKeysInstalledV2 = true
    end

    local current = PC.buildLangJs
    if type(current) == "function" and current ~= PC.LaoYuBuildLangWrapperV2 then
        local previousBuildLangJs = current
        local wrapper = function(...)
            local base = previousBuildLangJs(...)
            return tostring(base or "") .. browserPatch
        end
        PC.LaoYuBuildLangWrapperV2 = wrapper
        PC.buildLangJs = wrapper
    end
end

local function installCopyDialogLocalization(PC)
    local current = PC.copyDashboardUrl
    if type(current) ~= "function" or current == PC.LaoYuCopyUrlWrapperV2 then return end

    local function dismissOnOutsideClick()
        if PC.closeUrlModal then PC.closeUrlModal() end
    end

    local wrapper = function()
        if not (Clipboard and Clipboard.setClipboard) then return end
        local url = PC.dashboardUrl and PC.dashboardUrl() or nil
        local msg
        local height = 140
        if url then
            Clipboard.setClipboard(url)
            if PC.isProton and PC.isProton() then
                msg = translated(PC, "UI_LaoYu_PZPulse_CopyProton",
                    "Dashboard URL copied, but Project Zomboid is running through Proton, so this address uses Wine's internal drives and your Linux browser cannot open it. See the note above the URL field for how to convert it.")
                height = 200
            else
                msg = translated(PC, "UI_LaoYu_PZPulse_CopySuccess",
                    "Dashboard URL copied to clipboard. Paste it into your browser's address bar (Ctrl+V), then bookmark the page.")
            end
        else
            msg = translated(PC, "UI_LaoYu_PZPulse_CopyFailed",
                "Could not work out where PZ Pulse is installed, so there's no URL to copy. Please report this.")
        end

        if PC.closeUrlModal then PC.closeUrlModal() end
        local width = 380
        local modal = ISModalDialog:new(
            getCore():getScreenWidth() / 2 - width / 2,
            getCore():getScreenHeight() / 2 - height / 2,
            width, height, msg, false, PC, PC.onUrlModalClick)
        modal.name = "PZ_Pulse_UrlModal"
        modal.onMouseDownOutside = dismissOnOutsideClick
        modal.onRightMouseDownOutside = dismissOnOutsideClick
        modal:initialise()
        modal:addToUIManager()
        PC.urlModal = modal
    end

    PC.LaoYuCopyUrlWrapperV2 = wrapper
    PC.copyDashboardUrl = wrapper
end

local function install()
    local PC = rawget(_G, "PZ_Pulse")
    if type(PC) ~= "table" then return false end
    installBrowserLocalization(PC)
    installCopyDialogLocalization(PC)
    return PC.LaoYuLangKeysInstalledV2 == true
        and type(PC.LaoYuBuildLangWrapperV2) == "function"
        and PC.buildLangJs == PC.LaoYuBuildLangWrapperV2
        and type(PC.LaoYuCopyUrlWrapperV2) == "function"
        and PC.copyDashboardUrl == PC.LaoYuCopyUrlWrapperV2
end

local function refresh()
    install()
end

install()
if Events and Events.OnMainMenuEnter then Events.OnMainMenuEnter.Add(refresh) end
if Events and Events.OnGameStart then Events.OnGameStart.Add(refresh) end

-- PZ Pulse creates some functions from event callbacks. Retry briefly so this compatibility file
-- also works when it is evaluated before the target global or before those functions exist.
if Events and Events.OnTick then
    local attempts = 0
    local function retryOnTick()
        attempts = attempts + 1
        if install() or attempts >= 600 then Events.OnTick.Remove(retryOnTick) end
    end
    Events.OnTick.Add(retryOnTick)
end

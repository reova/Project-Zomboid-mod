require "LaoYu_ViewpointAddonsData"
if LaoYuViewpointAddonsLocalization then return end
local P={ cache={}, count=0 }
LaoYuViewpointAddonsLocalization=P
local data=LaoYuQolText or {}
local haloMessages={
    ["Project Viewpoint QOL: Java bridge not loaded - check console for setup steps"]=true,
    ["Loot menu: ON"]=true,["Loot menu: OFF"]=true,
    ["Auto-Walk: ON"]=true,["Auto-Walk: OFF"]=true,
    ["Zombies nearby - slowing down"]=true,
}
local wrapped=setmetatable({}, {__mode="k"})
local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name()=="CN"
end
local function word(value)
    local key=data[value]
    return key and getText(key) or value
end
function P.text(value)
    if not chinese() or type(value)~="string" then return value end
    if P.cache[value] then return P.cache[value] end
    local result
    local key,action,body=value:match("^Press %[(.-)%] to (%a+) (.+)$")
    if key and (action=="bandage" or action=="disinfect" or action=="suture") then
        result=string.format(getText("UI_LaoYu_QOL_FirstAidPrompt"),key,word(action),word(body))
    else
        local first=value:match("^(.-) / hold: Store All$")
        local id,oldKey,newKey=value:match("^Advanced Movement conflict: moved Viewpoint (.-) from (.-) to (.+)$")
        local needed,found=value:match("^Project Viewpoint QOL disabled: needs Viewpoint (.-) %(found (.-)%)$")
        local label,count=value:match("^(Load Mag) %((%d+)%)$")
        if not label then label,count=value:match("^(Load Gun) %((%d+)%)$") end
        if first then result=word(first)..word(" / hold: Store All")
        elseif id then result=string.format(getText("UI_LaoYu_QOL_ConflictDynamic"),id,oldKey,newKey)
        elseif needed then result=string.format(getText("UI_LaoYu_QOL_VersionPinned"),needed,found)
        elseif label then result=word(label).." ("..count..")" else result=word(value) end
    end
    if P.count>=512 then P.cache={};P.count=0 end
    P.cache[value]=result;P.count=P.count+1
    return result
end
function P.hint(value)
    if not chinese() or type(value)~="string" then return value end
    local key,rest=value:match("^%[(.-)%]%s*(.*)$")
    if not key then return value end
    return "["..key.."] "..P.text(rest)
end
local lastNoticeLanguage
local function refreshNotice()
    local cn=chinese()
    if cn==lastNoticeLanguage then return end
    if type(LaoYuAddonTileNoticeText)=="function" then
        LaoYuAddonTileNoticeText(cn and getText("UI_LaoYu_TileFix_SavedPrefix") or nil)
        lastNoticeLanguage=cn
    end
end
function P.install()
    local qol=ProjectViewpointQOL
    if qol and type(qol.formatHintSuffix)=="function" and not wrapped[qol.formatHintSuffix] then
        local previous=qol.formatHintSuffix
        local function format(parts,...)
            if not chinese() or type(parts)~="table" then return previous(parts,...) end
            local display={}
            for i,value in ipairs(parts) do display[i]=P.hint(value) end
            return previous(display,...)
        end
        wrapped[format]=true;qol.formatHintSuffix=format
    end
    if qol and HaloTextHelper then
        for _,name in ipairs({"addGoodText","addBadText"}) do
            local previous=HaloTextHelper[name]
            if type(previous)=="function" and not wrapped[previous] then
                local function halo(player,text,...)
                    if haloMessages[text] or type(text)=="string" and (text:find("Advanced Movement conflict: moved Viewpoint ",1,true)==1 or text:find("Project Viewpoint QOL disabled: needs Viewpoint ",1,true)==1) then text=P.text(text) end
                    return previous(player,text,...)
                end
                wrapped[halo]=true;HaloTextHelper[name]=halo
            end
        end
    end
    if qol and ISUIElement and type(ISUIElement.drawTextCentre)=="function" and not wrapped[ISUIElement.drawTextCentre] then
        local previous=ISUIElement.drawTextCentre
        local function centre(self,text,...)
            if self.Type=="PVQOL_FirstAidHUD" then text=P.text(text) end
            return previous(self,text,...)
        end
        wrapped[centre]=true;ISUIElement.drawTextCentre=centre
    end
    if qol and ISContextMenu and type(ISContextMenu.addOption)=="function" and not wrapped[ISContextMenu.addOption] then
        local previous=ISContextMenu.addOption
        local function option(self,name,...)
            if chinese() and type(name)=="string" and type(LaoYuAddonMenuScope)=="function" then
                if data[name] or name:find(" (current)",1,true) then
                    local scope=LaoYuAddonMenuScope()
                    if scope==1 then name=P.text(name)
                    elseif scope==2 then name=name:gsub(" %(current%)$",function()return word(" (current)")end) end
                end
            end
            return previous(self,name,...)
        end
        wrapped[option]=true;ISContextMenu.addOption=option
    end
    if ViewpointTileFix and type(LaoYuAddonInstallTileNotice)=="function" then
        LaoYuAddonInstallTileNotice(refreshNotice)
        lastNoticeLanguage=nil
        refreshNotice()
    end
end
P.refreshNotice=refreshNotice
P.install()
for _,name in ipairs({"OnGameBoot","OnMainMenuEnter","OnGameStart"}) do
    if Events and Events[name] and Events[name].Add then Events[name].Add(P.install) end
end

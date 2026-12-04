if LaoYuInterfaceLocalization then return end
require "LaoYu_InterfaceData"
local P={language=nil,table=nil,weapon=setmetatable({}, {__mode="k"})}
LaoYuInterfaceLocalization=P

local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name()=="CN"
end

local function display(source,key,cn)
    return cn and getText(key) or source
end

function P.weaponDetail(value)
    local row=LaoYuInterfaceWeaponModes and LaoYuInterfaceWeaponModes[value]
    if row and chinese() then return getText(row.key) end
    return value
end

local function detailFactory(previous)
    return function(state,...)return P.weaponDetail(previous(state,...))end
end

function P.refresh(force)
    local ui=ViewpointUI
    if not (ui and ui.Text) then return end
    local cn=chinese()
    if not force and P.language==cn and P.table==ui.Text then return end
    P.language,P.table=cn,ui.Text
    for field,row in pairs(LaoYuInterfaceTextFields or {}) do
        if row.table then
            local value={}
            for name,part in pairs(row.table) do value[name]=display(part.source,part.key,cn) end
            ui.Text[field]=value
        else
            local game=row.gameKey and getTextOrNull and getTextOrNull(row.gameKey)
            ui.Text[field]=game or display(row.source,row.key,cn)
        end
    end
    local gear=ui.Inventory and ui.Inventory.Gear
    if gear then
        for _,slot in ipairs(gear.slots or {}) do
            local row=LaoYuInterfaceGearSlots[slot.id]
            if row then slot.label=display(row.source,row.key,cn) end
        end
    end
    local translations={}
    for source,key in pairs(LaoYuInterfaceConstantKeys or {}) do translations[source]=display(source,key,cn) end
    if type(LaoYuInterfaceUiConstants)=="function" then
        for role,name in pairs({skills="Skills",health="Health",inventory="Inventory"}) do
            local screen=ui.Screens and ui.Screens[name]
            if screen then LaoYuInterfaceUiConstants(screen,role,translations) end
        end
    end
    if ui.UI and ui.UI.Theme and ui.UI.Theme.resetCaches then ui.UI.Theme.resetCaches() end
    if ui.Events and ui.Events.fire then ui.Events.fire("LayoutChanged") end
end

function P.install()
    local mods=getActivatedMods and getActivatedMods()
    if not (mods and mods:contains("ViewpointUI")) then return end
    local ui=ViewpointUI
    if not ui then return end
    P.refresh(true)
    local weapon=ui.HUD and ui.HUD.Weapon
    if weapon and not P.weapon[weapon] and type(LaoYuInterfaceWeaponDetail)=="function" then
        LaoYuInterfaceWeaponDetail(weapon,detailFactory);P.weapon[weapon]=true
    end
    if not P.tickHooked and ui.Controller and type(ui.Controller.tick)=="function" then
        local previous=ui.Controller.tick
        ui.Controller.tick=function(...)P.refresh();return previous(...)end
        P.tickHooked=true
    end
end
P.install()
for _,name in ipairs({"OnGameBoot","OnMainMenuEnter","OnGameStart"}) do
    if Events and Events[name] and Events[name].Add then Events[name].Add(P.install) end
end

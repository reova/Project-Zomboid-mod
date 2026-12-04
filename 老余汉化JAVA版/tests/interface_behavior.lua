require "ViewpointUI/Main"
fire("OnGameBoot")
local originalText=ViewpointUI.Text
local source={}
for k,v in pairs(originalText)do source[k]=v end
local names={}
for _,slot in ipairs(ViewpointUI.Inventory.Gear.slots)do
    names[slot.id]={label=slot.label,locs=slot.locs}
end
local menu=PZAPI.ModOptions:getOptions("VPInterface")
assert(menu and #menu.data>0)
local values={}
for _,row in ipairs(menu.data)do if row.id and row.getValue then values[row.id]=row:getValue()end end
local calls=0
getText=function(key)calls=calls+1;return TEST_TEXT(key)end
Translator={getLanguage=function()return {name=function()return TEST_LANGUAGE_NAME end}end}
TEST_LANGUAGE_NAME="CN";TEST_LANG("CN")
getActivatedMods=function()return {contains=function(_,id)return id=="ViewpointUI"end,size=function()return 1 end,get=function()return "ViewpointUI" end}end
TEST_LOAD("LaoYu_JavaModOptionsTitles.lua")
TEST_LOAD("LaoYu_InterfaceData.lua")
local previousRequire=require
require=function(name)if name=="LaoYu_InterfaceData"then return end return previousRequire(name)end
TEST_LOAD("LaoYu_InterfaceLocalization.lua")
local P=LaoYuInterfaceLocalization
P.install();LaoYuJavaModOptionsPatchV1.refresh()
assert(originalText==ViewpointUI.Text)
local count=0
for field,row in pairs(LaoYuInterfaceTextFields)do
    if row.table then
        -- 0.10.0: charWeightTrend is a small table of three words
        for name,part in pairs(row.table)do assert(originalText[field][name]==getText(part.key),field.."."..name)end
    else
        assert(originalText[field]==getText(row.key),field)
    end
    count=count+1
end
assert(count==270)
for _,slot in ipairs(ViewpointUI.Inventory.Gear.slots)do
    local mapping=LaoYuInterfaceGearSlots[slot.id]
    assert(slot.label==getText(mapping.key) and slot.locs==names[slot.id].locs)
end
for _,row in ipairs(menu.data)do if row.id and row.getValue then assert(values[row.id]==row:getValue(),row.id)end end
local style=menu:getOption("interactStyle")
assert(style:getValue()==2)
assert(menu:getOption("uiScale"):getValue()==1.0 and menu:getOption("itemTileSize"):getValue()==1)
-- 0.9.10: the six keys live in the game's own Options > Keybinds; the new bag option replaces them on this page
for _,id in ipairs({"interactKey","cancelKey","buildKey","adminKey","quickLootTakeAllKey","quickDropKey"})do assert(menu:getOption(id)==nil,id)end
assert(menu:getOption("lootIntoBags"):getValue()==true and getText(menu:getOption("lootIntoBags").name)~="Loot into worn bags first")
-- 0.10.1: safehouse and safe zone border lines
assert(menu:getOption("zoneLines"):getValue()==true and getText(menu:getOption("zoneLines").name)~="Safehouse and safe zone borders")
for _,name in ipairs({"Viewpoint Interface","VPUI_Interact","VPUI_Cancel","VPUI_Build","VPUI_Admin","VPUI_QuickLootTakeAll","VPUI_QuickDrop","VPUI_HudLayout","VPUI_CycleLootBag"})do
    local key="UI_optionscreen_binding_"..name;assert(TEST_TEXT(key)~=key,key)
end
style:setValue(1);menu:apply();assert(ViewpointUI.Settings.interactStyle()=="hold")
style:setValue(2);menu:apply();assert(ViewpointUI.Settings.interactStyle()=="scroll")
local optionCount=0
for _,row in ipairs(menu.data)do if row.id then optionCount=optionCount+1 end end
assert(optionCount==(ViewpointUI.VERSION=="0.13.2" and 47 or 50))
print("PASS_INTERFACE_TEXT_FIELDS=270 GEAR_LABELS=21 OPTIONS="..optionCount.." VALUES_CALLBACKS_AND_TABLE_IDENTITY")

-- Render every real screen with localized text; all item/recipe data stays original.
fire("OnGameStart")
local Hub=ViewpointUI.Hub
local vehicle={getSeat=function()return -1 end,getMaxPassengers=function()return 0 end,
    getPartById=function()return nil end,getEngineQuality=function()return 80 end,
    getBatteryCharge=function()return 0.65 end,getPartCount=function()return 0 end,
    isRemovedFromWorld=function()return false end,getScript=function()return {getName=function()return "TestCar"end}end}
PLAYER.getVehicle=function()return vehicle end
for _,id in ipairs({"inventory","crafting","build","health","skills","character","vehicle","admin"})do
    Hub.open(id)
    local screen=Hub.screen()
    assert(screen and screen:getIsVisible(),id)
    if screen.render then screen:render()end
    Hub.close()
end
local skills=ViewpointUI.Screens.Skills
assert(skills~=nil)
local weapon=ViewpointUI.HUD.Weapon:new()
-- 0.10.0 builds the drawn strings in WeaponHUD:read (once per change), so drive the real read with a gun
local gun={getCurrentAmmoCount=function()return 3 end,getMaxAmmo=function()return 12 end,haveChamber=function()return true end,
    isRoundChambered=function()return true end,getFireMode=function()return "Auto" end,isJammed=function()return false end,
    getMagazineType=function()return nil end,isContainsClip=function()return true end,getDisplayName=function()return "AUTO" end,
    isAimedFirearm=function()return true end}
local shooter={getPrimaryHandItem=function()return gun end}
local instanceofBefore=instanceof;instanceof=function()return true end
weapon:read(shooter,1000)
local drawn={}
function weapon:panel()end
function weapon:place(x,y,w,h)self.width=w;self.height=h end
function weapon:textRight(text,x,y,color,font)drawn[#drawn+1]=text end
weapon.dirty=true;weapon:render()
assert(drawn[1]=="AUTO" and drawn[3]==getText("UI_LaoYu_Interface_FireMode_Auto"))
assert(weapon.state.name=="AUTO" and weapon.state.mode=="Auto" and weapon.state.loaded==3)
gun.isJammed=function()return true end;weapon:read(shooter,2000);instanceof=instanceofBefore
weapon.dirty=true;drawn={};weapon:render()
assert(drawn[3]==P.weaponDetail("JAMMED"))
assert(ViewpointUI.Screens.Admin.can(PLAYER,"some-capability")==true)
local isClientBefore,isDebugBefore=isClient,isDebugEnabled
isClient=function()return true end;isDebugEnabled=function()return false end
assert(ViewpointUI.Screens.Admin.isStaff(PLAYER)==false)
assert(ViewpointUI.Screens.Admin.can(PLAYER,"some-capability")==false)
isClient,isDebugEnabled=isClientBefore,isDebugBefore
print("PASS_INTERFACE_REAL_SCREENS_WEAPON_DETAIL_RAW_NAMES_AND_ADMIN_PERMISSIONS")

local before=calls
for i=1,600 do P.refresh()end
assert(calls==before,"cached frames read translations again")
TEST_LANGUAGE_NAME="EN";TEST_LANG("EN");P.refresh();LaoYuJavaModOptionsPatchV1.refresh()
for field,row in pairs(LaoYuInterfaceTextFields)do
    if row.table then for name,part in pairs(row.table)do assert(originalText[field][name]==part.source,field.."."..name)end
    else assert(originalText[field]==row.source,field)end
end
for _,slot in ipairs(ViewpointUI.Inventory.Gear.slots)do assert(slot.label==names[slot.id].label)end
assert(P.weaponDetail("AUTO")=="AUTO")
TEST_LANGUAGE_NAME="CN";TEST_LANG("CN");P.refresh()
assert(originalText.invEquipment==getText(LaoYuInterfaceTextFields.invEquipment.key))
assert(menu:getOption("lootIntoBags"):getValue()==true)
print("PASS_INTERFACE_LANGUAGE_SWITCH_AND_600_CACHED_FRAMES")

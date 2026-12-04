local P=LaoYuRvLocalization
assert(P and P.depth==0)
local function zh(source)local key=LaoYuRvText[source];assert(key,source);local value=getText(key);assert(value~=key,key);return value end
local function pattern(source,...)
    for _,row in ipairs(LaoYuRvPatterns)do if row[1]==source then local f=getText(row[2]);assert(f~=row[2],row[2]);return string.format(f,...)end end
    error("no pattern "..source)
end
local function cjk(text)return type(text)=="string" and string.find(text,"[^\1-\127]")~=nil end
local player=setmetatable({title="Open Kitchen sink"},{__index=__classmetatables.IsoPlayerClass.__index})
-- the wrapped hooks are installed by the file itself
-- 1. Say: every exact text, then the dynamic ones
local exact=0
for source,key in pairs(LaoYuRvText)do
    SAID={};player:Say(source);assert(SAID[1]==getText(key) and cjk(SAID[1]),source);exact=exact+1
end
local function said(value,expected)
    SAID={};local result=player:Say(value);assert(result=="said");assert(SAID[1]==expected,tostring(value).." -> "..tostring(SAID[1]))
end
said("Placed Radio. The original item is saved in this RV.",pattern("^Placed (.+)%. The original item is saved in this RV%.$",zh("Radio")))
said("Placed Table. The original item is saved in this van.",pattern("^Placed (.+)%. The original item is saved in this van%.$",zh("Table")))
said("Radio installed.",pattern("^(.+) installed%.$",zh("Radio")))
said("Your inventory could not accept the Radio.",pattern("^Your inventory could not accept the (.+)%.$",zh("Radio")))
said("Door opening.",pattern("^(.+) opening%.$",zh("Door")))
said("Curtains closing.",pattern("^(.+) closing%.$",zh("Curtains")))
said("Something the RV mods never say.","Something the RV mods never say.")
said("Open Kitchen sink","Open Kitchen sink")
SAID={};player:Say("Stand inside this RV.","tail");assert(SAID[1]==zh("Stand inside this RV."))
-- 2. menus: generic verbs only inside the RV controls
local menu=setmetatable({}, {__index=ISContextMenu})
ISContextMenu.addOption(menu,"Open Kitchen sink");assert(menu.names[1]=="Open Kitchen sink","verb outside the RV controls")
ISContextMenu.addOption(menu,"Enter Grid RV");assert(menu.names[2]==zh("Enter Grid RV"))
ISContextMenu.addOption(menu,"House batteries (85%)");assert(menu.names[3]==pattern("^House batteries %((.+)%)$","85%"))
ISContextMenu.addOption(menu,"Water tank (40 / 100 L)");assert(menu.names[4]==pattern("^Water tank %((.+) / (.+) L%)$","40","100"))
ISContextMenu.addOption(menu,"Bank: 85%");assert(menu.names[5]=="Bank: 85%","window pattern leaked into menus")
local inside=setmetatable({},{__index=ISContextMenu})
local usePlayer={title="Open Kitchen sink"}
assert(GridRVControls.use(usePlayer,inside)=="used" and P.depth==0)
assert(inside.names[1]==pattern("^Open (.+)$",zh("Kitchen sink")))
for title,expected in pairs({
    ["Close Door"]=pattern("^Close (.+)$",zh("Door")),
    ["Pick up Refrigerator"]=pattern("^Pick up (.+)$",zh("Refrigerator")),
    ["Relocate Sofa here"]=pattern("^Relocate (.+) here$",zh("Sofa")),
    ["Relocate Sofa"]=pattern("^Relocate (.+)$",zh("Sofa")),
    ["Place Chair on surface"]=pattern("^Place (.+) on surface$",zh("Chair")),
    ["Install Radio in RV"]=pattern("^Install (.+) in RV$",zh("Radio")),
    ["Tile 2,3 - Kitchen sink"]=pattern("^Tile (%d+),(%d+) %- (.+)$","2","3",zh("Kitchen sink")),
    ["Clean water: 12.5 / 15 L"]=pattern("^Clean water: (.+) / (%d+) L$","12.5","15"),
    ["Open freezer"]=zh("Open freezer"),
    ["Native item name"]="Native item name",
})do
    local m=setmetatable({},{__index=ISContextMenu});GridRVControls.use({title=title},m)
    assert(m.names[1]==expected,title.." -> "..tostring(m.names[1]))
end
local van=setmetatable({},{__index=ISContextMenu});GridVansControls.use({title="Tune to 91.2 MHz"},van)
assert(van.names[1]==pattern("^Tune to (.+)$","91.2 MHz"))
local failing=setmetatable({},{__index=ISContextMenu})
local ok=pcall(function()GridRVControls.use({title="Open Door",fail=true},failing)end)
assert(not ok and P.depth==0,"scope must unwind after an error")
local slice={}
ISRadialMenu.addSlice(slice,"House batteries (85%)");assert(slice.slices[1]==pattern("^House batteries %((.+)%)$","85%"))
-- 3. RV windows: exact texts everywhere, dynamic ones only inside the windows
local window=setmetatable({Type="GridRVBatteryUI"},{__index=ISUIElement})
local child=setmetatable({parent=window},{__index=ISUIElement})
local stranger=setmetatable({Type="OtherWindow"},{__index=ISUIElement})
window:drawText("Bank: 85%",0,0,1,1,1,1,"Small");assert(window.shown[1]==pattern("^Bank: (.+)$","85%"))
child:drawTextCentre("House battery 1");assert(child.shown[1]==pattern("^House battery (%d+)$","1"))
child:drawTextRight("Alternator: charging");assert(child.shown[2]==zh("Alternator: charging"))
stranger:drawText("Bank: 85%");assert(stranger.shown[1]=="Bank: 85%")
stranger:drawText("Refrigerator");assert(stranger.shown[2]==zh("Refrigerator"))
stranger:drawText("A text nobody translated");assert(stranger.shown[3]=="A text nobody translated")
stranger:drawText(5);assert(stranger.shown[4]==5)
-- 4. placement label
DRAWN={}
assert(getTextManager():DrawStringCentre("Small",1,2,"Placement: Table",1,1,1,1)=="drawn")
assert(DRAWN[1]==pattern("^Placement: (.+)$",zh("Table")))
getTextManager():DrawStringCentre("Small",1,2,"Kitchen sink - Right-click");assert(DRAWN[2]==pattern("^(.+) %- Right%-click$",zh("Kitchen sink")))
getTextManager():DrawStringCentre("Small",1,2,"Placement: Table \194\183 moving Chair")
assert(DRAWN[3]==pattern("^Placement: (.+)$",pattern("^(.-) %S+ moving (.+)$",zh("Table"),zh("Chair"))),DRAWN[3])
getTextManager():DrawStringCentre("Small",1,2,"FPS 59");assert(DRAWN[4]=="FPS 59")
-- 5. Viewpoint's interact menu, container tabs, drop box tooltips
EVENT_CALL("OnTick")
local harvested=ViewpointInteract.harvestVehicle({},{})
assert(harvested.title==zh("Kitchen sink") and harvested.labels[1]==zh("Open freezer") and harvested.labels[2]==pattern("^Close (.+)$",zh("Door")) and harvested.labels[3]=="Native label")
assert(ViewpointInteract.harvest({},{})==nil and P.depth==0)
local tab=ISInventoryPage.addContainerButton({}, {}, nil, "RV floor / placed items","RV floor / placed items [2,3]")
assert(tab.name==zh("RV floor / placed items") and tab.tooltip==pattern("^RV floor / placed items %[(.+)%]$","2,3"))
local box={toolTipText="Drag a car battery here",toolTipTextItem="Right click to take the battery out"}
assert(ISItemDropBox.activateToolTip(box)=="tips")
assert(ACTIVATED[1]==zh("Drag a car battery here") and ACTIVATED[2]==zh("Right click to take the battery out") and ACTIVATED[3]==nil)
assert(box.toolTipText=="Drag a car battery here" and box.toolTipTextItem=="Right click to take the battery out","drop box fields restored")
-- 6. English and repeated installation
LANG="EN"
SAID={};player:Say("Stand inside this RV.");assert(SAID[1]=="Stand inside this RV.")
local english=setmetatable({},{__index=ISContextMenu});GridRVControls.use({title="Open Kitchen sink"},english);assert(english.names[1]=="Open Kitchen sink")
ISContextMenu.addOption(english,"Enter Grid RV");assert(english.names[2]=="Enter Grid RV")
LANG="CN"
local before=ISContextMenu.addOption
EVENT_CALL("OnGameStart");EVENT_CALL("OnGameBoot");assert(ISContextMenu.addOption==before,"installing twice must not wrap again")
local again=setmetatable({},{__index=ISContextMenu});GridRVControls.use({title="Open Door"},again);assert(USES>0 and P.depth==0)
assert(again.names[1]==pattern("^Open (.+)$",zh("Door")))
-- 7. 600 cached frames
for _=1,600 do window:drawText("Bank: 85%");stranger:drawText("Refrigerator");getTextManager():DrawStringCentre("Small",1,2,"FPS 59")end
local patterns=0 for _ in ipairs(LaoYuRvPatterns)do patterns=patterns+1 end
print("PASS_RV_LOCALIZATION EXACT="..exact.." PATTERNS="..patterns.." SAY_MENUS_SLICES_WINDOWS_LABEL_INTERACT_TABS_TOOLTIPS_ENGLISH_AND_SCOPE")

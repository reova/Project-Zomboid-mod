local H=LaoYuVpHandsLocalization
assert(H and LaoYuVpHandsText and LaoYuVpHandsPatterns)
local function zh(source)local key=LaoYuVpHandsText[source];assert(key,source);local value=getText(key);assert(value~=key,key);return value end
local function cjk(text)return type(text)=="string" and string.find(text,"[^\1-\127]")~=nil end
local element=setmetatable({},{__index=ISUIElement})
local count=0
for source in pairs(LaoYuVpHandsText)do
    local before=element.shown and #element.shown or 0
    element:drawText(source);assert(element.shown[before+1]==zh(source) and cjk(element.shown[before+1]),source);count=count+1
end
-- the inventory screen upper-cases its titles before drawing them
element:drawText("VICINITY");assert(element.shown[#element.shown]==zh("Vicinity"))
element:drawTextCentre("Choose");assert(element.shown[#element.shown]==zh("Choose"))
element:drawTextRight("Take off");assert(element.shown[#element.shown]==zh("Take off"))
element:drawText("A text nobody translated");assert(element.shown[#element.shown]=="A text nobody translated")
element:drawText(7);assert(element.shown[#element.shown]==7)
local menu=setmetatable({},{__index=ISContextMenu})
ISContextMenu.addOption(menu,"Split across");assert(menu.names[1]==zh("Split across"))
ISContextMenu.addOption(menu,"Unchoose");assert(menu.names[2]==zh("Unchoose"))
local slices={}
ISRadialMenu.addSlice(slices,"Ground mode: on");assert(slices.slices[1]==zh("Ground mode: on"))
local mode=getText(LaoYuVpHandsPatterns[1][3])
ISRadialMenu.addSlice(slices,"Furniture mode: Pickup");assert(slices.slices[2]==string.format(mode,"Pickup") and cjk(slices.slices[2]))
-- 0.1.7-rc4 inventory screen: item counts, the selection footer and the filter label are built from parts
local function chinese(text,expected)assert(cjk(text) and string.find(text,expected,1,true),text)end
element:drawText("3 items");chinese(element.shown[#element.shown],"3 ")
element:drawText("12 items");chinese(element.shown[#element.shown],"12 ")
element:drawText("Filter (3)");chinese(element.shown[#element.shown],"3")
element:drawText("5 selected, 1.5 weight");chinese(element.shown[#element.shown],"1.5");assert(string.find(element.shown[#element.shown],"5",1,true))
element:drawText("12 items in the box");assert(element.shown[#element.shown]=="12 items in the box")
ISContextMenu.addOption(menu,"Add to junk");assert(menu.names[#menu.names]==zh("Add to junk"))
ISContextMenu.addOption(menu,"Remove from junk");assert(menu.names[#menu.names]==zh("Remove from junk"))
-- halo notices and the multi-capture patterns of the QOL family
HALO={}
HaloTextHelper={addGoodText=function(player,text)HALO[#HALO+1]=text end,addBadText=function(player,text)HALO[#HALO+1]=text end}
LaoYuVpHandsLocalization.install()
HaloTextHelper.addBadText({}, "Cannot place here");assert(HALO[1]==zh("Cannot place here"))
HaloTextHelper.addGoodText({}, "Placement failed: tile busy");assert(string.find(HALO[2],"tile busy",1,true) and cjk(HALO[2]))
HaloTextHelper.addGoodText({}, "Place with LMB, cancel with RMB, rotate with R, change surface with ]/[.")
assert(string.find(HALO[3],"LMB",1,true) and string.find(HALO[3],"[",1,true) and cjk(HALO[3]) and not string.find(HALO[3],"cancel with",1,true))
HaloTextHelper.addGoodText({}, "Something else entirely");assert(HALO[4]=="Something else entirely")
LANG="EN"
element:drawText("Vicinity");assert(element.shown[#element.shown]=="Vicinity")
ISRadialMenu.addSlice(slices,"Furniture mode: Pickup");assert(slices.slices[3]=="Furniture mode: Pickup")
LANG="CN"
element:drawText("Vicinity");assert(element.shown[#element.shown]==zh("Vicinity"),"language back to Chinese")
for _=1,600 do element:drawText("Vicinity");element:drawText("Rows 12")end
print("PASS_VPHANDS_LOCALIZATION TEXTS="..count.." DRAW_MENU_RADIAL_UPPERCASE_ENGLISH_AND_CACHE")

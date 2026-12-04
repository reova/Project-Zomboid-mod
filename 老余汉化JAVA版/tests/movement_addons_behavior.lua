local P=LaoYuMovementAddonsLocalization
LaoYuJavaModOptionsPatchV1.refresh();P.install()
for _,id in ipairs({"ViewpointSourceMovement","ProjectViewpointParkour"}) do
    local page=PZAPI.ModOptions:getOptions(id)
    assert(getText(page.name)==getText("UI_LaoYu_ModOptionsTitle_"..id))
    for _,row in ipairs(page.data) do
        if row.id then assert(getText(row.name)==getText("UI_LaoYu_ModOptionsText_"..id.."_"..row.id.."_Name"),row.id) end
    end
end
local source=PZAPI.ModOptions:getOptions("ViewpointSourceMovement")
assert(source:getOption("toggleKey"):getValue()==66 and source:getOption("jumpKey"):getValue()==57)
assert(source:getOption("enabled"):getValue()==true and source:getOption("wheelJump"):getValue()==false)
EVENT_CALL("OnGameStart")
assert(LAST_NOTE and not LAST_NOTE:find("Source movement:",1,true) and LAST_NOTE:find("SPACE",1,true),"jump conflict notice: "..tostring(LAST_NOTE))
source:getOption("speedHud"):setValue(true);source:getOption("debugHud"):setValue(true)
DRAWN={};EVENT_CALL("OnPostUIDraw")
assert(#DRAWN==2 and DRAWN[1].text==P.text("14.7 tiles/s") and DRAWN[1].text~="14.7 tiles/s","speed HUD: "..tostring(#DRAWN).." "..tostring(DRAWN[1] and DRAWN[1].text))
assert(DRAWN[1].font=="Medium" and DRAWN[1].x==1800 and DRAWN[1].y==60)
assert(DRAWN[2].text~=RAW_STATUS() and SourceMove_status==RAW_STATUS and RAW_STATUS()=="Source movement: no player")
assert(DRAWN[1].r==1 and DRAWN[1].g==1 and DRAWN[1].b==1 and DRAWN[1].a==1)
LAST_NOTE=nil;EVENT_CALL("OnKeyPressed",66)
assert(source:getOption("enabled"):getValue()==false and LAST_NOTE and LAST_NOTE~="Source movement OFF")
local parkour=PZAPI.ModOptions:getOptions("ProjectViewpointParkour")
assert(parkour:getOption("slideKey"):getValue()==46 and parkour:getOption("jumpKey"):getValue()==57)
assert(parkour:getOption("crosshair")==nil)
local combo={};local a,b,c=ISComboBox.drawText(combo,"Viewpoint Third Person")
assert(combo.drawn~="Viewpoint Third Person" and a==4 and b==false and c=="tail")
ISComboBoxPopup.drawText(combo,"Viewpoint Third Person");assert(combo.drawn~="Viewpoint Third Person")
ISComboBox.drawText(combo,"Other preset");assert(combo.drawn=="Other preset")
local wheel={playerNum=0,slices={}}
function wheel:addSlice(label,icon,action)self.slices[#self.slices+1]={label=label,icon=icon,action=action}end
ISBackButtonWheel.addCommands(wheel)
assert(#wheel.slices==3 and wheel.slices[3].label~="Swap shoulder","radial: "..tostring(wheel.slices[3] and wheel.slices[3].label))
assert(Viewpoint.Keys.label("thirdPersonCamera.keys.swapShoulder")=="Swap shoulder")
wheel.slices[3].action();assert(PAD_ID=="thirdPersonCamera.keys.swapShoulder")
HaloTextHelper.addGoodText(nil,"Parkour level 4 - Sliding unlocked - Roll landing unlocked")
assert(HALO_TEXT:find("4",1,true) and not HALO_TEXT:find("unlocked",1,true))
HaloTextHelper.addGoodText(nil,"Unrelated message");assert(HALO_TEXT=="Unrelated message")
TEST_LANGUAGE("EN");LaoYuJavaModOptionsPatchV1.refresh();P.install()
DRAWN={};EVENT_CALL("OnPostUIDraw")
assert(DRAWN[1].text=="14.7 tiles/s" and DRAWN[2].text==RAW_STATUS())
ISComboBox.drawText(combo,"Viewpoint Third Person");assert(combo.drawn=="Viewpoint Third Person")
HaloTextHelper.addGoodText(nil,"Parkour level 4 - Sliding unlocked");assert(HALO_TEXT=="Parkour level 4 - Sliding unlocked")
assert(source:getOption("jumpKey").name=="Source jump" and source:getOption("jumpKey"):getValue()==57)
assert(parkour:getOption("wallLogKey")==nil)
assert(parkour:getOption("crosshair")==nil)
TEST_LANGUAGE("CN");LaoYuJavaModOptionsPatchV1.refresh();P.install()
local status=SourceMove_status
local sample="Source movement ON (waiting for server) | owned=true state=walk grounded=true\nspeed 4.20 tiles/s (~220 u/s) | z=0.000 vz=0.00\njump key 57 down=false\nlearned max  sneak 1.00  walk 2.00  run 3.00  sprint 4.00\nfloor: road\nahead: solid"
SourceMove_status=function()return sample end
DRAWN={};EVENT_CALL("OnPostUIDraw")
local lineIndex=2
for line in string.gmatch(sample,"[^\n]+")do
    assert(DRAWN[lineIndex].text==P.text(line));lineIndex=lineIndex+1
end
assert(not DRAWN[4].text:find("jump key",1,true))
assert(SourceMove_status()==sample and DRAWN[4].text:find("57",1,true))
SourceMove_status=status
isClient=function()return true end
EVENT_CALL("OnGameStart");TEST_NOW=32000;LAST_NOTE=nil;EVENT_CALL("OnTick")
assert(SENT_COMMAND.command=="hello" and LAST_NOTE==P.text("Source movement: no answer from the server yet, off until it answers"))
assert(LAST_NOTE~="Source movement: no answer from the server yet, off until it answers")
EVENT_CALL("OnServerCommand","other-mod")
isClient=function()return false end
print("PASS_SOURCE_NEW_STATUS_LINE_AND_REAL_MULTIPLAYER_WAIT_NOTICE")
print("PASS_MOVEMENT_REAL_LUA_OPTIONS=15 CALLBACKS_VALUES_NATIVE_STATUS_AND_LANGUAGE")
print("PASS_MOVEMENT_SCOPED_HUD_HALO_RADIAL_AND_PRESET_DISPLAY")

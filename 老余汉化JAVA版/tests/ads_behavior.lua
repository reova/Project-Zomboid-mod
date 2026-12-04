local L=LaoYuADSLocalization
-- ADS 1.7.4+: the Settings > Mods page is only the fallback and is built at game boot; 1.8.0 moved the six keys to the game's own Keybinds; 1.8.7 added the steady-aim options (its key is a seventh Keybinds line); 1.9.1 added weapon rest and bipods (the Bipod key is an eighth Keybinds line).
EVENT_CALL("OnGameBoot")
LaoYuJavaModOptionsPatchV1.refresh();L.install()
local page=PZAPI.ModOptions:getOptions("ProjectViewpointADS")
assert(getText(page.name)==getText("UI_LaoYu_ModOptionsTitle_ProjectViewpointADS"))
local count=0
for _,row in ipairs(page.data) do
    if row.id then count=count+1;assert(getText(row.name)==getText("UI_LaoYu_ModOptionsText_ProjectViewpointADS_"..row.id.."_Name"),row.id)end
end
assert(count==39)
assert(page:getOption('rest'):getValue()==true and page:getOption('bipodAuto'):getValue()==true)
for _,word in ipairs({'PRONE','RESTED','BIPOD','window sill','low wall / fence'}) do assert(L.text(word)~=word,word) end
assert(page:getOption("steady"):getValue()==true and page:getOption("steadyZoom"):getValue()==1.2 and page:getOption("steadyKey")==nil)
assert(page:getOption("mode")==nil and page:getOption("adsControl"):getValue()==4)
assert(page:getOption("adsControl").options[4]=="DayZ: click right mouse = sights, hold = hip fire")
for _,id in ipairs({"key","zoomInKey","zoomOutKey","zeroUpKey","zeroDownKey","calibKey"}) do assert(page:getOption(id)==nil,id) end
assert(page:getOption("speed").min==0.5 and page:getOption("speed").max==2 and page:getOption("speed").step==0.05)
assert(page:getOption("pipQuality"):getValue()==2 and page:getOption("pipQuality").options[2]=="Mid (default)")
PVADS.applySettings()
assert(ADS_RAW_LOG=="ADS control: 4 = DayZ: click right mouse = sights, hold = hip fire")
assert(JAVA_SETTINGS.pipQuality==1 and JAVA_SETTINGS.presenceStart==0.08)
page:getOption("pipQuality"):setValue(1);page:getOption("presenceStart"):setValue(12);page:getOption("adsControl"):setValue(2)
PVADS.applySettings();assert(JAVA_SETTINGS.pipQuality==2 and JAVA_SETTINGS.presenceStart==0.12 and PVADS.Settings.mode==2)
PVADS.Calibrator.toggle();local w=PVADS.Calibrator.window
assert(w and #w.rows==22)
local snippet=PVADS.Calibrator.snippet()
assert(snippet:find('PVADS.RegisterWeaponOpticOverride("Base.TestGun", "Base.TestScope"',1,true))
w:onCopy();assert(CLIPBOARD==snippet and w.message=="Copied: "..snippet)
assert(L.text(w.message):sub(-#snippet)==snippet)
w:onSave();assert(SAVED_PATH=="PVADS_UserProfiles.txt" and SAVED_TEXT:find("weapon|optic=>key=value",1,true))
assert(SAVED_TEXT:find("Base.TestGun|Base.TestScope=>adjX=0.00100;",1,true))
assert(w.message=="Saved: weapons to Zomboid/Lua/PVADS_UserProfiles.txt, optics to ?" and L.text(w.message):find("PVADS_UserProfiles.txt",1,true) and L.text(w.message)~=w.message)
local label="ReflexS2_Sight on mount reddot (gun model AK47)"
for _,source in ipairs({"Reset "..label.." (Undo brings it back; Save to keep)","Undone: last change to pipZoom (Save to keep)","Nothing to undo","Save failed (optics)","Save failed (weapons)",
    "Calibrating optic: "..label.." (every gun that mounts it)","Calibrating iron sights / weapon: Base.TestGun","optic values from: your optic calibration","optic values from: shipped optic",
    "optic values from: this gun's own calibration","optic values from: measured / weapon values","unsaved changes - press Save","Undo","Reticle roll","PiP corner (dots)","PiP height (dots)"}) do
    local shown=L.text(source);assert(shown~=source,source)
    for _,kept in ipairs({"ReflexS2_Sight","reddot","AK47","pipZoom","Base.TestGun"}) do if source:find(kept,1,true) then assert(shown:find(kept,1,true),source) end end
end
w:onHold();assert(PVADS.Controller.forceADS==true and w.btnHold.title==L.text("Release"))
w:onFine();assert(PVADS.Calibrator.stepLevel==3 and w.btnFine.title==L.text("Step x0.2"))
local row=w.rows[1];assert(row.f.key=="adjX" and row.f.label=="Sight X")
row.entry:setText("0.00300");w:applyTyped(row.entry)
assert(PVADS.User["Base.TestGun|Base.TestScope"].adjX==0.003 and row.f.key=="adjX")
row.entry:setText("bad = 99");w:applyTyped(row.entry)
assert(w.message=="Not a number for Sight X: 'bad = 99'" and L.text(w.message):find("bad = 99",1,true))
UI_DRAW={};w:render();assert(UI_DRAW[1].text~=w.title and w.title=="Project Viewpoint - ADS calibrator")
local labels={};for _,record in ipairs(UI_DRAW)do labels[record.text]=true end
assert(labels[L.text("Sight X")] and not labels["Sight X"])
local overlay=setmetatable({width=1280,height=720},{__index=PVADSOverlay})
UI_DRAW={};UI_MEASURE={};overlay:drawScopeHud()
assert(#UI_DRAW==1 and UI_DRAW[1].text~="4x   Zero 100m")
assert(UI_MEASURE[1]==UI_DRAW[1].text,"HUD measured and drawn strings differ")
assert(PVADS.Scope.hud().zero=="100m" and PVADS.Scope.hud().zoom=="4x")
UI_DRAW={};overlay:drawPresenceDebug()
assert(#UI_DRAW==3 and UI_DRAW[1].text~=string.format("Weapon presence: amount %.2f  view block %.2f  sight %s",0.3,0.2,"free"))
local raw=PVADS_probe();w:onProbe();assert(w.message==raw and L.text(raw)~=raw and L.text(raw):find("GunModel",1,true))
local warning="Project Viewpoint ADS: another aiming mod is enabled (see console). Sights may not line up."
local a,b,c=HaloTextHelper.addText(nil,warning);assert(HALO_TEXT==L.text(warning) and a==5 and b==false and c=="tail")
HaloTextHelper.addText(nil,"Unrelated notice");assert(HALO_TEXT=="Unrelated notice")
local outside={};ISPanel.drawText(outside,"Sight X",0,0);assert(UI_DRAW[#UI_DRAW].text=="Sight X")
TEST_LANGUAGE("EN");LaoYuJavaModOptionsPatchV1.refresh();UI_DRAW={};w:render()
assert(w.btnHold.title=="Release" and w.btnFine.title=="Step x0.2")
assert(page.name=="Project Viewpoint ADS" and page:getOption("adsControl").options[4]=="DayZ: click right mouse = sights, hold = hip fire")
assert(PVADS.Calibrator.snippet():find('PVADS.RegisterWeaponOpticOverride(',1,true))
assert(L.text(warning)==warning)
TEST_LANGUAGE("CN");UI_DRAW={};w:render();assert(w.btnHold.title==L.text("Release"))
print("PASS_REAL_ADS_OPTIONS=39 COMBO_VALUES=11 SLIDERS_QUALITY_CM_CONVERSION_AND_CALLBACKS_KEYS_IN_GAME_KEYBINDS")
print("PASS_REAL_ADS_CALIBRATION_FIELDS=22 SAVE_FORMAT_CLIPBOARD_RAW_PROBE_UNDO_MESSAGES_AND_LANGUAGE")
print("PASS_ADS_SCOPED_HUD_MEASUREMENT_CALIBRATION_DRAW_AND_CONFLICT_NOTICE")

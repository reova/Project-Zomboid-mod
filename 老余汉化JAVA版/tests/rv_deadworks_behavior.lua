local P=LaoYuRvLocalization
local nomad=DWVF.profiles["Base.GridRV"]
local dale=DWVF.profiles["Base.DaleChieftainRV"]
assert(nomad and dale)
assert(nomad.anims[1].title==getText("IGUI_GridRV_EntryDoor"))
assert(nomad.seats[1].title==getText("IGUI_GridRV_DriverSeat"))
assert(nomad.anims[1].id=="entry" and nomad.parts.anim=="GRAnim" and nomad.floor==0.70)
assert(dale.models and dale.noun and dale.parts.anim)
local enabled=false
getActivatedMods=function()return {contains=function(_,id)return enabled and id=="DeadWorksNomadRV"end}end
P.install()
local legacy=getText("IGUI_GridRV_BackupNotice")
enabled=true;P.install()
assert(getText("IGUI_GridRV_BackupNotice")==getText("UI_LaoYu_DeadWorks_IGUI_GridRV_BackupNotice"))
assert(getText("IGUI_GridRV_BackupNotice")~=legacy)
assert(getText("Tooltip_item_GridRVArmourManual")==getText("UI_LaoYu_DeadWorks_Tooltip_item_GridRVArmourManual"))
enabled=false;P.install();assert(getText("IGUI_GridRV_BackupNotice")==legacy)
local rawKey="IGUI_DWVF_Vehicle"
assert(getText(rawKey)~=rawKey)
local water={Type="DWVFWaterTank"};setmetatable(water,{__index=ISUIElement})
water:drawText("12.5 / 100 L");assert(water.shown[1]=="12.5 / 100 "..getText("UI_LaoYu_Rv_P29"):sub(-1))
local outside={Type="OtherWindow"};setmetatable(outside,{__index=ISUIElement})
outside:drawText("12.5 / 100 L");assert(outside.shown[1]=="12.5 / 100 L")
LANG="EN";enabled=true;P.install()
assert(getText("IGUI_GridRV_BackupNotice")==legacy)
LANG="CN";enabled=false;P.install()
print("PASS_DEADWORKS_REAL_PROFILES_NATIVE_KEYS_BRANCHES_WATER_UNITS_AND_RAW_DATA")

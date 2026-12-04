local P=LaoYuViewpointAddonsLocalization
LaoYuJavaModOptionsPatchV1.refresh();P.install()
local page=PZAPI.ModOptions:getOptions("ProjectViewpointQOL")
assert(getText(page.name)==getText("UI_LaoYu_ModOptionsTitle_ProjectViewpointQOL"))
-- QOL_BUILD names the QOL sub-mod under test: Legacy 0.1.6 (stable Viewpoint) or the 0.1.7 build.
-- The Legacy page can word a few options differently: those carry a "legacy" variant key
local core=QOL_BUILD=="ProjectViewpointQOL"
local function expected(id,field)
    local variantKey="UI_LaoYu_ModOptionsText_ProjectViewpointQOL_"..id.."_legacy_"..field
    local variant=getText(variantKey)
    if not core and variant~=variantKey then return variant,true end
    return getText("UI_LaoYu_ModOptionsText_ProjectViewpointQOL_"..id.."_"..field)
end
local fields,variants=0,0
for _,row in ipairs(page.data) do
    if row.id then
        fields=fields+1
        local name,nameVariant=expected(row.id,"Name")
        local tip,tipVariant=expected(row.id,"Tooltip")
        assert(getText(row.name)==name,row.id)
        assert(row.tooltip==tip,row.id)
        if nameVariant or tipVariant then variants=variants+1 end
    end
end
assert(fields==(core and 53 or 58) and variants==(core and 0 or 5),fields.."/"..variants)
if core then
    assert(ProjectViewpointQOLOptions.registerViewpoint())
    local native=0
    for id in pairs(NATIVE_SETTINGS) do native=native+1;assert(id:sub(1,4)=="qol.") end
    assert(native==49,native)
    print("PASS_QOL_CORE_0_1_7_OPTIONS=53 NATIVE=49 NAMES_TOOLTIPS_AND_TITLE_MAPPED")
    do return end
end
assert(page:getOption("thirdPersonStrafe"):getValue()==false and getText(page:getOption("thirdPersonStrafe").name)~="Third-person strafing")
assert(page:getOption("equipKey"):getValue()==34 and page:getOption("autoWalkModifierKey"):getValue()==184)
assert(page:getOption("hotbarModifierKey"):getValue()==42)
assert(page:getOption("firstAidKey"):getValue()==34 and page:getOption("ammoKey"):getValue()==34)
assert(page:getOption("enableNotifications"):getValue()==true)
assert(page:getOption("autoWalkZombieRadius"):getValue()==10 and page:getOption("autoWalkZombieRadius").min==3
    and page:getOption("autoWalkZombieRadius").max==30 and page:getOption("autoWalkZombieRadius").step==1)
assert(page:getOption("storeAllKey"):getValue()==0 and page:getOption("fastForwardWhileMoving"):getValue()==false)
assert(page:getOption("zoomStep").min==1 and page:getOption("zoomStep").max==20 and page:getOption("zoomStep").step==1)
assert(page:getOption("thirdPersonZoomStep").min==0.05 and page:getOption("thirdPersonZoomStep").max==0.5 and page:getOption("thirdPersonZoomStep").step==0.05)
assert(ProjectViewpointQOLOptions.registerViewpoint())
local native=0
for id,row in pairs(NATIVE_SETTINGS) do
    native=native+1;assert(id:sub(1,4)=="qol.")
end
assert(native==54)
ProjectViewpointQOLOptions.pullFromViewpoint() -- first sync; 0.1.7 applies the shared Item Action key only on later changes
NATIVE_SETTINGS["qol.zoomStep"].value=7
NATIVE_SETTINGS["qol.itemActionKey"].value=78
ProjectViewpointQOLOptions.pullFromViewpoint()
assert(page:getOption("zoomStep"):getValue()==7 and ProjectViewpointQOLOptions.itemActionKey==78) -- the shared row drives the five actions without touching the split Mod Options rows
assert(ProjectViewpointQOLOptions.zoomStep==7 and ProjectViewpointQOLOptions.equipKey==78)
local original={"[R] Load Mag (12)","[[] Store All","[V] -> MyBag_17"}
local shown=ProjectViewpointQOL.formatHintSuffix(original)
assert(shown:find(getText("UI_LaoYu_QOL_0149"),1,true) and shown:find("12",1,true))
assert(shown:find("MyBag_17",1,true) and original[1]=="[R] Load Mag (12)")
local held=P.hint("[;] All Containers / hold: Store All")
assert(held:find(getText("UI_LaoYu_QOL_0159"),1,true) and held:find(getText("UI_LaoYu_QOL_0399"),1,true))
local expected=string.format(getText("UI_LaoYu_QOL_FirstAidPrompt"),"U",getText("UI_LaoYu_QOL_0107"),getText("UI_LaoYu_QOL_0110"))
assert(P.text("Press [U] to bandage wound")==expected)
local before=TEXT_CALLS
for i=1,600 do assert(P.text("Press [U] to bandage wound")==expected) end
assert(TEXT_CALLS==before)
local hud={Type="PVQOL_FirstAidHUD"}
local a,b,c=ISUIElement.drawTextCentre(hud,"Press [U] to bandage wound")
assert(hud.shown==expected and a==8 and b==false and c=="tail")
local foreign={Type="ForeignHUD"}
ISUIElement.drawTextCentre(foreign,"Press [U] to bandage wound")
assert(foreign.shown=="Press [U] to bandage wound")
HaloTextHelper.addBadText(nil,"Auto-Walk: OFF");assert(HALO_TEXT==getText("UI_LaoYu_QOL_0123"))
HaloTextHelper.addBadText(nil,"Equip");assert(HALO_TEXT=="Equip")
HaloTextHelper.addBadText(nil,"Project Viewpoint QOL disabled: needs Viewpoint 0.1.6 (found 0.1.7)")
assert(HALO_TEXT~="Project Viewpoint QOL disabled: needs Viewpoint 0.1.6 (found 0.1.7)" and HALO_TEXT:find("0.1.6",1,true) and HALO_TEXT:find("0.1.7",1,true))
local roof=PZAPI.ModOptions:getOptions("ViewpointTileFix")
assert(roof:getOption("completeRoofs"):getValue()==true and roof:getOption("inspect"):getValue()==0)
assert(roof:getOption("completeRoofs").name==getText("UI_LaoYu_ModOptionsText_ViewpointTileFix_completeRoofs_Name"))
local build=PZAPI.ModOptions:getOptions("Construction1PViewpoint")
assert(build:getOption("reach"):getValue()==3 and build:getOption("reach").step==0.5)
assert(build:getOption("nextFurniture"):getValue()==49 and build:getOption("pickup"):getValue()==65)
assert(build:getOption("place"):getValue()==66 and build:getOption("turn"):getValue()==67 and build:getOption("menu"):getValue()==68)
local a,b,c=MainOptions.addModOptionsPanel({});assert(a==3 and b==false and c=="tail")
LANG="EN";LaoYuJavaModOptionsPatchV1.refresh();P.refreshNotice()
assert(page.name=="Project Viewpoint QOL" and page:getOption("equipKey").name=="Equip Hotkey")
assert(P.text("Press [U] to bandage wound")=="Press [U] to bandage wound")
assert(ProjectViewpointQOL.formatHintSuffix(original):find("Load Mag",1,true))
LANG="CN";LaoYuJavaModOptionsPatchV1.refresh();P.refreshNotice()
print("PASS_REAL_VIEWPOINT_ADDON_OPTIONS=67 QOL_NATIVE=54 VALUES_KEYS_SLIDERS_LANGUAGE_AND_CALLBACKS")
print("PASS_QOL_HINTS_HUD_HALO_SCOPE_AND_600_CACHED_DISPLAY_CALLS")

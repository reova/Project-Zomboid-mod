local originalAssert, checks=assert,0
assert=function(value,message)checks=checks+1;return originalAssert(value,message or ("VAT check "..tostring(checks)))end
local options=PZAPI.ModOptions.Data[1]
assert(options.modOptionsID=="ViewpointAdvancedThrowables")
LaoYuJavaModOptionsPatchV1.refresh()
assert(options.name=="UI_LaoYu_ModOptionsTitle_ViewpointAdvancedThrowables","native ModOptions title key")
assert(#options.data==20,"option/group count changed")
for _,row in ipairs(options.data)do
    if row.type=="title" then assert(not row.name:find("[A-Za-z]"),"untranslated group")end
end
assert(options:getOption("previewMode").values[3]==getText("UI_LaoYu_VAT_Combo_previewMode_Full"))
assert(options:getOption("effectQuality").values[2]==getText("UI_LaoYu_VAT_Combo_effectQuality_Normal"))
options.apply()
assert(VAT.Config.client.previewMode==3 and VAT.Config.client.effectQuality==2,"dropdown save indices changed")
assert(VAT.Config.client.keyThrow==34 and VAT.Config.client.keyCook==78,"key binding values changed")
assert(VAT.Config.client.attackThrows==true and VAT.Config.client.debugDraw==false,"boolean values changed")
local P=LaoYuAdvancedThrowablesLocalization
local original="state=charging charge=0.50 mode=overhand live=2"
local a,b,c=VATOverlay:drawText(original,0,0)
assert(a==8 and b==false and c=="tail","draw result changed")
assert(VATOverlay.shown:find("charging",1,true) and VATOverlay.shown:find("0.50",1,true) and VATOverlay.shown:find("overhand",1,true),"debug technical data changed")
assert(VATOverlay.shown~=original,"debug labels not translated")
assert(P.translate("held Base.BeerCan: not throwable"):find("Base.BeerCan",1,true),"item ID changed")
local originalDraw=VATOverlay.drawText
VATOverlay.drawText=function(self,...)return originalDraw(self,...)end
P.install();VATOverlay:drawText(original)
LANG="EN";LaoYuJavaModOptionsPatchV1.refresh()
assert(options.name=="Viewpoint - Advanced Throwables")
assert(options:getOption("previewMode").values[3]=="Full")
assert(options:getOption("attackThrows").name=="Attack button throws grenades and other throwables")
VATOverlay:drawText(original);assert(VATOverlay.shown==original)
LANG="CN";LaoYuJavaModOptionsPatchV1.refresh();options.apply()
assert(VAT.Config.client.previewMode==3 and VAT.Config.client.keyThrow==34)
local foreign=PZAPI.ModOptions:create("OtherMod","Other mod")
foreign:addTitle("Throwing");LaoYuJavaModOptionsPatchV1.refresh()
assert(foreign.name=="Other mod" and foreign.data[1].name=="Throwing","other mod affected")
print("PASS_REAL_ADVANCED_THROWABLES_OPTIONS_VALUES_KEYS_LANGUAGE_AND_DEBUG_SCOPE")

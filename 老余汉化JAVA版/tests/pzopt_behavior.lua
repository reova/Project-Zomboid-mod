local originalAssert=assert
local check=0
assert=function(value,message)check=check+1;return originalAssert(value,message or ("PZ test check "..tostring(check)))end
local P=LaoYuPzoptLocalization
assert(P.translate("PERFORMANCE")==P.translate("Performance"))
assert(P.translate("VISUALS")==P.translate("Visuals"))
assert(P.translate("TOOLS")==P.translate("Tools"))
assert(P.translate("Show 15 more settings (Advanced view)")==string.format(getText("UI_LaoYu_Pzopt_Dynamic_ShowMore"),"15",P.translate("Advanced")))
assert(P.translate('3 settings match "gpu cache", best first')==string.format(getText("UI_LaoYu_Pzopt_Dynamic_MatchPlural"),"3","gpu cache"))
assert(P.translate("70 settings in 6 subcategories")==string.format(getText("UI_LaoYu_Pzopt_Dynamic_CategoryCount"),"70","6"))
assert(P.search(CN_QUERY)=="lighting")
assert(P.search("gpu cache")=="gpu cache")
assert(P.search(CN_QUERY.." "..getText("UI_LaoYu_Pzopt_Search_cache"))=="lighting cache")
local originalCreate=MainOptions.create
P.install();assert(MainOptions.create==originalCreate,"changed deferred-build identity")
local options=MainOptions.instance
local search=TEST_ELEMENT({getText=function()return CN_QUERY end,prerender=function(self)self.searched=self:getText()end,
    render=function(self)self.typed=self:getText()end})
options.pzoptSearch={entry=search};P.prepare(options)
search:prerender();search:render();assert(search.searched=="lighting" and search.typed==CN_QUERY)
local other=TEST_ELEMENT()
other:drawText("Visuals",0,0,1,1,1,1,UIFont.CodeSmall)
assert(other.shown=="Visuals" and other.shownFont==UIFont.CodeSmall)
local label=TEST_ELEMENT()
options.pzoptPanel:addChild(label)
label:drawText("Visuals",0,0,1,1,1,1,UIFont.CodeSmall)
assert(label.shown~="Visuals" and label.shownFont==UIFont.Small)
local menuList=setmetatable({Type="PzoptMenuList"},{__index=ISUIElement})
menuList:drawText("Visuals",0,0,1,1,1,1,UIFont.CodeSmall)
assert(menuList.shown~="Visuals" and menuList.shownFont==UIFont.Small,"main-menu screen not scoped")
local menuItem=TEST_ELEMENT();MainScreen={instance={pzoptMenuOption=menuItem}}
menuItem:drawText("Visuals",0,0,1,1,1,1,UIFont.CodeSmall)
assert(menuItem.shown~="Visuals","main-menu item not scoped");MainScreen=nil
local before=TEXT_CALLS
for i=1,600 do label:drawText("Visuals",0,0,1,1,1,1,UIFont.CodeSmall) end
assert(TEXT_CALLS==before,"cached text queried again")
assert(P.translate("zombie.render.Default.update")=="zombie.render.Default.update")
assert(P.translate("C:\\Users\\Default\\Low\\options.ini")=="C:\\Users\\Default\\Low\\options.ini")
assert(P.translate('powershell.exe -File "C:\\Default\\install.ps1"')=='powershell.exe -File "C:\\Default\\install.ps1"')
local quality=TEST_ELEMENT({options={"quality","ultra"},selected=2})
local option=GameOption:new("pzopt.upscalerQuality",quality)
assert(option.name=="pzopt.upscalerQuality" and quality.options[2]=="ultra")
local ultraPerformance=getText("UI_LaoYu_Pzopt_UltraPerformance")
local ultraLevel=getText(LaoYuPzoptData["ultra"].key)
assert(P.translate("ultra",quality)==ultraPerformance)
assert(P.translate("ultra")==ultraLevel)
local popup=setmetatable({parentCombo=quality},{__index=function(_,key)return ISComboBoxPopup[key] or ISUIElement[key] end})
popup:render();assert(popup.shown==ultraPerformance)
popup.parentCombo={options={"ultra"},selected=1};popup:render();assert(popup.shown=="ultra","shared dropdown leaked")
options.tabs:onActivateView();assert(ACTIVATIONS==1,"activation callback invoked twice")
local a,b,c=options:toUI();assert(a==2 and b==false and c=="tail","lost multiple return values")
local preview=setmetatable({},{__index=function(_,key)return PzoptPreview[key] or ISUIElement[key] end})
preview:render();assert(preview.shown~="Visuals" and TM.measured==preview.shown and TM.measuredFont==UIFont.Small)
local rich=setmetatable({text="Visuals",defaultFont=UIFont.CodeSmall,parent=label},{__index=ISRichTextPanel})
options.pzoptPanel:addChild(rich)
local a,b,c=rich:paginate();assert(a==9 and b==false and c=="tail")
assert(rich.text=="Visuals" and rich.parsed~="Visuals" and rich.defaultFont==UIFont.CodeSmall and rich.parsedFont==UIFont.Small)
for source,entry in pairs(LaoYuPzoptData) do
    if source:find("findings-low-end-mode",1,true) then
        local broken=source:gsub("%S+",function(w)
            if #w<=32 or w:sub(1,1)=="<" then return w end
            return (w:gsub("([/\\%-_%.])","%1 "))
        end)
        assert(broken~=source and not LaoYuPzoptData[broken])
        local expected=getText(entry.key)
        assert(P.translate(broken)==expected,"menu line-broken sentence fell back to word replacement")
        assert(P.translate(" <H2> Title <TEXT> <LINE> <LINE>  <LINE> "..broken)==" <H2> "..P.translate("Title").." <TEXT> <LINE> <LINE>  <LINE> "..expected)
    end
end
local failing=TEST_ELEMENT({render=function()error("expected failure")end})
options.pzoptPanel:addChild(failing)
local ok=pcall(function()failing:render()end);assert(not ok and P.depth==0)
LANG="EN";label:drawText("Visuals",0,0,1,1,1,1,UIFont.CodeSmall)
rich:render();assert(rich.parsed=="Visuals" and rich.parsedFont==UIFont.CodeSmall)
assert(label.shown=="Visuals" and label.shownFont==UIFont.CodeSmall)
assert(P.translate("ultra",quality)=="ultra")
LANG="CN";ACTIVE=false;P.install();assert(P.translate("Optimizations")=="Optimizations")
print("PASS_PZOPT_SCOPES_VALUES_POPUPS_FONTS_LANGUAGE_AND_CALLBACKS")
print("PASS_PZOPT_600_CACHED_FRAMES_AND_RAW_IDENTIFIERS")
print("PASS_PZOPT_UNIFIED_HEADINGS_VIEWS_COUNTS_AND_RAW_QUERY")

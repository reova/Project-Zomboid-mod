local language = "CN"
local enabled = true
local textCalls,modCalls,labelWrites=0,0,0
Translator = { getLanguage = function() return {name=function() return language end} end }
getActivatedMods = function() modCalls=modCalls+1;return { contains=function(_, id) return enabled and id == "Viewpoint" end } end
getText = function(key)
    textCalls=textCalls+1
    if key == "UI_LaoYu_Viewpoint_MenuFramerate" then return "MENU_CN" end
    if key == "UI_LaoYu_Viewpoint_SameAsGame" then return "SAME_CN" end
    return key
end
local boot,menu,start = {},{},{}
Events = {
    OnGameBoot={Add=function(f) table.insert(boot,f) end},
    OnMainMenuEnter={Add=function(f) table.insert(menu,f) end},
    OnGameStart={Add=function(f) table.insert(start,f) end}
}
MainOptions = {mainPanel={children={}},prerender=function() return 42 end}
local baseAddCombo=function(self,x,y,w,h,name,options,selected,target,onchange)
    local label={name=name,setName=function(self,value) labelWrites=labelWrites+1;self.name=value end}
    table.insert(self.mainPanel.children,label)
    local copy={}
    for i,value in ipairs(options) do copy[i]=value end
    return {options=copy,selected=selected,target=target,onchange=onchange}
end
local values={"Same as in-game","Uncapped","60","144"}
MainOptions.addCombo=function(self,x,y,w,h,name,options,selected,target,onchange)
    local result=baseAddCombo(self,x,y,w,h,name,options,selected,target,onchange)
    if name=="FRAMERATE" and not self.viewpointMenuCombo then
        self.viewpointMenuCombo=baseAddCombo(self,x,y,w,h,"Menu framerate",values,3,target,onchange)
    end
    return result
end
dofile("build/viewpoint/LaoYu_ViewpointLocalization.lua")
assert(#boot == 1 and #menu == 1 and #start == 1)
enabled=false;boot[1]()
MainOptions:addCombo(1,2,3,4,"FRAMERATE",{"60"},1)
assert(MainOptions.viewpointMenuCombo.options[1]=="Same as in-game")
assert(MainOptions.mainPanel.children[2].name=="Menu framerate")
MainOptions.mainPanel.children={};MainOptions.viewpointMenuCombo=nil
enabled=true;boot[1]()
local installed=MainOptions.addCombo
menu[1]();start[1]();assert(MainOptions.addCombo==installed)
local target={};local onchange=function()end
MainOptions:addCombo(1,2,3,4,"FRAMERATE",{"60"},1,target,onchange)
local row=MainOptions.viewpointMenuCombo
assert(MainOptions.mainPanel.children[2].name=="MENU_CN" and row.options[1]=="SAME_CN")
assert(row.options[2]=="Uncapped" and row.options[3]=="60" and row.options[4]=="144")
assert(values[1]=="Same as in-game" and row.selected==3)
assert(row.target==target and row.onchange==onchange)
local initialText,initialMods,initialWrites=textCalls,modCalls,labelWrites
for i=1,600 do assert(MainOptions:prerender()==42) end
assert(textCalls==initialText and modCalls==initialMods and labelWrites==initialWrites,"unchanged frames refresh menu controls")
language="EN";assert(MainOptions:prerender()==42)
assert(row.options[1]=="Same as in-game" and MainOptions.mainPanel.children[2].name=="Menu framerate")
language="CN"
MainOptions:prerender()
assert(row.options[1]=="SAME_CN")
local other=MainOptions:addCombo(1,2,3,4,"Other",values,1)
assert(other.options[1]=="Same as in-game")
enabled=false;menu[1]();MainOptions:prerender()
assert(row.options[1]=="Same as in-game" and MainOptions.mainPanel.children[2].name=="Menu framerate")
enabled=true;menu[1]();MainOptions:prerender();assert(row.options[1]=="SAME_CN")
MainOptions.mainPanel={children={}};MainOptions.viewpointMenuCombo=nil
MainOptions:addCombo(1,2,3,4,"FRAMERATE",{"60"},1,target,onchange)
assert(MainOptions.viewpointMenuCombo.options[1]=="SAME_CN" and MainOptions.mainPanel.children[2].name=="MENU_CN")
print("PASS_VIEWPOINT_LUA_MENU_FPS_SCOPE_AND_VALUES")
print("PASS_MENU_UNCHANGED_FRAMES_AND_REBUILT_CONTROLS")

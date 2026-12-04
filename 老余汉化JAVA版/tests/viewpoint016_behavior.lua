require=function()end
LANG="CN"
Translator={getLanguage=function()return {name=function()return LANG end}end}
local events={}
Events=setmetatable({}, {__index=function(t,k)
    local e={Add=function(f)events[#events+1]=f end};rawset(t,k,e);return e
end})
local modCalls=0
getActivatedMods=function()modCalls=modCalls+1;return {contains=function(_,id)return id=="Viewpoint" end}end
UIFont={Small="Small",Medium="Medium",NewLarge="NewLarge"}
getCore=function()return {getScreenWidth=function()return 1280 end,getScreenHeight=function()return 720 end}end
getPerformance=function()return {isFramerateUncapped=function()return false end,getFramerate=function()return 144 end}end
local cap,gameCap=-1,-1
Viewpoint={FrameCaps={active=function()return true end,most=function()return 540 end,refreshRate=function()return 165 end,
    gameCap=function()return gameCap end,menuCap=function()return cap end,setGameCap=function(v)gameCap=v end,setMenuCap=function(v)cap=v end}}
MainOptions={prerender=function()return 42 end}
function MainOptions:addCombo(x,y,w,h,name,options,selected,target,callback)
    local label={name=name,setName=function(self,v)self.name=v end}
    self.mainPanel.children[#self.mainPanel.children+1]=label
    local combo={options={},selected=selected,onchange=callback,target=target}
    function combo:addOptionWithData(text,data)self.options[#self.options+1]={text=text,data=data}end
    function combo:getOptionText(i)return self.options[i].text end
    function combo:getOptionData(i)return self.options[i].data end
    for _,text in ipairs(options)do combo:addOptionWithData(text,tonumber(text))end
    return combo
end
GameOption={new=function(_,name,control)return {name=name,control=control}end}
function MainOptions:addDisplayPanel()
    self.gameOptions={options={}}
    function self.gameOptions:add(row)self.options[#self.options+1]=row end
    self.mainPanel={children={}}
    local combo=self:addCombo(0,0,100,20,getText("UI_optionscreen_framerate"),{"60","144","240"},1)
    self.gameOptions:add(GameOption:new("framerate",combo))
end
TEST_LOAD("Viewpoint_FrameCaps.lua")
TEST_LOAD("LaoYu_ViewpointLocalization.lua")
for _,f in ipairs(events)do f()end
MainOptions:addDisplayPanel()
local menu,game=MainOptions.gameOptions.options[2],MainOptions.gameOptions.options[1]
assert(menu.name=="viewpointMenuFramerate" and menu.control.options[1].data==-1)
assert(menu.control.options[1].text==getText("UI_LaoYu_Viewpoint_SameAsGame"))
menu.control.selected=1;menu.apply(menu);assert(cap==-1)
menu.control.selected=3;local selected=menu.control:getOptionData(3);menu.apply(menu);assert(cap==selected)
game.toUI(game);assert(game.control:getOptionData(game.control.selected)==144)
local calls=modCalls
for i=1,600 do assert(MainOptions:prerender()==42)end
assert(modCalls==calls)
TEST_LANG("EN");MainOptions:prerender();assert(menu.control.options[1].text=="Same as in-game")
TEST_LANG("CN");MainOptions:prerender();assert(menu.control.options[1].data==-1)
print("PASS_VP016_REAL_FPS_DATA_IDS_CALLBACKS_LANGUAGE_AND_600_CACHED_FRAMES")

UI_DRAW={}
ISPanel={}
function ISPanel:derive(name)local c={};c.__index=c;setmetatable(c,{__index=self});return c end
function ISPanel:new(x,y,w,h)return setmetatable({x=x,y=y,width=w,height=h,children={}}, {__index=self})end
function ISPanel:createChildren()end
function ISPanel:addChild(c)self.children[#self.children+1]=c end
function ISPanel:drawText(text,...)UI_DRAW[#UI_DRAW+1]=text end
ISPanel.drawTextCentre=ISPanel.drawText;ISPanel.drawTextRight=ISPanel.drawText
function ISPanel:prerender()end
ISButton={new=function(_,x,y,w,h,title,target,callback)
    return {title=title,target=target,callback=callback,initialise=function()end,setTitle=function(self,t)self.title=t end}
end}
ISTickBox={new=function()return {options={},selected={},initialise=function()end,
    addOption=function(self,text)self.options[#self.options+1]=text end,
    setSelected=function(self,i,v)self.selected[i]=v end,isSelected=function(self,i)return self.selected[i]end}end}
getTextManager=function()return {getFontHeight=function()return 16 end,
    getFontFromEnum=function()return {getLineHeight=function()return 16 end}end}end
Viewpoint.Pads={label=function()return "First person on or off"end,hold=function()return false end,
    aiming=function()return false end,prompts=function()return "media/test.png|First person on or off"end}
Viewpoint.View={next=function()return "third"end,cycle=function()CYCLED=true end}
ISBackButtonWheel={addCommands=function(self)self:addSlice("Other mod",nil,function()end)end,
    addSlice=function(self,label,icon,callback)self.slices[#self.slices+1]={label=label,icon=icon,callback=callback}end}
ISButtonPrompt={prerender=function()end,drawText=ISPanel.drawText,drawTextureScaledAspect=function()end}
getTexture=function(path)return path end
getFocusForPlayer=function()return nil end
JoypadState={players={[1]={player=true,id=0}}}
isJoypadConnected=function()return true end
TEST_LOAD("Viewpoint_PadDialog.lua");TEST_LOAD("Viewpoint_Pad.lua")
local button={title="First person on or off: LT",tooltip="tip",
    setTitle=function(self,t)self.title=t end,setTooltip=function(self,t)self.tooltip=t end}
local callback=function()return 7 end
local page={data={{type="button",id="pad.firstPerson",name="First person on or off",tooltip="tip",element=button,callback=callback},
    {type="keybind",id="keys.firstPerson",name="First person on or off",key=24}}}
PZAPI={ModOptions={getOptions=function(_,id)return id=="Viewpoint" and page or nil end}}
MainOptions.addModOptionsPanel=function()return 73 end
TEST_LOAD("LaoYu_ViewpointNativeLua.lua")
local P=LaoYuViewpointNativeLua
MainOptions:addModOptionsPanel()
assert(page.data[2].name=="First person on or off" and page.data[2].key==24)
button:setTitle("First person on or off: LT");assert(button.title~="First person on or off: LT" and button.title:find("LT",1,true))
assert(page.data[1].callback==callback and callback()==7 and Viewpoint.Pads.label()=="First person on or off")
local wheel={playerNum=0,slices={}};setmetatable(wheel,{__index=ISBackButtonWheel});wheel:addCommands()
assert(wheel.slices[1].label=="Other mod" and wheel.slices[2].label~="Third person")
wheel.slices[2].callback();assert(CYCLED)
local prompt={player=0,y1=300,x1=10,lmargin=3};setmetatable(prompt,{__index=ISButtonPrompt})
UI_DRAW={};prompt:prerender();assert(UI_DRAW[1]~="First person on or off")
assert(Viewpoint.Pads.prompts()=="media/test.png|First person on or off")
local dialog=ViewpointPadDialog:new("pad.firstPerson","LT",function()end);dialog:createChildren()
assert(dialog.aiming.options[1]~="While aiming only")
assert(dialog.children[2].title==P.text("Default") and dialog.children[2].callback==dialog.onDefault)
TEST_LANG("EN");MainOptions:prerender()
assert(page.data[1].name=="First person on or off" and button.title=="First person on or off: LT")
assert(dialog.aiming.options[1]=="While aiming only" and dialog.children[2].title=="Default")
UI_DRAW={};prompt:prerender();assert(UI_DRAW[1]=="First person on or off")
TEST_LANG("CN");MainOptions:prerender();calls=modCalls
for i=1,600 do MainOptions:prerender()end
assert(modCalls==calls)
print("PASS_VP016_PAD_DIALOG_PROMPTS_RADIAL_OPTIONS_RAW_APIS_AND_LANGUAGE")

require=function() end
local language="CN"
local enabled=true
local textCalls,modCalls=0,0
Translator={getLanguage=function()return {name=function()return language end}end}
getActivatedMods=function()modCalls=modCalls+1;return {contains=function(_,id)return enabled and id=="Viewpoint"end}end
getText=function(key)textCalls=textCalls+1;return "ZH:"..key end
local boot,menu,start={},{},{}
Events={OnGameBoot={Add=function(f)boot[#boot+1]=f end},OnMainMenuEnter={Add=function(f)menu[#menu+1]=f end},OnGameStart={Add=function(f)start[#start+1]=f end}}
local ids={"keys.firstPerson","keys.lootTake"}
local labels={"First person on or off","Loot menu: take or do"}
local current={['keys.firstPerson']="O",['keys.lootTake']="F"}
local applied={}
Keyboard={KEY_ESCAPE=1}
Viewpoint={Keys={
 count=function()return 2 end,id=function(i)return ids[i+1]end,
 group=function(id)return id==ids[1] and "Views" or "Loot menu"end,
 loot=function(id)return id==ids[2]end,label=function(id)return id==ids[1] and labels[1] or labels[2]end,
 tooltip=function()return "tip"end,fallback=function(id)return id==ids[1] and "O" or "F"end,
 trigger=function()return 15 end,holds=function()return false end,display=function(text)return text end,
 get=function(id)return current[id]end,set=function(id,text)current[id]=text;applied[id]=text end,
 captured=function(key)return "CTRL+"..tostring(key)end,
 without=function(_,_,_,value)return value end
},Loot={setEnabled=function()end}}
PZAPI={ModOptions={Data={},load=function()end}}
function PZAPI.ModOptions:create(id,name)
 local page={modOptionsID=id,name=name,data={}}
 function page:addTitle(name)self.data[#self.data+1]={type="title",name=name}end
 function page:addTickBox(id,name,value,tooltip)
  local o={id=id,name=name,tooltip=tooltip,getValue=function()return value end};self.data[#self.data+1]=o;return o
 end
 function page:addKeyBind(id,name,key,tooltip)
  local o={id=id,name=name,key=key,tooltip=tooltip}
  self.data[#self.data+1]=o;return o
 end
 self.Data[#self.Data+1]=page;return page
end
MainOptions={instance={gameOptions={}},prerender=function()return 73 end,onKeyboardLayoutChanged=function()end}
function MainOptions:addModOptionsPanel()
 for _,option in ipairs(ViewpointOptions.page.data)do
  if option.key then
   local label={name=option.name,getName=function(self)return self.name end}
   option.element={txt=label,btn={internal=option.name,setTitle=function(self,title)self.title=title end},keyCode=option.key}
  end
 end
end
ISSetKeybindDialog={
 onKeyRelease=function()error("fell through to vanilla key capture")end,
 onDefault=function()end,onClear=function()end,onMouseButtonDown=function()end,
 createChildren=function(self)self.shownAction=self.keybindName end
}
dofile("build/tests/Viewpoint_Options.lua")
dofile("build/tests/LaoYu_ViewpointKeysData.lua")
dofile("build/tests/LaoYu_ViewpointKeysRuntime.lua")
for _,callback in ipairs(boot)do callback()end
MainOptions:addModOptionsPanel()
local option
for _,o in ipairs(ViewpointOptions.page.data)do if o.id==ids[1]then option=o end end
assert(option.name==labels[1] and option.element.btn.internal==labels[1])
assert(option.element.txt:getName()==labels[1])
assert(string.find(option.element.txt.translation,"ZH:UI_LaoYu_Viewpoint_",1,true)==1)
local initialText,initialMods=textCalls,modCalls
for i=1,600 do assert(MainOptions:prerender()==73) end
assert(textCalls==initialText and modCalls==initialMods,"unchanged frames retranslate key labels")
local dialog=setmetatable({isModBind=true,keybindName=labels[1],destroy=function(self)self.destroyed=true end},{__index=ISSetKeybindDialog})
dialog:createChildren()
assert(dialog.keybindName==labels[1] and string.find(dialog.shownAction,"ZH:UI_LaoYu_Viewpoint_",1,true)==1)
dialog:onKeyRelease(30)
assert(dialog.destroyed and MainOptions.instance.gameOptions.changed)
ViewpointOptions.page.apply()
assert(applied[ids[1]]=="CTRL+30")
language="EN";assert(MainOptions:prerender()==73)
assert(option.element.txt.translation==nil and option.name==labels[1])
dialog:createChildren();assert(dialog.shownAction==labels[1] and dialog.keybindName==labels[1])
language="CN";MainOptions:prerender()
assert(option.element.txt.translation and option.element.btn.internal==labels[1])
dialog:onDefault();ViewpointOptions.page.apply();assert(applied[ids[1]]=="O")
dialog:onClear();ViewpointOptions.page.apply();assert(applied[ids[1]]=="")
enabled=false;for _,callback in ipairs(menu)do callback()end
MainOptions:prerender();assert(option.element.txt.translation==nil)
enabled=true;for _,callback in ipairs(menu)do callback()end
MainOptions:addModOptionsPanel()
assert(option.element.txt.translation and option.element.btn.internal==labels[1])
print("PASS_UPSTREAM_KEYS_CAPTURE_APPLY_AND_LANGUAGE")
print("PASS_KEYS_UNCHANGED_FRAMES_AND_REBUILT_CONTROLS")

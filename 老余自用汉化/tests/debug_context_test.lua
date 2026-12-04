require=function() end
if not math.max then math.max=function(a,b)return a>b and a or b end end
local enabled=true
local language="CN"
Translator={getLanguage=function()return {name=function()return language end}end}
local drawn={}
ISPanel={derive=function(self,name) local t={Type=name};setmetatable(t,{__index=self});return t end,
 drawText=function(self,text,...) table.insert(drawn,text) end,
 drawRect=function() end,drawRectBorderStatic=function() end,drawTextRight=function() end}
dofile("E:/steam/steamapps/common/ProjectZomboid/media/lua/client/ISUI/ISContextMenu.lua")
LaoYuVanillaDebugRuntime={enabled=function() return enabled end,translate=function(s,force)return s end}
LaoYuFullMenuRuntime={translate=function(s)return s end}
getText=function(k)return ({dead="corpse-cn",crawl="crawl-cn",add="add-cn ",alarm="alarm-cn ",on="on-cn",off="off-cn",UI_LaoYu_DebugContext_On="on-cn",UI_LaoYu_DebugContext_Off="off-cn"})[k] or k end
LaoYuDebugContextData={DeadBody="dead",["~Crawling"]="crawl",["Add "]="add",["Set Alarm "]="alarm"}
LaoYuDebugContextPrefixes={"Set Alarm ","Add "}
getTextManager=function()return {MeasureStringX=function(self,font,text)return #text end}end
local cb=function()end
local menu=setmetatable({options={{name="DeadBody",onSelect=cb,param1="INVISIBLE"},{name="~Crawling"},{name="Add Rabbit"},{name="Set Alarm (On)"}},numOptions=5,padTopBottom=2,itemHgt=24,fontHgt=12,font="Small",scrollIndicatorHgt=12,x=0,y=0,width=300,height=300,mouseOver=-1,player=1,backgroundColor={a=1,r=0,g=0,b=0},borderColor={a=1,r=1,g=1,b=1},getScrollHeight=function()return 100 end,getScrollAreaHeight=function()return 300 end,getYScroll=function()return 0 end,setWidth=function(self,w)self.width=w end,checkHighlightedOption=function()end},{__index=ISContextMenu})
dofile("tools/debug_context_runtime.lua")
menu:render()
assert(drawn[1]=="corpse-cn" and drawn[2]=="crawl-cn" and drawn[3]=="add-cn Rabbit" and drawn[4]=="alarm-cn on-cn")
assert(menu.options[1].name=="DeadBody" and menu.options[1].onSelect==cb and menu.options[1].param1=="INVISIBLE")
assert(menu:getOptionFromName("DeadBody")==menu.options[1])
enabled=false;drawn={};menu:render();assert(drawn[1]=="corpse-cn")
language="EN";drawn={};menu:render();assert(drawn[1]=="DeadBody" and drawn[4]=="Set Alarm (On)")
language="CN"
menu.drawText=function(self,text) table.insert(drawn,text) end
drawn={};menu:render();assert(drawn[1]=="corpse-cn" and menu.options[1].name=="DeadBody")
menu.drawText=function()error("renderer-test-error")end
local ok=pcall(menu.render,menu);assert(not ok and menu.options[1].name=="DeadBody" and menu.options[1].onSelect==cb)
print("PASS actual ISContextMenu.render: nested labels, dynamic suffix, enabled state, option lookup and callback preservation")

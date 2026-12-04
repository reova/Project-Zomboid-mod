local language = "CN"
local enabled = true
local failLayout = false
Translator = { getLanguage=function() return {name=function() return language end} end }
getActivatedMods=function() return {contains=function(self,id) return enabled and id=="sample" end} end
getText=function(key) return key=="UI_Sample" and "translated" or key end
require=function() end
Events={}
LaoYuFullMenuData={ ["Sample text"]={key="UI_Sample",mods={"sample"}}, ["Missing"]={key="UI_Missing",mods={"sample"}} }
LaoYuFullMenuData["Balance: "]={key="UI_Sample",mods={"sample"},prefix=true}
ISUIElement={}
for _,name in ipairs({"drawText","drawTextCentre","drawTextRight","drawTextStatic","drawTextCentreStatic","drawTextRightStatic","drawTextZoomed","drawTextUntrimmed"}) do
 ISUIElement[name]=function(self,text,x,y,tail) assert(x==12 and y==nil and tail==9);self.rendered=text;return 4,nil,7 end
end
ISRichTextPanel={paginate=function(self) self.lines={self.text};if failLayout then error("layout-error") end;return 123 end,
 render=function(self) if self.textDirty then self:paginate();self.textDirty=false end end}
dofile("tools/full_menu_runtime.lua")
local P=LaoYuFullMenuRuntime
assert(P.translate("Sample text")=="translated")
assert(P.translate("Unknown")=="Unknown")
assert(P.translate("Missing")=="Missing")
assert(P.translate(nil)==nil)
assert(P.translate("Balance: 123.45")=="translated123.45")
assert(P.translate("Other Balance: 123.45")=="Other Balance: 123.45")
local obj={name="Sample text",selected="Sample text"}
for _,name in ipairs({"drawText","drawTextCentre","drawTextRight","drawTextStatic","drawTextCentreStatic","drawTextRightStatic","drawTextZoomed","drawTextUntrimmed"}) do
 local a,b,c=ISUIElement[name](obj,"Sample text",12,nil,9)
 assert(obj.rendered=="translated" and a==4 and b==nil and c==7)
 assert(obj.name=="Sample text" and obj.selected=="Sample text")
end
enabled=false;assert(P.translate("Sample text")=="Sample text");enabled=true
language="EN";assert(P.translate("Sample text")=="Sample text");language="CN"
local panel=setmetatable({text="Sample text"},{__index=ISRichTextPanel})
assert(panel:paginate()==123 and panel.lines[1]=="translated" and panel.text=="Sample text")
failLayout=true;local ok=pcall(panel.paginate,panel);assert(not ok and panel.text=="Sample text");failLayout=false
panel:render();assert(panel.lines[1]=="translated")
language="EN";panel:render();assert(panel.lines[1]=="Sample text" and panel.text=="Sample text")
local saved=ISUIElement.drawText;dofile("tools/full_menu_runtime.lua");assert(saved==ISUIElement.drawText)
print("PASS full-menu runtime: language, mod scope, returns, immutable values, layout, errors, idempotence")

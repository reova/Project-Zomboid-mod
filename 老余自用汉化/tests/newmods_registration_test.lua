require=function() end
Translator={getLanguage=function()return {name=function()return "CN"end}end}
local current="new"
getActivatedMods=function()return {contains=function(self,id)return id==current end}end
getText=function(key)return ({old="old-cn",new="new-cn"})[key] or key end
LaoYuFullMenuData={["Shared label"]={key="old",mods={"old"}}}
ISUIElement={};ISRichTextPanel={}
dofile("tools/full_menu_runtime.lua")
LaoYuFullMenuRuntime.register({["Shared label"]={key="new",mods={"new"}},["New label"]={key="new",mods={"new"}}})
assert(LaoYuFullMenuRuntime.translate("Shared label")=="new-cn")
current="old";assert(LaoYuFullMenuRuntime.translate("Shared label")=="new-cn")
assert(LaoYuFullMenuRuntime.translate("New label")=="New label")
current="none";assert(LaoYuFullMenuRuntime.translate("Shared label")=="Shared label")
assert(LaoYuFullMenuRuntime.translate("Unrelated")=="Unrelated")
print("PASS additive registration: captured registry, existing mod scope, inactive identity")

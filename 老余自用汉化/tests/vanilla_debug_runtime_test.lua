local debugMode=false
local language="CN"
local ticks={}
-- The lightweight runner omits Lua stdlib table.sort; the game provides it.
if not table.sort then
    table.sort=function(t,less)
        for i=2,#t do local v=t[i];local j=i-1
            while j>=1 and less(v,t[j]) do t[j+1]=t[j];j=j-1 end
            t[j+1]=v
        end
    end
end
if not math.max then math.max=function(a,b) return a>b and a or b end end
require=function() end
Translator={getLanguage=function() return {name=function() return language end} end}
getDebug=function() return debugMode end
getText=function(key)
 local t={label="translated",flag="flag-translated",pattern="door %d",prefix="value: "}
 return t[key] or key
end
LaoYuFullMenuRuntime={translate=function(v) return v=="Mod label" and "mod-translated" or v end}
LaoYuVanillaDebugData={
 ["Debug label"]={key="label"},["Flags.Test"]={key="flag"},
 ["Value: "]={key="prefix",prefix=true},["Missing"]={key="missing"}
}
LaoYuVanillaDebugPatterns={{head="Set Door",pattern="^Set Door Key ID %(([%d%-]+)%)$",key="pattern",count=1}}
ISTickBox={setWidthToFit=function(self) self.width=10;return "original" end}
ISRichTextPanel={paginate=function(self) self.lines={LaoYuFullMenuRuntime.translate(self.text)} end}
getTextManager=function() return {MeasureStringX=function(self,font,text) return #text*10 end} end
Events={OnGameBoot={Add=function() end},OnTick={Add=function(fn) table.insert(ticks,fn) end}}
AtomUIText={};local otherClass={}
PZAPI={UI={_internalInit=function(ui) ui.javaObj:setText(ui.text) end}}
dofile("tools/vanilla_debug_runtime.lua")
local D=LaoYuVanillaDebugRuntime
assert(D.translate("Debug label")=="Debug label")
debugMode=true;assert(D.translate("Debug label")=="translated")
assert(D.translate("Flags.Test")=="flag-translated")
assert(D.translate("Set Door Key ID (123)")=="door 123")
assert(D.translate("Value: 1.25")=="value: 1.25")
assert(D.translate("Unknown: 1.25")=="Unknown: 1.25")
assert(D.translate(nil)==nil and D.translate("Missing")=="Missing")
assert(LaoYuFullMenuRuntime.translate("Mod label")=="mod-translated")
local options={"Flags.Test"};local data={{value=true,id="Flags.Test"}}
local tick={Type="DebugOptionsWindow_TickBox",options=options,optionData=data,textures={},leftMargin=1,boxSize=2,textGap=3,font="small",setWidth=function(self,w) self.width=w end}
ISTickBox.setWidthToFit(tick)
assert(tick.width==6+#"flag-translated"*10)
assert(tick.options==options and tick.options[1]=="Flags.Test" and tick.optionData==data and data[1].value==true)
local atom={_ATOM_UI_CLASS=AtomUIText,text="Debug label",javaObj={setText=function(self,text) self.rendered=text end},setText=function(self,text) self.text=text;self.javaObj:setText(text);return 42 end}
PZAPI.UI._internalInit(atom)
assert(atom.text=="Debug label" and atom.javaObj.rendered=="translated")
assert(atom:setText("Flags.Test")==42 and atom.text=="Flags.Test" and atom.javaObj.rendered=="flag-translated")
local edit={_ATOM_UI_CLASS=otherClass,text="Debug label",javaObj={setText=function(self,text) self.rendered=text end}}
PZAPI.UI._internalInit(edit);assert(edit.javaObj.rendered=="Debug label")
local panel={text="Debug label"};ISRichTextPanel.paginate(panel);assert(panel.lines[1]=="translated")
for _,fn in ipairs(ticks) do fn() end
panel.textDirty=false;debugMode=false
for _,fn in ipairs(ticks) do fn() end
assert(atom.text=="Flags.Test" and atom.javaObj.rendered=="Flags.Test" and panel.textDirty)
ISRichTextPanel.paginate(panel);assert(panel.lines[1]=="Debug label")
debugMode=true;language="EN";assert(D.translate("Debug label")=="Debug label")
assert(ISTickBox.setWidthToFit(tick)=="original")
local old=LaoYuFullMenuRuntime.translate;dofile("tools/vanilla_debug_runtime.lua");assert(old==LaoYuFullMenuRuntime.translate)
print("PASS debug runtime: gating, flags immutable, numeric templates, width, atom labels, editable nodes, language/debug toggles, idempotence")

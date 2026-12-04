-- Stand-ins for what LaoYu_RvLocalization.lua expects from the game and from the RV mods.
require=function()end
-- the string methods (value:match) exist in the game; this sandbox creates their metatable on the first lookup
assert(getmetatable("")~=nil)
LANG="CN"
Translator={getLanguage=function()return {name=function()return LANG end}end}
Events=setmetatable({}, {__index=function(t,name)
    local event={Add=function(fn)EVENT_ADD(name,fn)end}
    rawset(t,name,event);return event
end})
SAID={}
IsoPlayer={class="IsoPlayerClass"}
__classmetatables={IsoPlayerClass={__index={Say=function(self,text,...)SAID[#SAID+1]=text;return "said",...end}}}
DRAWN={}
TM_INDEX={DrawStringCentre=function(self,font,x,y,text,...)DRAWN[#DRAWN+1]=text;return "drawn"end}
TEXT_MANAGER=setmetatable({}, {__index=TM_INDEX})
getTextManager=function()return TEXT_MANAGER end
ISContextMenu={addOption=function(self,name,target,callback,...)
    self.names=self.names or {};self.names[#self.names+1]=name;return self,...
end}
ISRadialMenu={addSlice=function(self,text,texture,...)self.slices=self.slices or {};self.slices[#self.slices+1]=text end}
ISUIElement={}
for _,name in ipairs({"drawText","drawTextCentre","drawTextRight"})do
    ISUIElement[name]=function(self,value,x,y,r,g,b,a,f)self.shown=self.shown or {};self.shown[#self.shown+1]=value;return 1,false,"tail" end
end
ISInventoryPage={addContainerButton=function(self,container,texture,name,tooltip)return {name=name,tooltip=tooltip} end}
ISItemDropBox={activateToolTip=function(self)
    ACTIVATED={self.toolTipText,self.toolTipTextItem,self.toolTipTextLocked};return "tips"
end}
USES=0
GridRVControls={use=function(p,context)
    USES=USES+1
    context:addOption(p.title)
    if p.fail then error("expected failure") end
    return "used"
end}
GridVansControls={use=function(p,context)context:addOption(p.title);return "van" end}
ViewpointInteract={gridRVWrapped=true,
    harvestVehicle=function(p,v)return {title="Kitchen sink",labels={"Open freezer","Close Door","Native label"},enabled={true,true,true}} end,
    harvest=function(p,o)return nil end}

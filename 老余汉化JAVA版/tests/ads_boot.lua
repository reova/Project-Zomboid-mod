Keyboard.KEY_V=47;Keyboard.KEY_PRIOR=201;Keyboard.KEY_NEXT=209
getActivatedMods=function()return {contains=function(_,id)return id=="ProjectViewpointADS"end}end
UI_DRAW={};UI_MEASURE={}
function ISPanel:initialise()if self.createChildren then self:createChildren()end end
function ISPanel:instantiate()end
function ISPanel:addToUIManager()end
function ISPanel:addChild(child)self.children[#self.children+1]=child end
function ISPanel:setHeight(value)self.height=value end
function ISPanel:setVisible(value)self.visible=value end
function ISPanel:isVisible()return self.visible~=false end
function ISPanel:setAlwaysOnTop()end
function ISPanel:backMost()end
function ISPanel:getWidth()return self.width end
function ISPanel:drawRect(...)end
function ISPanel:drawText(text,x,y,...)UI_DRAW[#UI_DRAW+1]={text=text,x=x,y=y};return 8,false,"tail"end
ISPanel.drawTextCentre=ISPanel.drawText;ISPanel.drawTextRight=ISPanel.drawText
setmetatable(ISUIElement,{__index=ISPanel})
ISUIElement.derive=ISPanel.derive
ISCollapsableWindow=ISPanel:derive("ISCollapsableWindow")
function ISCollapsableWindow:new(x,y,width,height)return setmetatable({x=x,y=y,width=width,height=height,children={}}, {__index=self})end
function ISCollapsableWindow:createChildren()end
function ISCollapsableWindow:titleBarHeight()return 20 end
function ISCollapsableWindow:render()self:drawText(self.title or "",8,0)end
ISButton={}
function ISButton:new(x,y,width,height,title,target,callback)
    return setmetatable({x=x,y=y,width=width,height=height,title=title,target=target,callback=callback},{__index=self})
end
function ISButton:initialise()end
function ISButton:setTitle(title)self.title=title end
ISTextEntryBox={}
function ISTextEntryBox:new(text,x,y,width,height)return setmetatable({text=text,x=x,y=y,width=width,height=height},{__index=self})end
function ISTextEntryBox:initialise()end
function ISTextEntryBox:instantiate()end
function ISTextEntryBox:getText()return self.text end
function ISTextEntryBox:setText(text)self.text=text end
function ISTextEntryBox:isFocused()return false end
local manager={getFontHeight=function()return 13 end,
 MeasureStringX=function(_,font,text)UI_MEASURE[#UI_MEASURE+1]=text;return #text*4 end}
getTextManager=function()return manager end
PVADS={Settings={},User={},Controller={profile={weaponId="Base.TestGun",family="rifle",mode="scope",opticId="Base.TestScope",opticModel="ScopeModel",ironSource="model",reticle="cross",mag=4,adjX=0.001},ready=true,forceADS=false},Scope={}}
PVADS.log=function(text)ADS_RAW_LOG=text end
PVADS.Controller.weapon=function()return {}end
PVADS.Controller.refresh=function()REFRESHES=(REFRESHES or 0)+1 end
PVADS.userKey=function()return "Base.TestGun|Base.TestScope"end
PVADS.User["Base.TestGun|Base.TestScope"]={adjX=0.001}
PVADS.Scope.hud=function()return {zoom="4x",zero="100m",alpha=1}end
PVADS_setSettings=function(values)JAVA_SETTINGS=values end
PVADS_setDeveloper=function(value)JAVA_DEVELOPER=value end
PVADS_getState=function(out)out.t=0.25;out.misalign=0.1;out.fovIn=70;out.fovOut=35;out.issue="";out.pipMode=false end
PVADS_getPresence=function(out)out.debug=true;out.valid=true;out.amount=0.3;out.viewBlock=0.2;out.adsBlocked=false;out.type="wall";out.need=0.1;out.hitDist=1.2;out.length=1.1;out.source="model";out.family="rifle";out.pitch=2;out.yaw=1 end
PVADS_probe=function()return "viewpoint=true firstPerson=true weaponModel=GunModel parentBone=RightHand attachSelf=weapon attachments=[scope] parts=[] optic=ScopeModel state=2 t=1.00 misalign=0.05"end
Clipboard={setClipboard=function(text)CLIPBOARD=text end}
getFileWriter=function(path)SAVED_PATH=path;SAVED_TEXT="";return {write=function(_,text)SAVED_TEXT=SAVED_TEXT..text end,close=function()end}end
getFileReader=function()return nil end
getSpecificPlayer=function()return {}end
getCore=function()return {getScreenWidth=function()return 1280 end,getScreenHeight=function()return 720 end}end
HaloTextHelper.addText=function(player,text)HALO_TEXT=text;return 5,false,"tail"end

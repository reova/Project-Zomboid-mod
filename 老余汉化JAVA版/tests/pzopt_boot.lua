require=function()end
LANG="CN"; ACTIVE=true; TEXT_CALLS=0
Translator={getLanguage=function()return {name=function()return LANG end}end}
getPerformance=function()return {hasPzoptOptions=function()return ACTIVE end}end
getActivatedMods=function()return {contains=function(_,id)return ACTIVE and id=="PZ_Optimization"end}end
Events={OnGameBoot={Add=function()end},OnMainMenuEnter={Add=function()end},OnGameStart={Add=function()end}}
UIFont={CodeSmall="CodeSmall",CodeMedium="CodeMedium",CodeLarge="CodeLarge",Small="Small",Medium="Medium",Large="Large"}
ISUIElement={}
function ISUIElement:addChild(child)self.children=self.children or {};self.children[#self.children+1]=child;child.parent=self end
function ISUIElement:drawText(value,x,y,r,g,b,a,font)self.shown=value;self.shownFont=font end
ISUIElement.drawTextCentre=ISUIElement.drawText
ISUIElement.drawTextRight=ISUIElement.drawText
ISRichTextPanel={paginate=function(self)self.parsed=self.text;self.parsedFont=self.defaultFont;self.textDirty=false;return 9,false,"tail" end,
    render=function(self)if self.textDirty then self:paginate()end end}
TM={WrapText=function(self,font,value,width)self.measuredFont=font;self.measured=value;return value end,
    MeasureStringX=function(self,font,value)self.measuredFont=font;self.measured=value;return #value end,
    getFontHeight=function()return 13 end}
getTextManager=function()return TM end
local function element(values) return setmetatable(values or {},{__index=ISUIElement}) end
TEST_ELEMENT=element
MainOptions={create=function()return 7 end,toUI=function()return 2,false,"tail" end,setVisible=function()end}
local options=setmetatable({mainPanel=element(),gameOptions={options={}}},{__index=MainOptions})
MainOptions.instance=options
options.pzoptPanel=element()
options.tabs={getActiveView=function()return options.pzoptPanel end,onActivateView=function(self)ACTIVATIONS=(ACTIVATIONS or 0)+1 end}
options.pzoptMenuCombo=element({options={"Same as in-game","60","144"},selected=2})
options.mainPanel:addChild(element({name="Menu framerate"}))
GameOption={new=function(self,name,control)return {name=name,control=control}end}
ISComboBoxPopup={render=function(self)self:drawText(self.parentCombo.options[self.parentCombo.selected],0,0,1,1,1,1,UIFont.CodeSmall)end}
PzoptPreview={Type="PzoptPreview",render=function(self)
    self:drawText("Visuals",0,0,1,1,1,1,UIFont.CodeSmall)
    getTextManager():WrapText(UIFont.CodeSmall,"Visuals",200)
end}

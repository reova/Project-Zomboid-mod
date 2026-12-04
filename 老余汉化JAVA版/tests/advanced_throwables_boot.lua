require=function()end
LANG="CN"
Translator={getLanguage=function()return {name=function()return LANG end}end}
local events={}
local function event()return {Add=function(f)events[#events+1]=f end}end
Events={OnGameBoot=event(),OnGameStart=event(),OnMainMenuEnter=event()}
PZAPI={ModOptions={Data={},load=function()end}}
function PZAPI.ModOptions:create(id,name)
    local options={modOptionsID=id,name=name,data={},byId={}}
    function options:addTitle(text)self.data[#self.data+1]={type="title",name=text}end
    function options:addTickBox(id,name,value,tooltip)
        local o={id=id,name=name,tooltip=tooltip,type="tickbox",value=value,getValue=function(self)return self.value end}
        self.data[#self.data+1]=o;self.byId[id]=o;return o
    end
    options.addKeyBind=options.addTickBox
    function options:addComboBox(id,name,tooltip)
        local o={id=id,name=name,tooltip=tooltip,type="combobox",values={},value=1,getValue=function(self)return self.value end}
        function o:addItem(text,selected)self.values[#self.values+1]=text;if selected then self.value=#self.values end end
        self.data[#self.data+1]=o;self.byId[id]=o;return o
    end
    function options:getOption(id)return self.byId[id]end
    self.Data[#self.Data+1]=options;return options
end
MainOptions={addModOptionsPanel=function()return 3,false,"tail"end}
VAT={Config={client={previewMode=3,chargeIndicator=true,attackThrows=true,crouchRolls=true,autoArc=true,
    autoEquipNext=true,keyThrow=34,keyCancel=45,keyUnderhand=56,keyRoll=67,keyCook=78,
    debugDraw=false,effects=true,fireEffects=true,effectLights=true,effectQuality=2},invalidate=function()end}}
VATOverlay={drawText=function(self,text,...)self.shown=text;return 8,false,"tail"end}

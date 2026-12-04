require=function()end
isServer=function()return false end
isClient=function()return true end
LANG="CN";TEXT_CALLS=0
Translator={getLanguage=function()return {name=function()return LANG end}end}
Events=setmetatable({}, {__index=function(t,name)
    local event={Add=function(fn)EVENT_ADD(name,fn)end}
    rawset(t,name,event);return event
end})
Keyboard={KEY_NONE=0,KEY_V=47,KEY_K=37,KEY_LEFTBRACKET=26,KEY_SEMICOLON=39,
    KEY_G=34,KEY_U=22,KEY_R=19,KEY_APOSTROPHE=40,KEY_LMENU=56,KEY_LCONTROL=29,KEY_RMENU=184,KEY_LSHIFT=42,
    KEY_B=48,KEY_N=49,KEY_F7=65,KEY_F8=66,KEY_F9=67,KEY_F10=68}
PZAPI={ModOptions={Data={},load=function()end,save=function()SAVES=(SAVES or 0)+1 end}}
function PZAPI.ModOptions:create(id,name)
    local page={modOptionsID=id,name=name,data={},byId={}}
    local function add(self,id,name,value,tooltip,kind)
        local row={id=id,name=getText(name),tooltip=tooltip,type=kind,value=value}
        function row:getValue()return self.value end
        function row:setValue(v)self.value=v end
        self.data[#self.data+1]=row;self.byId[id]=row;return row
    end
    function page:addTickBox(id,name,value,tooltip)return add(self,id,name,value,tooltip,"tickbox")end
    function page:addKeyBind(id,name,value,tooltip)return add(self,id,name,value,tooltip,"keybind")end
    function page:addSlider(id,name,min,max,step,value,tooltip)
        local row=add(self,id,name,value,tooltip,"slider");row.min=min;row.max=max;row.step=step;return row
    end
    function page:addTitle(name)self.data[#self.data+1]={type="title",name=getText(name)}end
    function page:addDescription(text)self.data[#self.data+1]={type="description",text=getText(text)}end
    function page:addButton(id,name,tooltip,callback)
        local row=add(self,id,name,nil,tooltip,"button");row.callback=callback;return row
    end
    function page:getOption(id)return self.byId[id]end
    self.Data[#self.Data+1]=page;return page
end
function PZAPI.ModOptions:getOptions(id)
    for _,page in ipairs(self.Data) do if page.modOptionsID==id then return page end end
end
MainOptions={addModOptionsPanel=function()return 3,false,"tail"end}
UIFont={Small="Small"}
ISUIElement={drawTextCentre=function(self,text)self.shown=text;return 8,false,"tail"end}
CAPTURED_DERIVED={}
ISPanel={}
function ISPanel:derive(name)
    local class={Type=name};setmetatable(class,{__index=self});CAPTURED_DERIVED[name]=class;return class
end
function ISPanel:new()return setmetatable({}, {__index=self})end
ISContextMenu={addOption=function(self,name,target,callback,...)
    self.name=name;self.target=target;self.callback=callback;self.extra={...};return self, false,"tail"
end}
HaloTextHelper={addGoodText=function(player,text)HALO_TEXT=text;return 4,false,"tail"end}
HaloTextHelper.addBadText=HaloTextHelper.addGoodText
getTextManager=function()return {getFontHeight=function()return 13 end,MeasureStringX=function(_,font,text)return #text end}end
getSpecificPlayer=function()return nil end
NATIVE_SETTINGS={}
ViewpointQOLSettings={isAvailable=function()return true end}
function ViewpointQOLSettings.registerToggle(id,name,group,value,tip)NATIVE_SETTINGS[id]={name=name,group=group,value=value,tip=tip,kind="toggle"};return true end
function ViewpointQOLSettings.registerNumber(id,name,group,min,max,step,value,tip)NATIVE_SETTINGS[id]={name=name,group=group,min=min,max=max,step=step,value=value,tip=tip,kind="number"};return true end
function ViewpointQOLSettings.registerKey(id,name,group,value,tip)NATIVE_SETTINGS[id]={name=name,group=group,value=value,tip=tip,kind="key"};return true end
function ViewpointQOLSettings.getToggle(id)return NATIVE_SETTINGS[id].value end
ViewpointQOLSettings.getNumber=ViewpointQOLSettings.getToggle
ViewpointQOLSettings.getKeyCode=ViewpointQOLSettings.getToggle
function ViewpointQOLSettings.setToggle(id,value)NATIVE_SETTINGS[id].value=value end
ViewpointQOLSettings.setNumber=ViewpointQOLSettings.setToggle
ViewpointQOLSettings.setKeyCode=ViewpointQOLSettings.setToggle

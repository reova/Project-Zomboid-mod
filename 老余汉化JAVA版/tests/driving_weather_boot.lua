-- Stand-ins for what the two upstream option files expect from the game and from their own cores.
getActivatedMods=function()return {contains=function(_,id)return id=="ImmersiveDriving" or id=="ViewpointTrueWeathers" end}end
local create=PZAPI.ModOptions.create
function PZAPI.ModOptions:create(id,name)
    local page=create(self,id,name)
    -- the game's combo box (media/lua/client/PZAPI/ModOptions.lua): items are getText(name) strings in option.values
    function page:addComboBox(optionId,label,tip)
        local row={id=optionId,name=getText(label),tooltip=tip,type="combobox",values={},selected=1}
        function row:addItem(text,selected)self.values[#self.values+1]=getText(text);if selected then self.selected=#self.values end end
        function row:getValue()return self.selected end
        function row:setValue(value)self.selected=value end
        self.data[#self.data+1]=row;self.byId[optionId]=row;return row
    end
    return page
end
VTW={settings={enabled=true,quality=3,precipitation=3,haze=3,wind=true,wetSurfaces=true,lightning=true,lightningBrightness=1,
    cloudFlashes=true,thunderVolume=0.5,debug=false,controlKey=0,wiperKey=0},push=function()end}
VTL={settings={enabled=true,flashMotion=3,debug=false},push=function()end}
HaloTextHelper.addText=function(player,text)HALO_TEXT=text;return 5,false,"tail"end

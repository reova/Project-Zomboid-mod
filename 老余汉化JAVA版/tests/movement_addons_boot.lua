Keyboard.KEY_SPACE=57;Keyboard.KEY_C=46;Keyboard.KEY_E=18
UIFont.Medium="Medium"
isClient=function()return false end
isCoopHost=function()return false end
TEST_NOW=1000
getTimestampMs=function()return TEST_NOW end
sendClientCommand=function(player,module,command,args)SENT_COMMAND={module=module,command=command,args=args}end
getActivatedMods=function()return {contains=function(_,id)return id=="ViewpointSourceMovement" or id=="ProjectViewpointParkour" or id=="ViewpointThirdPerson" end}end
local create=PZAPI.ModOptions.create
function PZAPI.ModOptions:create(id,name)
    local page=create(self,id,name)
    function page:addComboBox(optionId,label,tip)
        local row={id=optionId,name=label,tooltip=tip,type="combobox",value=1,options={}}
        function row:addItem(text,selected)self.options[#self.options+1]=text;if selected then self.value=#self.options end end
        function row:getValue()return self.value end
        function row:setValue(value)self.value=value end
        self.data[#self.data+1]=row;self.byId[optionId]=row;return row
    end
    return page
end
DRAWN={};LAST_NOTE=nil
local player={setHaloNote=function(_,text)LAST_NOTE=text end}
getPlayer=function()return player end
KeybindId={MELEE={getId=function()return "Melee"end}}
getCore=function()return {getKey=function()return 57 end,getScreenWidth=function()return 1920 end}end
UIManager={getClock=function()return nil end}
SourceMove_setBool=function()end;SourceMove_setNumber=function()end;SourceMovement_pushSandbox=function()return true end
SourceMove_netReset=function()end;SourceMove_clientCommand=function()end
SourceMove_speed=function()return 14.7 end
SourceMove_status=function()return "Source movement: no player"end
RAW_STATUS=SourceMove_status
local function draw(_,font,x,y,text,r,g,b,a)
    DRAWN[#DRAWN+1]={font=font,x=x,y=y,text=text,r=r,g=g,b=b,a=a}
    return 9,false,"tail"
end
local manager={DrawString=draw,DrawStringCentre=draw,MeasureStringX=function(_,font,text)return #text end}
getTextManager=function()return manager end
Parkour_crosshair=function(index)CROSSHAIR_INDEX=index end
local function comboDraw(self,text)self.drawn=text;return 4,false,"tail"end
ISComboBox={drawText=comboDraw,drawTextCentre=comboDraw}
ISComboBoxPopup={drawText=comboDraw,drawTextCentre=comboDraw}
ISDPadWheels={onDisplayDown=function()end};ISButtonPrompt={onRBPress=function()end}
ISBackButtonWheel={addCommands=function()end}
JoypadControllerData={onReleaseDown=function()end}
Viewpoint={Keys={label=function(id)
    if id=="keys.firstPerson" then return "Toggle first person" end
    if id=="keys.thirdPerson" then return "Switch first/third person" end
    return "Swap shoulder"
end}}
ViewpointThirdPerson={init=function()end,viewOn=function()return true end,thirdPersonOn=function()return true end,padKey=function(id)PAD_ID=id end}
ViewpointThirdPerson.installControllerPreset=function()return false end
getTexture=function(path)return path end
getSpecificPlayer=function()return {getVehicle=function()return nil end}end

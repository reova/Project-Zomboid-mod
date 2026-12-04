if LaoYuMovementAddonsLocalization then return end
local P={wrapped=setmetatable({}, {__mode="k"})}
LaoYuMovementAddonsLocalization=P

function P.text(value)
    if type(value)=="string" and type(LaoYuMovementDisplayText)=="function" then
        return LaoYuMovementDisplayText(value)
    end
    return value
end

local manager={}
function manager:DrawString(font,x,y,text,...)
    return getTextManager():DrawString(font,x,y,P.text(text),...)
end
function manager:DrawStringCentre(font,x,y,text,...)
    return getTextManager():DrawStringCentre(font,x,y,P.text(text),...)
end
function manager:MeasureStringX(font,text)
    return getTextManager():MeasureStringX(font,P.text(text))
end
function LaoYuSourceMovementTextManager() return manager end

local function noteFactory(previous)
    return function(text,...)return previous(P.text(text),...)end
end

function P.install()
    local activated=getActivatedMods and getActivatedMods()
    local source=activated and activated:contains("ViewpointSourceMovement")
    local parkour=activated and activated:contains("ProjectViewpointParkour")
    local third=activated and activated:contains("ViewpointThirdPerson")
    if source and type(LaoYuMovementHookSource)=="function" then LaoYuMovementHookSource(noteFactory) end
    if parkour and HaloTextHelper and type(HaloTextHelper.addGoodText)=="function"
            and not P.wrapped[HaloTextHelper.addGoodText] then
        local previous=HaloTextHelper.addGoodText
        local function halo(player,text,...)
            if type(text)=="string" and text:find("Parkour level ",1,true)==1 then text=P.text(text) end
            return previous(player,text,...)
        end
        P.wrapped[halo]=true;HaloTextHelper.addGoodText=halo
    end
    if third then
        local keys=Viewpoint and Viewpoint.Keys
        if keys and type(keys.label)=="function" then
            keys.LaoYuDisplayLabel=function(id)return P.text(keys.label(id))end
        end
        if ISBackButtonWheel and type(LaoYuMovementHookThirdKeys)=="function" then
            LaoYuMovementHookThirdKeys(ISBackButtonWheel.addCommands)
        end
        for _,className in ipairs({"ISComboBox","ISComboBoxPopup"}) do
            local class=_G[className]
            if class then
                for _,name in ipairs({"drawText","drawTextCentre"}) do
                    local previous=class[name]
                    if type(previous)=="function" and not P.wrapped[previous] then
                        local function draw(self,text,...)
                            if text=="Viewpoint Third Person" then text=P.text(text) end
                            return previous(self,text,...)
                        end
                        P.wrapped[draw]=true;class[name]=draw
                    end
                end
            end
        end
    end
end
P.install()
for _,name in ipairs({"OnGameBoot","OnMainMenuEnter","OnGameStart"}) do
    if Events and Events[name] and Events[name].Add then Events[name].Add(P.install) end
end

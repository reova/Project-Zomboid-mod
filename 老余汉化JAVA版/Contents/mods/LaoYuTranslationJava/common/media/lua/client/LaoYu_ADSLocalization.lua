if LaoYuADSLocalization then return end
local P={wrapped=setmetatable({}, {__mode="k"}),titles=setmetatable({}, {__mode="k"}),languages=setmetatable({}, {__mode="k"})}
LaoYuADSLocalization=P
local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name()=="CN"
end
function P.text(value)
    if type(value)=="string" and type(LaoYuAdsDisplayText)=="function" then return LaoYuAdsDisplayText(value) end
    return value
end
local manager={}
function manager:MeasureStringX(font,text)return getTextManager():MeasureStringX(font,P.text(text))end
function manager:getFontHeight(font)return getTextManager():getFontHeight(font)end
function LaoYuADSHudTextManager()return manager end
local function measureSmall(text)return getTextManager():MeasureStringX(UIFont.Small,text)end
local function buttonTitles(window)
    for _,child in pairs(window.children or {}) do
        if type(child.title)=="string" and type(child.setTitle)=="function" then
            if not P.titles[child] then
                local previous=child.setTitle
                P.titles[child]=child.title
                child.setTitle=function(self,title,...)
                    P.titles[self]=title
                    return previous(self,P.text(title),...)
                end
            end
            child:setTitle(P.titles[child])
        end
    end
end
local function bindDraw(class)
    if not class then return end
    for _,name in ipairs({"drawText","drawTextCentre","drawTextRight"}) do
        local previous=class[name]
        if type(previous)=="function" and not P.wrapped[previous] then
            local function draw(self,text,x,y,...)
                if self.Type=="PVADSCalibWindow" and type(self.message)=="string"
                        and text==self.message:sub(1,90) then
                    text=P.text(self.message)
                    if type(LaoYuPzoptLayoutText)=="function" then
                        text=LaoYuPzoptLayoutText("clip",text,(self.width or 360)-16,measureSmall)
                    end
                else text=P.text(text) end
                return previous(self,text,x,y,...)
            end
            P.wrapped[draw]=true;class[name]=draw
        end
    end
end
function P.install()
    local mods=getActivatedMods and getActivatedMods()
    if not (mods and mods:contains("ProjectViewpointADS")) then return end
    bindDraw(PVADSOverlay);bindDraw(PVADSCalibWindow)
    if PVADSOverlay and type(LaoYuAdsHookHudManager)=="function" then LaoYuAdsHookHudManager(PVADSOverlay.drawScopeHud) end
    local window=PVADSCalibWindow
    if window and type(window.createChildren)=="function" and not P.wrapped[window.createChildren] then
        local previous=window.createChildren
        local function create(self,...)
            local result=previous(self,...)
            buttonTitles(self);P.languages[self]=chinese()
            return result
        end
        P.wrapped[create]=true;window.createChildren=create
        local previousRender=window.render
        if type(previousRender)=="function" then
            window.render=function(self,...)
                local cn=chinese()
                if P.languages[self]~=cn then buttonTitles(self);P.languages[self]=cn end
                return previousRender(self,...)
            end
        end
    end
    if HaloTextHelper and type(HaloTextHelper.addText)=="function" and not P.wrapped[HaloTextHelper.addText] then
        local previous=HaloTextHelper.addText
        local function halo(player,text,...)
            if text=="Project Viewpoint ADS: another aiming mod is enabled (see console). Sights may not line up." then text=P.text(text) end
            return previous(player,text,...)
        end
        P.wrapped[halo]=true;HaloTextHelper.addText=halo
    end
end
P.install()
for _,name in ipairs({"OnGameBoot","OnMainMenuEnter","OnGameStart"}) do
    if Events and Events[name] and Events[name].Add then Events[name].Add(P.install) end
end

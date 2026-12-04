if LaoYuViewpointNativeLua then return end
local P={original=setmetatable({}, {__mode="k"}),controls=setmetatable({}, {__mode="k"}),
    classes=setmetatable({}, {__mode="k"}),dialogs=setmetatable({}, {__mode="k"})}
LaoYuViewpointNativeLua=P

function P.text(value)
    if type(value)=="string" and type(LaoYuViewpointDisplayText)=="function" then
        return LaoYuViewpointDisplayText(value)
    end
    return value
end

local function page()
    return PZAPI and PZAPI.ModOptions and PZAPI.ModOptions:getOptions("Viewpoint")
end

function P.data()
    local options=page()
    if not options then return end
    for _,row in ipairs(options.data or {}) do
        local original=P.original[row]
        if not original then
            original={name=row.name,tooltip=row.tooltip,text=row.text}
            P.original[row]=original
        end
        if row.type~="keybind" then row.name=P.text(original.name) end
        row.tooltip=P.text(original.tooltip)
        if row.type=="description" then row.text=P.text(original.text) end
    end
end

local function control(button,sourceTitle)
    if type(button)~="table" or P.controls[button] then return end
    local state={title=sourceTitle or button.title,tooltip=button.tooltip}
    P.controls[button]=state
    if type(button.setTitle)=="function" then
        local previous=button.setTitle
        function button:setTitle(title,...)
            state.title=title
            return previous(self,P.text(title),...)
        end
        if state.title then previous(button,P.text(state.title)) end
    end
    if type(button.setTooltip)=="function" then
        local previous=button.setTooltip
        function button:setTooltip(tooltip,...)
            state.tooltip=tooltip
            return previous(self,P.text(tooltip),...)
        end
        if state.tooltip then previous(button,P.text(state.tooltip)) end
    end
end

function P.controlsReady()
    local options=page()
    if not options then return end
    for _,row in ipairs(options.data or {}) do
        if row.type=="button" then control(row.element) end
    end
end

local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name()=="CN"
end

function P.refresh()
    local cn=chinese()
    if P.lastChinese==cn then return end
    P.lastChinese=cn
    P.data()
    for button,state in pairs(P.controls) do
        if state.title and button.setTitle then button:setTitle(state.title) end
        if state.tooltip and button.setTooltip then button:setTooltip(state.tooltip) end
    end
    for dialog,options in pairs(P.dialogs) do
        if dialog.aiming and dialog.aiming.options then
            for i,title in ipairs(options) do dialog.aiming.options[i]=P.text(title) end
        end
    end
end

function P.install()
    local activated=getActivatedMods and getActivatedMods()
    if not (activated and activated:contains("Viewpoint")) then return end
    P.data()
    if not P.mainHooked and MainOptions and type(MainOptions.addModOptionsPanel)=="function" then
        local previous=MainOptions.addModOptionsPanel
        function MainOptions:addModOptionsPanel(...)
            P.data()
            local result=previous(self,...)
            P.controlsReady()
            return result
        end
        P.mainHooked=true
        if type(MainOptions.prerender)=="function" then
            local previousRender=MainOptions.prerender
            function MainOptions:prerender(...)
                P.refresh()
                return previousRender(self,...)
            end
        end
    end
    local dialog=ViewpointPadDialog
    if dialog and not P.classes[dialog] then
        P.classes[dialog]=true
        for _,name in ipairs({"drawText","drawTextCentre","drawTextRight"}) do
            local previous=dialog[name]
            if type(previous)=="function" then
                dialog[name]=function(self,text,...)return previous(self,P.text(text),...)end
            end
        end
        if type(dialog.addAction)=="function" then
            local previous=dialog.addAction
            function dialog:addAction(x,y,title,...)
                local result=previous(self,x,y,P.text(title),...)
                for _,child in pairs(self.children or {}) do
                    if child.target==self and child.title==P.text(title) then control(child,title) end
                end
                return result
            end
        end
        if type(dialog.createChildren)=="function" then
            local previous=dialog.createChildren
            function dialog:createChildren(...)
                local result=previous(self,...)
                if self.aiming and self.aiming.options then
                    local options={}
                    for i,title in ipairs(self.aiming.options) do options[i]=title;self.aiming.options[i]=P.text(title) end
                    P.dialogs[self]=options
                end
                return result
            end
        end
    end
    local wheel=ISBackButtonWheel
    if wheel and type(wheel.addSlice)=="function" then
        wheel.LaoYuViewpointAddSlice=function(self,label,...)return self:addSlice(P.text(label),...)end
        if type(LaoYuViewpointHookLuaDisplay)=="function" then LaoYuViewpointHookLuaDisplay(wheel.addCommands) end
    end
    local prompt=ISButtonPrompt
    if prompt and type(prompt.drawText)=="function" then
        prompt.LaoYuViewpointDrawText=function(self,text,...)return self:drawText(P.text(text),...)end
        if type(LaoYuViewpointHookLuaDisplay)=="function" then LaoYuViewpointHookLuaDisplay(prompt.prerender) end
    end
end
P.install()
for _,name in ipairs({"OnGameBoot","OnMainMenuEnter","OnGameStart"}) do
    if Events and Events[name] and Events[name].Add then Events[name].Add(P.install) end
end

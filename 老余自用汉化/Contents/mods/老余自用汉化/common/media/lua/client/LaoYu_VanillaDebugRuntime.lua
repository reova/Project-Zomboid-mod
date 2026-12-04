-- Vanilla debug display translations; never changes option identifiers/values.
require "LaoYu_FullMenuRuntime"
require "LaoYu_VanillaDebugData"
require "ISUI/ISTickBox"
if LaoYuVanillaDebugRuntime then return end
local D = { data=LaoYuVanillaDebugData or {}, patterns=LaoYuVanillaDebugPatterns or {} }
LaoYuVanillaDebugRuntime = D
local prefixBuckets = {}
for source, entry in pairs(D.data) do
    if entry.prefix then
        local head=source:sub(1,4)
        prefixBuckets[head]=prefixBuckets[head] or {}
        table.insert(prefixBuckets[head],source)
    end
end
for _,sources in pairs(prefixBuckets) do
    table.sort(sources,function(a,b) return #a>#b end)
end
function D.enabled()
    return getDebug and getDebug() and Translator and Translator.getLanguage
        and Translator.getLanguage():name()=="CN"
end
function D.translate(value, contextDisplay)
    local allowed=D.enabled()
    if contextDisplay then allowed=Translator and Translator.getLanguage and Translator.getLanguage():name()=="CN" end
    if type(value)~="string" or not allowed then return value end
    local entry=D.data[value]
    if entry then
        local text=getText(entry.key)
        return text~=entry.key and text or value
    end
    for _,source in ipairs(prefixBuckets[value:sub(1,4)] or {}) do
        if value:sub(1,#source)==source then
            local key=D.data[source].key
            local translated=getText(key)
            if translated~=key then return translated..value:sub(#source+1) end
        end
    end
    for _,row in ipairs(D.patterns) do
        if row.head=="" or value:sub(1,#row.head)==row.head then
            local values={value:match(row.pattern)}
            if #values==row.count then
                local template=getText(row.key)
                if template~=row.key then
                    local i=0
                    local out=template:gsub("%%[-+ #0]*%d*%.?%d*[sdfiugxX]",function()
                        i=i+1;return values[i] or ""
                    end)
                    if i==row.count then return out end
                end
            end
        end
    end
    return value
end
local previous=LaoYuFullMenuRuntime.translate
LaoYuFullMenuRuntime.translate=function(value)
    local translated=D.translate(value)
    return translated~=value and translated or previous(value)
end
-- Native debug flags use their original IDs as labels. Measure translated labels
-- without replacing options[] or the Java BooleanDebugOption stored in optionData.
local widthToFit=ISTickBox.setWidthToFit
function ISTickBox:setWidthToFit(...)
    if self.Type~="DebugOptionsWindow_TickBox" or not D.enabled() then
        return widthToFit(self,...)
    end
    local maxWidth=0
    for i,option in ipairs(self.options) do
        local width=self.leftMargin+self.boxSize
        if option and option~="" then width=width+self.textGap+getTextManager():MeasureStringX(self.font,D.translate(option)) end
        if self.textures[i] then width=width+32 end
        maxWidth=math.max(maxWidth,width)
    end
    self:setWidth(maxWidth)
end
-- New UI Text atoms bypass ISUIElement drawText. Preserve Lua text and send a
-- translated string only to the Java label. Editable text nodes are not touched.
local atoms=setmetatable({},{__mode="k"})
local richPanels=setmetatable({},{__mode="k"})
local paginate=ISRichTextPanel and ISRichTextPanel.paginate
if paginate then
    function ISRichTextPanel:paginate(...)
        richPanels[self]=true
        return paginate(self,...)
    end
end
function D.refreshAtoms()
    for ui in pairs(atoms) do
        if ui.javaObj then ui.javaObj:setText(D.translate(ui.text)) end
    end
    for ui in pairs(richPanels) do ui.textDirty=true end
end
local function installAtoms()
    local UI=PZAPI and PZAPI.UI
    if not UI or type(UI._internalInit)~="function" or D.atomsInstalled then return end
    local init=UI._internalInit
    UI._internalInit=function(ui,...)
        local result=init(ui,...)
        if AtomUIText and ui._ATOM_UI_CLASS==AtomUIText and type(ui.text)=="string" and not atoms[ui] then
            atoms[ui]=true
            local setText=ui.setText
            if type(setText)=="function" then
                ui.setText=function(self,text,...)
                    local result=setText(self,text,...)
                    if self.javaObj then self.javaObj:setText(D.translate(text)) end
                    return result
                end
            end
            if ui.javaObj then ui.javaObj:setText(D.translate(ui.text)) end
        end
        return result
    end
    D.atomsInstalled=true
end
installAtoms()
if Events and Events.OnGameBoot then Events.OnGameBoot.Add(installAtoms) end
local lastEnabled=nil
if Events and Events.OnTick then
    Events.OnTick.Add(function()
        local enabled=D.enabled()
        if lastEnabled~=enabled then lastEnabled=enabled;D.refreshAtoms() end
    end)
end

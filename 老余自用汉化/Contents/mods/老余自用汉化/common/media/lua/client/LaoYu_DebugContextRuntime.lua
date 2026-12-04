require "LaoYu_VanillaDebugRuntime"
require "LaoYu_DebugContextData"
require "ISUI/ISContextMenu"
if LaoYuDebugContextRuntime then return end
local C={data=LaoYuDebugContextData or {}}
LaoYuDebugContextRuntime=C
function C.translate(text)
    if type(text)~="string" or not Translator or not Translator.getLanguage or Translator.getLanguage():name()~="CN" then return text end
    local key=C.data[text]
    if key then local v=getText(key);if v~=key then return v end end
    for _,prefix in ipairs(LaoYuDebugContextPrefixes or {}) do
        if text:sub(1,#prefix)==prefix then
            local key=C.data[prefix];local translated=getText(key)
            if translated~=key then
                local tail=text:sub(#prefix+1)
                if tail=="(On)" or tail=="true" then tail=getText("UI_LaoYu_DebugContext_On") end
                if tail=="(Off)" or tail=="false" then tail=getText("UI_LaoYu_DebugContext_Off") end
                return translated..tail
            end
        end
    end
    local value=LaoYuVanillaDebugRuntime.translate(text,true)
    return value~=text and value or LaoYuFullMenuRuntime.translate(text)
end
-- Scope generic Add/Debug/category wording to context menus only.
local draw=ISContextMenu.drawText
function ISContextMenu:drawText(text,...)
    return draw(self,C.translate(text),...)
end
-- Work even when another UI implementation cached its own drawText method.
-- Temporary names also let the original renderer measure the translated width.
local render=ISContextMenu.render
function ISContextMenu:render(...)
    local originals={}
    for _,option in ipairs(self.options or {}) do
        local text=C.translate(option.name)
        if text~=option.name then
            originals[#originals+1]={option=option,name=option.name}
            option.name=text
        end
    end
    local ok,result=pcall(render,self,...)
    for _,entry in ipairs(originals) do entry.option.name=entry.name end
    if not ok then error(result) end
    return result
end

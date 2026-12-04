-- Template: generated data is supplied separately, using private CN keys.
require "ISUI/ISUIElement"
require "ISUI/ISRichTextPanel"
require "LaoYu_FullMenuData"
if LaoYuFullMenuRuntime then return end
LaoYuFullMenuRuntime = {}
local P = LaoYuFullMenuRuntime
local data = LaoYuFullMenuData or {}
local patterns = {}
local prefixes = {}
for source, entry in pairs(data) do
    if entry.prefix then
        local head = source:sub(1,4)
        prefixes[head] = prefixes[head] or {}
        table.insert(prefixes[head], source)
    end
end
local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name() == "CN"
end
local function active(entry)
    if not getActivatedMods then return false end
    local mods = getActivatedMods()
    if not mods then return false end
    for _, id in ipairs(entry.mods or {}) do
        if mods:contains(id) then return true end
    end
    return false
end
function P.translate(value)
    if type(value) ~= "string" then return value end
    local entry = data[value]
    local suffix = ""
    if not entry then
        for _, source in ipairs(prefixes[value:sub(1,4)] or {}) do
            local candidate = data[source]
            if value:sub(1,#source) == source and active(candidate) then
                entry = candidate
                suffix = value:sub(#source+1)
                break
            end
        end
    end
    if not entry and chinese() then
        for _,row in pairs(patterns) do
            if row.head=="" or value:sub(1,#row.head)==row.head then
                local values={value:match(row.pattern)}
                if #values==row.count and active(row) then
                    local template=getText(row.key)
                    if template~=row.key then
                        local index=0
                        local text=template:gsub("%%[-+ #0]*%d*%.?%d*[sdfiugxX]",function()
                            index=index+1;return values[index] or ""
                        end)
                        if index==row.count then return text end
                    end
                end
            end
        end
    end
    if not entry or not chinese() or not active(entry) then return value end
    local translated = getText(entry.key)
    if translated == entry.key then return value end
    return translated .. suffix
end
-- Extend the captured registry without replacing earlier module registrations.
function P.register(entries)
    for source, entry in pairs(entries or {}) do
        local prior=data[source]
        if prior then
            local seen={}
            for _,id in ipairs(entry.mods or {}) do seen[id]=true end
            for _,id in ipairs(prior.mods or {}) do
                if not seen[id] then entry.mods[#entry.mods+1]=id;seen[id]=true end
            end
        end
        data[source]=entry
        if entry.pattern then patterns[source]=entry end
    end
end
-- Translate only the text submitted for rendering. Internal option names,
-- selected values, callbacks, network payloads and saved data remain original.
for _, name in ipairs({"drawText", "drawTextCentre", "drawTextRight", "drawTextStatic", "drawTextCentreStatic", "drawTextRightStatic", "drawTextZoomed", "drawTextUntrimmed"}) do
    local previous = ISUIElement[name]
    if type(previous) == "function" then
        ISUIElement[name] = function(self, value, ...)
            return previous(self, P.translate(value), ...)
        end
    end
end
local paginate = ISRichTextPanel.paginate
if type(paginate) == "function" then
    function ISRichTextPanel:paginate(...)
        local original = self.text
        local translated = P.translate(original)
        if translated == original then return paginate(self, ...) end
        self.text = translated
        local ok, result = pcall(paginate, self, ...)
        self.text = original
        if not ok then error(result) end
        return result
    end
end
local render = ISRichTextPanel.render
if type(render) == "function" then
    function ISRichTextPanel:render(...)
        local language = chinese()
        if self._laoyuFullMenuLanguage ~= language then
            self._laoyuFullMenuLanguage = language
            self.textDirty = true
        end
        return render(self, ...)
    end
end

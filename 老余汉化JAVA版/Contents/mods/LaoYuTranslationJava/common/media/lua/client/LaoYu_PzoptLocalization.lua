require "ISUI/ISUIElement"
require "ISUI/ISRichTextPanel"
require "LaoYu_PzoptData"
if LaoYuPzoptLocalization then return end
LaoYuPzoptLocalization = { enabled = false, depth = 0 }
local P = LaoYuPzoptLocalization
local data = LaoYuPzoptData or {}
local heads, caches, counts = {}, { general = {}, quality = {} }, { general = 0, quality = 0 }
local panels = { "pzoptPanel" }
local labels = { "pzoptOverlayOption", "pzoptUpdateOption", "pzoptCompatOption", "pzoptMenuOption" }
local classes = { "PzoptPreview", "PzoptBezierPlot", "PzoptRowInfo", "PzoptSidebar", "PzoptUpdateDialog", "PzoptCompatDialog", "PZOptInstallHelper",
    "PzoptMainMenu", "PzoptMenuList", "PzoptMenuControl", "PzoptMenuSidebar", "PzoptMenuImpact", "PzoptMenuClips" }
local classNames, wrappers = {}, setmetatable({}, { __mode = "k" })
local upperData = {}
local unrelated = setmetatable({}, { __mode = "k" })
for _, name in ipairs(classes) do classNames[name] = true end
-- The menu's detail text breaks words over 32 characters after / \ - _ . (pzopt_mainscreen_menu.lua breakLong), so such a
-- sentence reaches us with those spaces added: index that variant too.
local function breakLong(t)
    return (string.gsub(t, "%S+", function(w)
        if #w <= 32 or string.sub(w, 1, 1) == "<" then return w end
        return (string.gsub(w, "([/\\%-_%.])", "%1 "))
    end))
end
local alias = {}
for source in pairs(data) do
    local broken = breakLong(source)
    if broken ~= source and not data[broken] then
        alias[broken] = source
        local head = broken:sub(1, 1)
        heads[head] = heads[head] or {}
        heads[head][#heads[head] + 1] = broken
    end
end
for source in pairs(data) do
    if #source < 80 and source:match("^[A-Z][A-Za-z /%-]+$") then upperData[string.upper(source)] = data[source] end
    if source ~= "" then
        local head = source:sub(1, 1)
        heads[head] = heads[head] or {}
        heads[head][#heads[head] + 1] = source
    end
end
for _, list in pairs(heads) do table.sort(list, function(a, b) return #a > #b end) end

local function chinese()
    return P.enabled and Translator and Translator.getLanguage and Translator.getLanguage():name() == "CN"
end
local function identifier(c)
    return c ~= "" and (c:match("[%w_.$]") ~= nil or c == "/" or c == "\\" or c == ":" or c == "-")
end
local function qualityContext(node)
    for _ = 1, 16 do
        if type(node) ~= "table" then return false end
        if node.parentCombo then node = node.parentCombo end
        if node._laoyuPzoptKey == "upscalerQuality" or (node.entry and node.entry.key == "upscalerQuality") then return true end
        node = node.parent
    end
    return false
end
local function replacement(source, quality)
    local entry = data[source] or upperData[source] or data[alias[source]]
    local key = quality and source == "ultra" and "UI_LaoYu_Pzopt_UltraPerformance" or (entry and entry.key)
    local value = key and getText(key)
    return value and value ~= key and value or source
end
local function dynamicText(value)
    for _, row in ipairs(LaoYuPzoptDynamic or {}) do
        local a, b = value:match(row.pattern)
        if a then
            local format = getText(row.key)
            if format ~= row.key then
                if b then return string.format(format, a, row.rawSecond and b or P.translate(b)) end
                return string.format(format, a)
            end
        end
    end
end
function P.translate(value, owner)
    if not chinese() or type(value) ~= "string" or value == "" then return value end
    if value:match("^%a:[/\\]") or value:match("^/") or value:match("^powershell[%s%.]")
            or value:match("^pwsh%s") or value:match("^bash%s") or value:match("^sh%s") then return value end
    local quality = value:find("ultra", 1, true) and qualityContext(owner) or false
    local bank = quality and "quality" or "general"
    local cache = caches[bank]
    if cache[value] ~= nil then return cache[value] end
    local translated
    if not data[value] and not upperData[value] then translated = dynamicText(value) end
    if translated then
        -- The complete dynamic message keeps its original query and numbers.
    elseif data[value] or upperData[value] then translated = replacement(value, quality)
    elseif not value:find("[A-Za-z]") then return value
    else
        local out, pos = {}, 1
        while pos <= #value do
            local found
            for _, source in ipairs(heads[value:sub(pos, pos)] or {}) do
                if value:sub(pos, pos + #source - 1) == source then
                    local left, right = value:sub(pos - 1, pos - 1), value:sub(pos + #source, pos + #source)
                    if not (identifier(source:sub(1, 1)) and identifier(left))
                            and not (identifier(source:sub(-1)) and identifier(right)) then found = source; break end
                end
            end
            if found then out[#out + 1] = replacement(found, quality); pos = pos + #found
            else out[#out + 1] = value:sub(pos, pos); pos = pos + 1 end
        end
        translated = table.concat(out)
    end
    if counts[bank] >= 512 then cache = {}; caches[bank], counts[bank] = cache, 0 end
    cache[value], counts[bank] = translated, counts[bank] + 1
    return translated
end
local function font(value)
    if not chinese() or not UIFont then return value end
    if value == UIFont.CodeSmall then return UIFont.Small end
    if value == UIFont.CodeMedium then return UIFont.Medium end
    if value == UIFont.CodeLarge then return UIFont.Large end
    return value
end
local function scoped(node)
    if not P.enabled then return false end
    if type(node) ~= "table" then return false end
    if node.parentCombo then return scoped(node.parentCombo) end
    if node._laoyuPzopt or classNames[node.Type] then return true end
    if unrelated[node] then return false end
    local original = node
    local options = MainOptions and MainOptions.instance
    local screen = MainScreen and MainScreen.instance
    for _ = 1, 16 do
        if type(node) ~= "table" then break end
        -- The shared dropdown must follow its current parent, never a permanent tag.
        if node.parentCombo then node = node.parentCombo end
        if node._laoyuPzopt or classNames[node.Type] then return true end
        if options then for _, field in ipairs(panels) do if node == options[field] then return true end end end
        if screen then for _, field in ipairs(labels) do if node == screen[field] then return true end end end
        node = node.parent
    end
    unrelated[original] = true
    return false
end
local function pack(...) return { n = select("#", ...), ... } end
local reverse, searchCache
function P.search(value)
    if not chinese() or type(value) ~= "string" or value == "" then return value end
    if searchCache and searchCache[value] then return searchCache[value] end
    if not reverse then
        reverse, searchCache = {}, {}
        for source, entry in pairs(data) do
            local translated = getText(entry.key)
            if translated ~= "" and translated ~= entry.key and not reverse[translated] then reverse[translated] = source end
        end
        for word, key in pairs(LaoYuPzoptSearch or {}) do reverse[getText(key)] = word end
    end
    local found = reverse[value]
    if found then searchCache[value] = found; return found end
    local result = value:gsub("%S+", function(word) return reverse[word] or word end)
    searchCache[value] = result
    return result
end
local function richLanguage(self)
    if type(self) == "table" and self.text and type(self.paginate) == "function" then
        local cn = chinese()
        if self._laoyuPzoptChinese ~= cn then self.textDirty = true; self._laoyuPzoptChinese = cn end
    end
end
local function callScoped(fn, self, method, ...)
    richLanguage(self)
    if P.depth > 0 or not chinese() then return fn(self, ...) end
    P.depth, P.owner = 1, self
    local getter
    if method == "prerender" and self._laoyuPzoptSearch and type(self.getText) == "function" then
        getter = self.getText
        self.getText = function(owner, ...) return P.search(getter(owner, ...)) end
    end
    local result = pack(pcall(fn, self, ...))
    if getter then self.getText = getter end
    P.depth, P.owner = 0, nil
    if not result[1] then error(result[2]) end
    return unpack(result, 2, result.n)
end
local function wrap(owner, name, predicate, after)
    if not owner or type(owner[name]) ~= "function" or wrappers[owner[name]] then return end
    local previous = owner[name]
    local fn
    if after then
        fn = function(self, ...)
            if predicate(self) then richLanguage(self) end
            local result
            if predicate(self) then result = pack(callScoped(previous, self, name, ...))
            else result = pack(previous(self, ...)) end
            after(self)
            return unpack(result, 1, result.n)
        end
    else
        fn = function(self, ...)
            local inside = predicate(self)
            if inside then richLanguage(self) end
            if chinese() and inside then return callScoped(previous, self, name, ...) end
            return previous(self, ...)
        end
    end
    wrappers[fn], owner[name] = true, fn
end
local function markElement(element)
    if type(element) ~= "table" or element.parentCombo then return end
    element._laoyuPzopt = true
    for _, method in ipairs({ "render", "prerender", "drawMouseTooltip", "onMouseUp", "onMouseDown", "onJoypadDown", "onChange" }) do
        wrap(element, method, function() return true end)
    end
    for _, child in pairs(element.children or {}) do markElement(child) end
end
local addChild = ISUIElement.addChild
if type(addChild) == "function" then
    function ISUIElement:addChild(child, ...)
        if P.depth > 0 or scoped(self) then markElement(child) end
        return addChild(self, child, ...)
    end
end
local originalManager = getTextManager
local manager, proxy
if originalManager then
    getTextManager = function()
        local current = originalManager()
        if P.depth <= 0 or not chinese() then return current end
        if current ~= manager then
            manager = current
            proxy = setmetatable({}, { __index = function(t, name)
                local fn = function(_, ...)
                    local args = pack(...)
                    args[1] = font(args[1])
                    if name == "WrapText" or name == "MeasureStringX" or name == "MeasureStringY" then
                        args[2] = P.translate(args[2], P.owner)
                    end
                    return manager[name](manager, unpack(args, 1, args.n))
                end
                rawset(t, name, fn)
                return fn
            end })
        end
        return proxy
    end
end
local function displayText(self, value)
    if self.Type == "ISTextEntryBox" and type(self.getText) == "function" and value == self:getText() then return value end
    local tabs = MainOptions and MainOptions.instance and MainOptions.instance.tabs
    if P.depth > 0 or scoped(self) or (self == tabs and value == "PZ Optimization") then
        return P.translate(value, self)
    end
    return value
end
for _, name in ipairs({ "drawText", "drawTextCentre", "drawTextRight", "drawTextStatic", "drawTextCentreStatic", "drawTextRightStatic", "drawTextUntrimmed" }) do
    local previous = ISUIElement[name]
    if type(previous) == "function" then
        ISUIElement[name] = function(self, value, x, y, r, g, b, a, f)
            local translated = displayText(self, value)
            if P.depth > 0 or scoped(self) then f = font(f) end
            return previous(self, translated, x, y, r, g, b, a, f)
        end
    end
end
local zoomed = ISUIElement.drawTextZoomed
if type(zoomed) == "function" then
    function ISUIElement:drawTextZoomed(value, x, y, zoom, r, g, b, a, f)
        local translated = displayText(self, value)
        if P.depth > 0 or scoped(self) then f = font(f) end
        return zoomed(self, translated, x, y, zoom, r, g, b, a, f)
    end
end
local paginate = ISRichTextPanel.paginate
if type(paginate) == "function" then
    function ISRichTextPanel:paginate(...)
        if P.depth <= 0 and not scoped(self) then return paginate(self, ...) end
        local original, oldFont = self.text, self.defaultFont
        self.text, self.defaultFont = P.translate(original, self), font(oldFont)
        local result = pack(pcall(paginate, self, ...))
        self.text, self.defaultFont = original, oldFont
        if not result[1] then error(result[2]) end
        return unpack(result, 2, result.n)
    end
end
local function prepareTabs(options)
    if not options then return end
    local tabs = options.tabs
    if tabs then
        wrap(tabs, "onActivateView", function()
            local view = tabs:getActiveView()
            for _, field in ipairs(panels) do if view == options[field] then return true end end
            return false
        end, function()
            for _, field in ipairs(panels) do markElement(options[field]) end
        end)
    end
    for _, field in ipairs(panels) do markElement(options[field]) end
    for _, field in ipairs({ "pzoptSearch" }) do
        local state = options[field]
        if state and state.entry then state.entry._laoyuPzoptSearch = true; markElement(state.entry) end
    end
    if options.pzoptMenuCombo then
        markElement(options.pzoptMenuCombo)
        for _, child in pairs(options.mainPanel and options.mainPanel.children or {}) do
            if child.name == "Menu framerate" then markElement(child) end
        end
    end
    for _, option in ipairs(options.gameOptions and options.gameOptions.options or {}) do
        if option.pzoptKey and option.control then option.control._laoyuPzoptKey = option.pzoptKey end
    end
end
local layoutCache, layoutCount, measures = {}, 0, {}
function P.layoutFactory(kind, previous)
    if kind == "wrapText" then
        local inner = P.layoutFactory("wrap", function(f, value, width) return previous(value, f, width) end)
        return function(value, f, width) return inner(f, value, width) end
    end
    if kind == "first" then
        return function(value)
            if P.depth <= 0 or not chinese() then return previous(value) end
            local translated = P.translate(value)
            local bank = layoutCache.first
            if not bank then bank = {}; layoutCache.first = bank end
            if bank[translated] ~= nil then return bank[translated] end
            local result = LaoYuPzoptLayoutText("first", translated)
            bank[translated] = result
            return result
        end
    end
    return function(f, value, width)
        if P.depth <= 0 or not chinese() then return previous(f, value, width) end
        local translated = P.translate(value)
        if layoutCount >= 1024 then layoutCache, layoutCount = {}, 0 end
        local mode = layoutCache[kind]
        if not mode then mode = {}; layoutCache[kind] = mode end
        local fonts = mode[f]
        if not fonts then fonts = {}; mode[f] = fonts end
        local bank = fonts[width]
        if not bank then bank = {}; fonts[width] = bank end
        if bank[translated] ~= nil then return bank[translated] end
        if not measures[f] then measures[f] = function(text) return getTextManager():MeasureStringX(font(f), text) end end
        local result = LaoYuPzoptLayoutText(kind, translated, width, measures[f])
        bank[translated], layoutCount = result, layoutCount + 1
        return result
    end
end
local layoutRoots = setmetatable({}, { __mode = "k" })
local function hookLayout(root)
    if not root or layoutRoots[root] or type(LaoYuPzoptHookLayout) ~= "function"
            or type(LaoYuPzoptLayoutText) ~= "function" then return end
    LaoYuPzoptHookLayout(root, P.layoutFactory)
    layoutRoots[root] = true
end
local function install()
    -- The base game and early startup may not expose PZ Optimization's API.
    local ok, has = pcall(function()
        if type(getPerformance) ~= "function" then return false end
        local performance = getPerformance()
        if not performance or type(performance.hasPzoptOptions) ~= "function" then return false end
        return performance:hasPzoptOptions()
    end)
    local mods = getActivatedMods and getActivatedMods()
    P.enabled = (ok and has) or (mods and mods:contains("PZ_Optimization")) or false
    caches, counts = { general = {}, quality = {} }, { general = 0, quality = 0 }
    reverse, searchCache = nil, nil
    unrelated = setmetatable({}, { __mode = "k" })
    if not P.enabled then return end
    for _, name in ipairs(classes) do
        local class = _G[name]
        if class then
            hookLayout(class)
            local names = {}
            for method, fn in pairs(class) do if type(fn) == "function" then names[#names + 1] = method end end
            for _, method in ipairs(names) do wrap(class, method, function() return true end) end
        end
    end
    hookLayout(PzoptOptionsNavigate)
    -- Pzopt uses create's function identity for deferred page construction.
    for _, name in ipairs({ "toUI", "setVisible" }) do wrap(MainOptions, name, function() return false end, prepareTabs) end
    wrap(MainOptions, "pzoptAddOptimizationsPanel", function() return true end, prepareTabs)
    if GameOption and type(GameOption.new) == "function" and not wrappers[GameOption.new] then
        local previous = GameOption.new
        local fn = function(self, name, control, ...)
            local option = previous(self, name, control, ...)
            if type(name) == "string" and name:sub(1, 6) == "pzopt." and control then
                control._laoyuPzoptKey = name:sub(7)
                markElement(control)
            end
            return option
        end
        wrappers[fn], GameOption.new = true, fn
    end
    prepareTabs(MainOptions and MainOptions.instance)
    for _, method in ipairs({ "render", "prerender", "onMouseUp", "onJoypadDown" }) do wrap(ISComboBoxPopup, method, scoped) end
    for _, class in ipairs({ ISModalDialog or {}, ISRichTextPanel or {} }) do
        local old = class.new
        if type(old) == "function" and not wrappers[old] then
            local fn = function(self, ...)
                local result = old(self, ...)
                if P.depth > 0 then markElement(result) end
                return result
            end
            wrappers[fn], class.new = true, fn
        end
    end
end
P.install, P.prepare = install, prepareTabs
install()
for _, event in ipairs({ "OnGameBoot", "OnMainMenuEnter", "OnGameStart" }) do
    if Events and Events[event] then Events[event].Add(install) end
end

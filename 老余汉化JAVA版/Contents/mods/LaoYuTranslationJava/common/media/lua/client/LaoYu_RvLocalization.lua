require "LaoYu_RvData"
if LaoYuRvLocalization then return end
-- Viewpoint - 3D RVs and Viewpoint - 3D RV Van write their texts into Lua and Java code, so they are translated where they are shown:
-- player speech (Say), context menus and radial slices, the RV windows, container tabs, the placement label and Viewpoint's interact menu.
-- contexts: M = menu built by the RV controls, A = any menu or tab, S = Say, W = RV windows, H = placement label; exact texts apply everywhere
local P = { depth = 0, banks = {}, count = 0 }
LaoYuRvLocalization = P
local text, patterns = LaoYuRvText or {}, LaoYuRvPatterns or {}
local wrapped = setmetatable({}, { __mode = "k" })
local windows = { GridRVBatteryUI = true, GridRVWaterUI = true, DWVFBatteryBay = true, DWVFWaterTank = true }
local function pack(...) return { n = select("#", ...), ... } end
local function chinese()
    return Translator and Translator.getLanguage and Translator.getLanguage():name() == "CN"
end
local function allowed(where, context)
    return where == context or (where == "A" and context == "M")
end
local function lookup(value, context)
    local key = text[value]
    if key then
        local zh = getText(key)
        if zh ~= key then return zh end
        return nil
    end
    if not context then return nil end
    for _, row in ipairs(patterns) do
        if allowed(row[3], context) then
            local parts = { value:match(row[1]) }
            if parts[1] then
                for _, index in ipairs(row[4]) do parts[index] = P.text(parts[index], context) end
                local format = getText(row[2])
                if format ~= row[2] then return string.format(format, unpack(parts)) end
                return nil
            end
        end
    end
end
function P.text(value, context)
    if type(value) ~= "string" or value == "" then return value end
    if not context and not text[value] then return value end
    if not chinese() then return value end
    local bank = P.banks[context or "-"]
    if not bank then bank = {}; P.banks[context or "-"] = bank end
    local hit = bank[value]
    if hit ~= nil then return hit or value end
    local result = lookup(value, context)
    if result or context ~= "H" then
        if P.count >= 2048 then P.banks, P.count = {}, 0; bank = {}; P.banks[context or "-"] = bank end
        bank[value], P.count = result or false, P.count + 1
    end
    return result or value
end
local function inWindow(node)
    for _ = 1, 4 do
        if type(node) ~= "table" then return false end
        if windows[node.Type] then return true end
        node = node.parent
    end
    return false
end
local function scope(owner, name)
    local previous = owner and owner[name]
    if type(previous) ~= "function" or wrapped[previous] then return end
    local function fn(...)
        P.depth = P.depth + 1
        local result = pack(pcall(previous, ...))
        P.depth = P.depth - 1
        if not result[1] then error(result[2], 0) end
        return unpack(result, 2, result.n)
    end
    wrapped[fn] = true
    owner[name] = fn
end
local function menuContext() return P.depth > 0 and "M" or "A" end
local function textArguments(context, ...)
    local args = pack(...)
    for i = 1, args.n do
        if type(args[i]) == "string" then args[i] = P.text(args[i], context) end
    end
    return unpack(args, 1, args.n)
end
-- the first argument after self is the label: menu options, radial slices and the UI element text calls
local function labelled(owner, name, context)
    local previous = owner and owner[name]
    if type(previous) ~= "function" or wrapped[previous] then return end
    local function fn(self, label, ...)
        return previous(self, P.text(label, type(context) == "function" and context(self) or context), ...)
    end
    wrapped[fn] = true
    owner[name] = fn
end
local function javaIndex(class, instance)
    local ok, index = pcall(function()
        if instance ~= nil then
            local meta = getmetatable(instance)
            if type(meta) == "table" and type(meta.__index) == "table" then return meta.__index end
        end
        local metas = __classmetatables
        if metas and class and class.class then
            local meta = metas[class.class]
            return meta and meta.__index
        end
    end)
    return ok and type(index) == "table" and index or nil
end
local function javaMethod(index, name, context)
    local previous = index and index[name]
    if type(previous) ~= "function" or wrapped[previous] then return end
    local function fn(self, ...) return previous(self, textArguments(context, ...)) end
    wrapped[fn] = true
    rawset(index, name, fn)
end
local function translateHarvest(result)
    if type(result.title) == "string" then result.title = P.text(result.title, "M") end
    if type(result.labels) == "table" then
        for i, label in ipairs(result.labels) do result.labels[i] = P.text(label, "M") end
    end
end
local function installInteract()
    local interact = ViewpointInteract
    if not interact or interact.laoyuRvWrapped or not (interact.gridRVWrapped or interact.gridVansWrapped or interact.dwvfWrapped) then return end
    interact.laoyuRvWrapped = true
    for _, name in ipairs({ "harvestVehicle", "harvest" }) do
        local previous = interact[name]
        if type(previous) == "function" then
            interact[name] = function(...)
                local result = pack(previous(...))
                if chinese() and type(result[1]) == "table" then
                    P.depth = P.depth + 1
                    pcall(translateHarvest, result[1])
                    P.depth = P.depth - 1
                end
                return unpack(result, 1, result.n)
            end
        end
    end
end
local function installTabs()
    local previous = ISInventoryPage and ISInventoryPage.addContainerButton
    if type(previous) ~= "function" or wrapped[previous] then return end
    local function fn(...)
        local button = previous(...)
        if type(button) == "table" and chinese() then
            button.name, button.tooltip = P.text(button.name, "A"), P.text(button.tooltip, "A")
        end
        return button
    end
    wrapped[fn] = true
    ISInventoryPage.addContainerButton = fn
end
local function installDropBoxTips()
    local previous = ISItemDropBox and ISItemDropBox.activateToolTip
    if type(previous) ~= "function" or wrapped[previous] then return end
    local fields = { "toolTipText", "toolTipTextItem", "toolTipTextLocked" }
    local function fn(self, ...)
        if not chinese() or self.toolTip then return previous(self, ...) end
        local original = {}
        for _, field in ipairs(fields) do
            local value = self[field]
            if type(value) == "string" then original[field] = value; self[field] = P.text(value, "W") end
        end
        local result = pack(pcall(previous, self, ...))
        for field, value in pairs(original) do self[field] = value end
        if not result[1] then error(result[2], 0) end
        return unpack(result, 2, result.n)
    end
    wrapped[fn] = true
    ISItemDropBox.activateToolTip = fn
end
function P.install()
    scope(GridRVControls, "use")
    scope(GridVansControls, "use")
    scope(DWVFControls, "use")
    local mods=getActivatedMods and getActivatedMods()
    P.deadworks=mods and (mods:contains("DeadWorksNomadRV") or mods:contains("DeadWorksDaleRV")) or false
    if not P.branchHooked and LaoYuRvBranchKeys and LaoYuRvBranchKeys.IGUI_GridRV_BackupNotice then
        local previous=getText
        getText=function(key,...)
            local alias=P.deadworks and LaoYuRvBranchKeys[key]
            return previous(alias and chinese() and alias or key,...)
        end
        P.branchHooked=true
    end
    labelled(ISContextMenu, "addOption", menuContext)
    labelled(ISRadialMenu, "addSlice", menuContext)
    for _, name in ipairs({ "drawText", "drawTextCentre", "drawTextRight" }) do
        labelled(ISUIElement, name, function(self) return inWindow(self) and "W" or nil end)
    end
    installInteract()
    installTabs()
    installDropBoxTips()
    javaMethod(javaIndex(IsoPlayer), "Say", "S")
    local manager = getTextManager and getTextManager()
    if manager then javaMethod(javaIndex(nil, manager), "DrawStringCentre", "H") end
end
P.install()
for _, event in ipairs({ "OnGameBoot", "OnMainMenuEnter", "OnGameStart", "OnTick" }) do
    if Events and Events[event] and Events[event].Add then Events[event].Add(event == "OnTick" and installInteract or P.install) end
end

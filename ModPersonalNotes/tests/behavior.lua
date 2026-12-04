local prefix = "Contents/mods/ModPersonalNotes/42/media/lua/"
local Store = dofile(prefix .. "shared/ModPersonalNotes/Store.lua")
local files, fail = {}, false
function cacheFileExists(path) return files[path] ~= nil end
function getFileReader(path)
    local raw = files[path]
    if raw == nil then return nil end
    local cursor = 1
    return {
        readLine = function()
            if cursor > #raw then return nil end
            local ending = raw:find("\n", cursor, true)
            local line = raw:sub(cursor, ending and ending - 1 or #raw)
            cursor = ending and ending + 1 or #raw + 1
            return line
        end,
        close = function() end
    }
end
function getFileWriter(path)
    if fail then return nil end
    return {write = function(self, value) files[path] = value end, close = function() end}
end
local cn = string.char(0x4E2D, 0x6587)
local emoji = string.char(0xD83D, 0xDE00)
local id = "../CON/mod:" .. cn
local note = cn .. "\n\n[vehicle] 100% + (compat)\n" .. emoji .. "\n"
assert(Store.save(id, note))
assert(Store.path(id):match("^ModPersonalNotes/[%x]+%.txt$"))
Store.cache = {}
assert(Store.get(id) == note)
assert(Store.save(id, "new"))
assert(Store.unpack(id, files[Store.path(id) .. ".bak.txt"]) == note)
fail = true
assert(not Store.save(id, "lost"))
assert(Store.get(id) == "new")
fail = false
assert(Store.save(id, ""))
Store.cache = {}
assert(Store.get(id) == "")
assert(Store.save(id, note))
assert(Store.save(id, "second"))
files[Store.path(id)] = "interrupted"
Store.cache = {}
local recovered, readError = Store.get(id)
assert(recovered == note and readError)
assert(Store.save(id, "repaired"))
assert(Store.get(id) == "repaired")
files[Store.path(id)] = nil
Store.cache = {}
assert(Store.get(id) == note)
assert(Store.save(id, "restored missing primary"))
assert(not pcall(Store.unpack, "other", Store.pack(id, note)))
assert(not pcall(Store.unpack, id, Store.pack(id, note):sub(1, -2)))
assert(not Store.save(id, string.rep("x", Store.MAX_LENGTH + 1)))

-- Use the actual game's base filter and actual ModTag wrapper.
function require(name)
    if name == "ModPersonalNotes/Store" then return Store end
end
function isServer() return false end
ModSelector = { ModListBox = {new = function() end}, ModListPanel = {updateView = function() end} }
function ModSelector:onKeyRelease() self.accepted = true end
dofile(GAME_LUA .. "/OptionScreens/ModSelector/ModSelectorModel.lua")
function table.wipe(t) for key in pairs(t) do t[key] = nil end end
dofile(MODTAG_LUA)
local function mod(mid, name, cat, active, favorite)
    return {modId = mid, name = name, category = cat, isActive = active, favorite = favorite,
        modInfo = {getId = function() return mid end, getName = function() return name end,
            getWorkshopID = function() return "12345" end, getDescription = function() return "Original " .. mid end,
            getPosterCount = function() return 1 end, getPoster = function() return "cover" end,
            getVersionMin = function() end, getVersionMax = function() end,
            getSource = function() return "Steam" end, getDir = function() return "/mods/" .. mid end,
            getUrl = function() return "" end, getAuthor = function() return "Author" end,
            getModVersion = function() return "1.0" end, isAvailableSelf = function() return true end,
            getRequire = function() return {} end, getIncompatible = function() return {} end}}
end
local a, b, c = mod("a", "Truck", "vehicle", true, true), mod("b", "Library", "features", false, false), mod("c", "Car", "vehicle", true, false)
local model = {sortedMods = {a, b, c}, currentMods = {}}
setmetatable(model, {__index = ModSelector.Model})
Store.save("a", cn .. " [Vehicle] 100% + (towing)")
Store.save("b", cn .. " library")
Store.save("c", cn .. " trailer")

-- Minimal controls retain the methods used by the extension.
local Control = {}
function Control:initialise() self.children = self.children or {} end
function Control:instantiate()
    self.javaObject = {setRenderClippedChildren = function(java, enabled) java.renderClipped = enabled end}
end
function Control:setX(v) self.x = v end
function Control:setY(v) self.y = v end
function Control:setWidth(v) self.width = v end
function Control:setHeight(v) self.height = v end
function Control:setTitle(v) self.title = v end
function Control:setText(v) self.value = v; if self.onTextChange then self:onTextChange() end end
function Control:getInternalText() return self.value or "" end
function Control:setEditable(v) self.editable = v end
function Control:setVisible(v) assert(type(v) == "boolean"); self.visible = v end
function Control:setEnable(v) self.enable = v end
function Control:setMultipleLine(v) self.multiline = v end
function Control:setMaxLines(v) self.maxLines = v end
function Control:setMaxTextLength(v) self.limit = v end
function Control:setSelectable(v) self.selectable = v end
function Control:setPlaceholderText(v) self.placeholder = v end
function Control:focus() self.focused = true end
function Control:unfocus() self.focused = false end
function Control:isFocused() return self.focused end
function Control:setYScroll(v) self.scroll = math.min(0, math.max(-(math.max(0, (self.scrollHeight or 0) - self.height)), v)) end
function Control:getYScroll() return self.scroll or 0 end
function Control:getY() return self.y end
function Control:getHeight() return self.height end
function Control:getWidth() return self.width end
function Control:getBottom() return self.y + self.height end
function Control:getIsVisible() return self.visible ~= false end
function Control:getChildren() return self.children end
function Control:recalcSize() end
function Control:noBackground() end
function Control:setScrollChildren(v) self.scrollChildren = v end
function Control:setScrollHeight(v) self.scrollHeight = v; self:setYScroll(self:getYScroll()) end
function Control:getScrollAreaWidth() return self.width - (self.vscroll and self.vscroll.width or 0) end
function Control:removeScrollBars() self.vscroll = nil end
function Control:addScrollBars() self.vscroll = {width = 13, getWidth = function(self) return self.width end} end
function Control:setAnchorLeft() end
function Control:setAnchorRight() end
function Control:setAnchorTop() end
function Control:setAnchorBottom() end
function Control:setCapture(v) self.capture = v end
local mouseY = 0
function Control:getAbsoluteY() return self.y + (self.parent and self.parent:getAbsoluteY() + self.parent:getYScroll() or 0) end
function Control:getMouseY() return mouseY - self:getAbsoluteY() - self:getYScroll() end
function Control:getMouseX() return self.testMouseX or 0 end
function Control:isMouseOver() return self.testHovered or false end
function Control:setStencilRect(x, y, width, height) self.stencil = {width, height} end
function Control:clearStencilRect() self.stencil = nil; self.stencilCleared = true end
function Control:prerender() end
function Control:render() end
function Control:drawRect() end
function Control:drawRectBorder() end
function Control:drawTextCentre() end
function Control:renderJoypadFocus() end
function Control:drawTextureScaled(tex, x, y, width, height) self.cover = {x, y, width, height} end
function Control:drawTextureScaledAspect() end
function Control:paginate() end
function Control:removeChild(v)
    for i = #self.children, 1, -1 do if self.children[i] == v then table.remove(self.children, i) end end
end
function Control:addChild(v)
    if v.parent and v.parent ~= self then v.parent:removeChild(v) end
    self.children[#self.children + 1] = v
    v.parent = self
end
function Control:drawText(value, x, y) self.lastTextY = y end
local function control(value, x, y, w, h)
    return setmetatable({value = value, x = x, y = y, width = w, height = h, children = {},
        borderColor = {r = 1, g = 1, b = 1, a = 1}}, {__index = Control})
end
ISTextEntryBox = {new = function(self, ...) return control(...) end}
ISButton = {new = function(self, x, y, w, h, title) local o = control("", x, y, w, h); o.title = title; return o end}
local function event()
    return {Add = function() end}
end
Events = {OnMainMenuEnter = event(), OnFETick = event()}
UIFont = {Small = 1}
Keyboard = {KEY_ESCAPE = 1, KEY_RETURN = 2}
function getText(s) return s:sub(8) end
local smallFontHeight = 16
function getTextManager() return {getFontHeight = function() return smallFontHeight end, MeasureStringX = function(self, f, s) return #s * smallFontHeight * 7 / 16 end} end
function Control:derive(name)
    local class = {Type = name}
    return setmetatable(class, {__index = self})
end
function Control:new(x, y, w, h) return setmetatable(control("", x, y, w, h), {__index = self}) end
ISPanel, ISPanelJoypad = Control, Control
ISRichTextPanel = {new = function(self, x, y, w, h) return control("", x, y, w, h) end}
local texture = {getWidth = function() return 200 end, getHeight = function() return 200 end}
Texture = {getWhite = function() return texture end}
function getTexture() return texture end
function getCore() return {getScreenHeight = function() return 1080 end} end
dofile(GAME_LUA .. "/ISUI/ISResizeWidget.lua")
dofile(GAME_LUA .. "/OptionScreens/ModSelector/ModInfoPanel.lua")
dofile(GAME_LUA .. "/OptionScreens/ModSelector/ModInfoPanelDesc.lua")
dofile(GAME_LUA .. "/OptionScreens/ModSelector/ModInfoPanelInteractionParam.lua")
dofile(GAME_LUA .. "/OptionScreens/ModSelector/ModInfoPanelParam.lua")
dofile(GAME_LUA .. "/OptionScreens/ModSelector/ModInfoPanelThumbnail.lua")
ModInfoPanel.Title = {new = function(self, x, y, w)
    local title = control("", x, y, w, 40)
    title.setModInfo = function() end
    return title
end}
local desc = ModInfoPanel.Desc
dofile(prefix .. "client/ModPersonalNotes.lua")
local Notes = ModPersonalNotes
local function filter(cat, q, fav, enabled)
    model:filterMods(cat, q, fav, enabled)
    return #model.currentMods
end
assert(filter("", cn, false, false) == 3)
assert(filter("vehicle", cn, false, false) == 2)
assert(filter("", cn, true, false) == 1)
assert(filter("", cn, false, true) == 2)
assert(filter("", "[vehicle]", false, false) == 1)
assert(filter("", "%", false, false) == 1)
assert(filter("", "+", false, false) == 1)
assert(filter("", "(", false, false) == 1)
assert(filter("", "TRUCK", false, false) == 1)
assert(filter("", "12345", false, false) == 3)
b.name = "User renamed tag"
assert(filter("", "renamed", false, false) == 1)
local reference = model.currentMods
assert(filter("", "", false, false) == 3 and model.currentMods == reference)
local installedWrapper = model.filterMods
Notes.installSearch()
assert(model.filterMods == installedWrapper)
-- A later extension adds another non-search eligibility filter.
ModSelector.Model.filterMods = function(self, ...)
    installedWrapper(self, ...)
    for i = #self.currentMods, 1, -1 do if self.currentMods[i] == c then table.remove(self.currentMods, i) end end
end
Notes.installSearch()
assert(filter("", cn, false, false) == 2)

local panel = control("", 0, 0, 560, 222)
setmetatable(panel, {__index = function(t, k) return desc[k] or Control[k] end})
panel:createChildren()
panel:setModInfo(a.modInfo)
assert(panel.richText.visible and not panel.mpnEntry.visible)
Notes.onButton(panel, panel.mpnToggle)
assert(panel.mpnEntry.visible and not panel.richText.visible)
Notes.onButton(panel, panel.mpnEdit)
panel.mpnEntry:setText("my draft " .. cn)
panel:setModInfo(b.modInfo)
assert(not panel.mpnEditing)
panel:setModInfo(a.modInfo)
assert(panel.mpnEditing and panel.mpnEntry:getInternalText() == "my draft " .. cn)
Notes.onButton(panel, panel.mpnToggle)
assert(panel.richText.value == "Original a" and not panel.mpnShowNotes)
assert(not panel.mpnEntry:isFocused())
Notes.onButton(panel, panel.mpnToggle)
fail = true
Notes.onButton(panel, panel.mpnSave)
assert(panel.mpnEditing and Notes.drafts.a == "my draft " .. cn)
fail = false
Notes.onButton(panel, panel.mpnSave)
assert(not panel.mpnEditing and Store.get("a") == "my draft " .. cn)
assert(filter("", "my draft", false, false) == 1)
Notes.onButton(panel, panel.mpnEdit)
panel.mpnEntry:setText("discard")
local selector = {modInfoPanel = {descPanel = panel}}
setmetatable(selector, {__index = ModSelector})
selector:onKeyRelease(Keyboard.KEY_RETURN)
assert(not selector.accepted and panel.mpnEditing)
selector:onKeyRelease(Keyboard.KEY_ESCAPE)
assert(not panel.mpnEditing and Store.get("a") == "my draft " .. cn)
-- Buttons wrap within the description column on a narrower window.
panel.width = 480
Notes.layout(panel)
for _, button in ipairs(panel.mpnButtons) do assert(button.x + button.width <= panel.width - 211) end
assert(panel.mpnEntry.y + panel.mpnEntry.height <= panel.height - 20)
panel.width = 800
for _, fontHeight in ipairs({16, 28, 36}) do
    smallFontHeight = fontHeight
    panel:render()
    assert(panel.mpnEntry.y + panel.mpnEntry.height + 7 <= panel.lastTextY)
    assert(panel.lastTextY + fontHeight <= panel.height - 11)
end
print("PASS behavior: storage, Unicode, backup, literal search, filters, ModTag, drafts, keyboard, layout")
ModPersonalNotesTestPanel = panel

-- Exercise the real information panel, dependency callbacks and resize widget.
smallFontHeight = 16
model.mods = {a = a, b = b, c = c}
a.requireMods, b.requireMods, c.requireMods = {b = true}, {}, {}
model.incompatibles = {a = {c = true}, b = {}, c = {}}
function model:isModActive(id) return self.mods[id].isActive end
local host = control("", 0, 0, 800, 900)
host.model = model
local owner = ModInfoPanel:new(0, 0, 800, 850)
owner:createChildren()
owner.descPanel:createChildren()
owner:addScrollBars()
host:addChild(owner)
assert(owner.titlePanel.setModInfo and owner.descPanel.setModInfo and owner.thumbnailPanel.setModInfo, "Panel setters")
for _, key in ipairs(owner.modInfoParams) do assert(owner[key].setModInfo, "Missing setter " .. key) end
owner:updateView(a.modInfo)
local upper, lower, divider = owner.descPanel, owner.mpnDetails, owner.mpnDivider
assert(owner.model == model and lower.parent == owner)
assert(owner.Status.parent == lower and owner.dependenciesPanel.parent == lower)
assert(not owner.scrollChildren and not owner.vscroll)
assert(not lower.javaObject.renderClipped)
local originalDescHeight, originalLowerHeight = upper.height, lower.height
upper:render()
local cover = {unpack(upper.cover)}
local function checkFlow()
    assert(lower.y == divider:getBottom())
    assert(lower.y + lower.height == owner.height)
    assert(divider.y == upper:getBottom())
    for i = 2, #owner.mpnDetailRows do
        assert(owner.mpnDetailRows[i].y == owner.mpnDetailRows[i - 1]:getBottom() - 1)
    end
    upper:render()
    for i = 1, 4 do assert(upper.cover[i] == cover[i], "Cover moved or resized") end
end
mouseY = divider:getAbsoluteY() + 5
assert(divider:onMouseDown(4, 5) and divider.capture)
mouseY = mouseY + 200
divider:onMouseMove(0, 200)
assert(upper.height == originalDescHeight + 200)
assert(lower.height == originalLowerHeight - 200)
checkFlow()
mouseY = mouseY - 50
divider:onMouseMoveOutside(0, -50)
assert(upper.height == originalDescHeight + 150 and not divider.mouseOver)
checkFlow()
assert(divider:onMouseUpOutside(0, 0) and not divider.capture and not divider.resizing)
divider.resizeFunction(upper, upper.width, originalDescHeight + 400)
lower:onMouseWheel(100)
assert(lower:getYScroll() < 0)
lower:prerender()
assert(lower.stencil[1] == lower.width and lower.stencil[2] == lower.height)
lower:render()
assert(lower.stencilCleared and not lower.stencil)
-- Shrinking restores the space; maximum expansion keeps lower rows scrollable.
divider.resizeFunction(upper, upper.width, 222)
assert(upper.height == originalDescHeight and lower.height == originalLowerHeight)
divider.resizeFunction(upper, upper.width, 5000)
assert(lower.height >= 96 and upper.height < 5000)
checkFlow()
local preferred = owner.mpnPreferredHeight
owner:setHeight(620)
owner:recalcSize()
assert(lower.height >= 96)
checkFlow()
owner:updateView(b.modInfo)
assert(owner.mpnPreferredHeight == preferred and lower:getYScroll() == 0)
-- Reparented dependencies still use the current model and open linked mods.
owner:updateView(a.modInfo)
owner.dependenciesPanel.testHovered = true
owner.dependenciesPanel.testMouseX = owner.dependenciesPanel.borderX + 12
mouseY = owner.dependenciesPanel:getAbsoluteY() + 3
owner.dependenciesPanel.pressed = true
assert(owner.dependenciesPanel.render == ModInfoPanel.InteractionParam.render, "Dependency renderer")
assert(owner.dependenciesPanel.parent.parent.model.mods.a == a, "Dependency model")
owner.dependenciesPanel:render()
assert(owner.modInfo == b.modInfo)
divider.resizeFunction(upper, upper.width, 1)
assert(upper.height >= 222)
checkFlow()
print("PASS resize: real widget dragging, outside release, flow, clipped scrolling, limits, window resize, dependency link, unchanged cover")

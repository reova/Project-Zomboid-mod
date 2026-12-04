local handlers = {}
Events = {}
for _, name in ipairs({"OnGameStart", "OnSave", "OnFillWorldObjectContextMenu", "OnPreUIDraw", "OnRenderTick"}) do
    Events[name] = {Add = function(fn) handlers[name] = fn end}
end
local multiplayer = false
function isClient() return multiplayer end
function isServer() return false end
local saved = {version = 1, records = {}}
ModData = {getOrCreate = function() return saved end}
local records = {}
local failLoad, failAdd = false, false
local overlayVisible = {}
local overlayUpdates, overlayDrawn = 0, false
ForceIndoorArea = {Native = {
    isAvailable = function() return true end,
    reset = function() records = {} end,
    loadRecords = function(value) records = value; return not failLoad end,
    exportRecords = function() local copy = {}; for i, v in ipairs(records) do copy[i] = v end; return copy end,
    add = function(x1, y1, x2, y2, z)
        if failAdd then return false end
        records[#records + 1] = {x=x1, y=y1, w=x2-x1+1, h=y2-y1+1, z=z}; return true
    end,
    remove = function(index) table.remove(records, index); return true end,
    getError = function() return "data" end,
    getCount = function() return #records end,
    findAt = function() return 1 end,
    eraseAt = function() return true end,
    recoverOrphans = function() return 0 end,
    setHighlightsVisible = function(player, visible) overlayVisible[player] = visible end,
    renderOverlay = function() overlayUpdates = overlayUpdates + 1; overlayDrawn = overlayVisible[0] or false end,
}}
dofile("Contents/mods/ForceIndoorArea/42/media/lua/shared/FIA/State.lua")
local FIA = ForceIndoorArea
handlers.OnGameStart()
assert(FIA.loaded, "empty save loads")
assert(FIA.add(1, 2, 3, 4, 0), "add succeeds")
assert(#saved.records == 1 and saved.records[1].w == 3, "immediate persistence")
local copy = saved.records
failAdd = true
assert(not FIA.add(8, 8, 9, 9, 0) and saved.records == copy, "failed mutation retains save")
failAdd = false
handlers.OnGameStart()
assert(FIA.loaded and #records == 1, "reload restores record")
assert(FIA.remove(1) and #saved.records == 0, "delete persisted")
saved = {version = 99, records = {{x=77}}}
handlers.OnGameStart()
assert(not FIA.loaded and saved.records[1].x == 77, "future version preserved")
saved = {version = 1, records = {{x=88}}}
failLoad = true
handlers.OnGameStart()
FIA.save()
assert(not FIA.loaded and saved.records[1].x == 88, "failed restore cannot overwrite source")
failLoad = false
multiplayer = true
handlers.OnGameStart()
assert(not FIA.loaded and not FIA.add(1, 1, 2, 2, 0), "multiplayer does not mutate")
multiplayer = false

function require(name)
    if name == "BuildingObjects/ISBuildingObject" then
        error("Server building classes are unavailable during client loading")
    end
end
function getText(key) return key end
HaloTextHelper = {addText = function() end}
local player = {getZ = function() return 0 end, getX = function() return 10 end, getY = function() return 10 end}
function getSpecificPlayer() return player end
local drag
local cell = {
    setDrag = function(_, value)
        if drag and drag.deactivate then drag:deactivate() end
        drag = value
    end,
    getDrag = function() return drag end,
    getGridSquare = function(_, x, y, z)
        return {getX=function() return x end, getY=function() return y end, getZ=function() return z end}
    end,
}
function getCell() return cell end
local mx, my = 3, 4
function getMouseX() return mx end
function getMouseY() return my end
function screenToIsoX(_, x) return x end
function screenToIsoY(_, _, y) return y end
function addAreaHighlightForPlayer() end
-- Reproduce B42 loading client files before the server-side building class.
ISBuildingObject = nil
dofile("Contents/mods/ForceIndoorArea/42/media/lua/client/FIA/Regions.lua")
dofile("Contents/mods/ForceIndoorArea/42/media/lua/client/FIA/Selection.lua")
assert(FIASelection == nil, "client loading does not initialize the server-dependent cursor")
ISToolTip = {new=function() return {initialise=function() end} end}
local function menu()
    return {
        options = {},
        addOption = function(self, name, target, fn, argument)
            local option = {name=name, target=target, fn=fn, argument=argument}
            self.options[#self.options + 1] = option
            return option
        end,
        addSubMenu = function(_, root, child) root.subMenu = child end,
    }
end
ISContextMenu = {getNew=function() return menu() end}
dofile("Contents/mods/ForceIndoorArea/42/media/lua/client/FIA/Menu.lua")
assert(type(handlers.OnFillWorldObjectContextMenu) == "function", "menu registers before building class exists")
FIA.loaded = true
records = {}
local context = menu()
handlers.OnFillWorldObjectContextMenu(0, context, {}, false)
assert(#context.options == 1 and context.options[1].name == "IGUI_FIA_Title", "right-click menu is present")
local choose = context.options[1].subMenu.options[1]
assert(not choose.notAvailable, "selection option is enabled")
FIA.loaded = false
context = menu()
handlers.OnFillWorldObjectContextMenu(0, context, {}, false)
assert(context.options[1].subMenu.options[1].notAvailable, "unavailable bridge keeps a visible disabled menu")
FIA.loaded = true
ISBuildingObject = {
    derive = function(self) local cls = {}; cls.__index = cls; setmetatable(cls, {__index=self}); return cls end,
    new = function(self) return setmetatable({}, self) end,
    reinit = function(self) self.square = nil; self.build = false end,
}
choose.fn(choose.target)
local cursor = drag
assert(cursor ~= nil and cursor.player == 0, "menu action creates cursor after server class becomes available")
local x1, y1, x2, y2 = cursor:bounds(8, 9)
assert(x1 == 3 and y1 == 4 and x2 == 8 and y2 == 9, "reverse drag includes endpoints")
local sq = {getX=function() return 8 end, getY=function() return 9 end, getZ=function() return 0 end}
assert(cursor:isValid(sq), "valid drag")
mx = 300
assert(not cursor:isValid(sq), "oversized drag rejected")
mx = 3
local applied
FIA.loaded = true
FIA.add = function(...) applied = {...}; return true end
FIA.notify = function() end
cursor:create(8, 9, 0)
assert(applied[1] == 3 and applied[2] == 4 and applied[3] == 8 and applied[4] == 9 and drag == nil, "release commits and closes")
player.getZ = function() return 1 end
assert(not cursor:isValid(sq), "floor change cancels")
player.getZ = function() return 0 end
records = {
    {x=10,y=10,w=3,h=3,z=0,parts={{x=10,y=10,w=1,h=3,z=0},{x=11,y=10,w=2,h=1,z=0},{x=11,y=12,w=2,h=1,z=0}}},
    {x=10,y=10,w=2,h=2,z=1,parts={{x=10,y=10,w=2,h=2,z=1}}},
    {x=1000,y=1000,w=2,h=2,z=0,parts={{x=1000,y=1000,w=2,h=2,z=0}}},
    {x=85,y=10,w=20,h=1,z=0,parts={{x=85,y=10,w=20,h=1,z=0}}},
}
FIA.revision = FIA.revision + 1
assert(FIA.manualAt(11, 11, 0) == nil, "automatic room inside selection bounds is not manual")
assert(FIA.manualAt(10, 10, 0) == 1, "actual manual part resolves to its region")
local nearby = FIA.nearby(0)
assert(#nearby == 2, "only nearby regions on current floor are shown")
assert(nearby[2].parts[1].w == 6, "nearby highlight is clipped to view radius")
local highlights = {}
function addAreaHighlightForPlayer(...) highlights[#highlights + 1] = {...} end
for _, record in ipairs(nearby) do FIA.highlight(0, record.parts, 0, 1, 0, 0.3) end
for _, h in ipairs(highlights) do
    assert(h[6] == 0 and h[4] <= 91, "highlight never includes other floors or distant geometry")
    assert(not (11 >= h[2] and 11 < h[4] and 11 >= h[3] and 11 < h[5]), "automatic room hole never highlighted")
end
local eraserCalls = 0
FIA.Native.eraseAt = function(x, y, z)
    eraserCalls = eraserCalls + 1
    for index, record in ipairs(records) do
        local left, found = {}, false
        for _, part in ipairs(record.parts) do
            for py=part.y,part.y+part.h-1 do for px=part.x,part.x+part.w-1 do
                if px == x and py == y and part.z == z then found = true
                else left[#left + 1] = {x=px,y=py,w=1,h=1,z=part.z} end
            end end
        end
        if found then
            if #left == 0 then table.remove(records, index) else record.parts = left end
            return true
        end
    end
    return false
end
mx, my = 11, 11
local tileCursor = FIA.newSelection(0, "tile")
assert(not tileCursor:isValid(cell:getGridSquare(mx, my, 0)), "erase mode rejects automatic room")
tileCursor:create(mx, my, 0)
assert(eraserCalls == 0, "automatic room is never passed to native erase")
mx, my = 10, 10
cell:setDrag(tileCursor)
tileCursor:create(mx, my, 0)
assert(eraserCalls == 1 and drag == tileCursor, "single tile erased; tool remains active")
assert(FIA.manualAt(10, 10, 0) == nil and FIA.manualAt(10, 11, 0) == 1, "one-tile erase refreshes view and preserves rest")
assert(#saved.records == 4 and #saved.records[1].parts == 6, "remaining shape saved")
mx, my = 11, 10
local areaCursor = FIA.newSelection(0, "area")
cell:setDrag(areaCursor)
areaCursor:create(mx, my, 0)
assert(#records == 3 and FIA.manualAt(10, 11, 0) == nil, "whole-area deletion removes all fragments")
assert(FIA.manualAt(10, 10, 1) == 1, "whole-area deletion preserves other floor")
records = {{x=30,y=30,w=1,h=1,z=0,parts={{x=30,y=30,w=1,h=1,z=0}}}}
FIA.revision = FIA.revision + 1
assert(FIA.erase(30,30,0) and #saved.records == 0, "last tile removes saved region")

-- Exercise the real panel methods with minimal UI adapters.
UIFont = {Small=1,Medium=2}
local fontSize, viewWidth, viewHeight = 16, 1779, 778
function getTextManager()
    return {
        getFontHeight=function(_,font) return fontSize + (font == UIFont.Medium and 4 or 0) end,
        MeasureStringX=function(_,font,text)
            local size = fontSize + (font == UIFont.Medium and 4 or 0)
            local width, index = 0, 1
            while index <= #text do
                local byte = string.byte(text, index)
                local count = byte >= 240 and 4 or (byte >= 224 and 3 or (byte >= 192 and 2 or 1))
                width = width + (count > 1 and size or size * 0.6)
                index = index + count
            end
            return width
        end,
    }
end
function getPlayerScreenLeft() return 0 end
function getPlayerScreenTop() return 0 end
function getPlayerScreenWidth() return viewWidth end
function getPlayerScreenHeight() return viewHeight end
ISPanel = {createChildren=function() end, render=function() end}
function ISPanel:derive()
    local c = {}; c.__index = c; setmetatable(c, {__index=self}); return c
end
function ISPanel:new(x,y,w,h)
    return setmetatable({x=x,y=y,width=w,height=h,children={}}, self)
end
function ISPanel:initialise() self:createChildren() end
function ISPanel:addChild(child) self.children[#self.children+1] = child end
function ISPanel:addToUIManager() self.added=true end
function ISPanel:removeFromUIManager() self.added=false end
function ISPanel:setVisible(value) self.visible=value end
function ISPanel:bringToTop() end
function ISPanel:drawText(text,x,y,r,g,b,a,font)
    self.drawn = self.drawn or {}
    self.drawn[#self.drawn+1] = {text=text,x=x,y=y,font=font}
end
function ISPanel:setWidth(value) self.width=value end
function ISPanel:setHeight(value) self.height=value end
function ISPanel:setX(value) self.x=value end
function ISPanel:setY(value) self.y=value end
function ISPanel:isMouseOver() return self.hovered or false end
ISButton = {new=function(_,x,y,w,h,title,target,callback)
    return {x=x,y=y,width=w,height=h,title=title,target=target,callback=callback,
        initialise=function() end,
        setTitle=function(self,t) self.title=t end,
        setX=function(self,v) self.x=v end, setY=function(self,v) self.y=v end,
        setWidth=function(self,v) self.width=v end, setHeight=function(self,v) self.height=v end,
        setEnable=function(self,v) self.enabled=v end}
end}
dofile("Contents/mods/ForceIndoorArea/42/media/lua/client/FIA/Layout.lua")
dofile("Contents/mods/ForceIndoorArea/42/media/lua/client/FIA/Manager.lua")
records = {{x=10,y=10,w=1,h=1,z=0,parts={{x=10,y=10,w=1,h=1,z=0}}}}
FIA.revision = FIA.revision + 1
local panel = FIA.openManager(0)
assert(panel.added and panel.visible and panel.showAreas and #panel.children == 5, "manager opens with display and delete buttons")
assert(overlayDrawn, "opening the manager actually submits markers through the Lua bridge")
local startUpdates = overlayUpdates
for frame=1,300 do
    handlers.OnRenderTick()
    assert(overlayDrawn, "world render event keeps overlay submitted without panel redraw or native advice")
end
assert(overlayUpdates == startUpdates + 300, "every render event invokes the live bridge")
handlers.OnPreUIDraw()
assert(overlayDrawn, "UI timestamp change also refreshes markers before drawing UI")
for _, button in ipairs(panel.children) do
    assert(button.x >= 0 and button.y >= 0 and button.x+button.width <= panel.width
        and button.y+button.height <= panel.height, "buttons fit panel")
end
highlights = {}
panel:render()
assert(#highlights == 0 and overlayVisible[0] and panel.areaButton.enabled and panel.tileButton.enabled,
    "persistent native overlay is enabled; UI rendering does not resubmit area markers")
panel.areaButton.callback(panel.areaButton.target)
assert(drag.mode == "area" and panel.mode == "area", "whole-area button activates delete cursor")
panel:toggleAreas()
assert(not panel.showAreas and not overlayVisible[0] and drag == nil and panel.mode == nil, "hiding cancels deletion and native overlay")
assert(not overlayDrawn, "hiding clears the actual submitted overlay")
highlights = {}
panel:render()
assert(#highlights == 0 and not panel.areaButton.enabled, "hidden areas neither render nor delete")
panel:toggleAreas()
panel:eraseTiles()
assert(drag.mode == "tile" and panel.mode == "tile", "tile button activates eraser")
local beforeUI = eraserCalls
panel.hovered = true
mx,my = 10,10
drag:create(mx,my,0)
assert(eraserCalls == beforeUI and #records == 1, "clicking UI cannot erase tiles behind the panel")
panel.hovered = false
panel:close()
assert(drag == nil and not panel.added and FIA.panels[0] == nil and not overlayVisible[0],
    "closing manager stops editing and disables native overlay")
cell:setDrag({fiaTool=false})
FIA.stopEditing(0)
assert(drag ~= nil, "manager does not cancel unrelated building tools")
local oldRevision = FIA.revision
FIA.Native.recoverOrphans = function()
    records[#records+1] = {x=50,y=50,w=1,h=1,z=0,parts={{x=50,y=50,w=1,h=1,z=0}}}
    return 1
end
assert(FIA.recover() == 1 and FIA.revision > oldRevision and #saved.records == #records,
    "recovering orphan rooms saves records and refreshes the manager cache")
assert(FIA.manualAt(50,50,0) ~= nil, "recovered room is visible to manual area management")
dofile("Contents/mods/ForceIndoorArea/42/media/lua/shared/Translate/CN/IG_UI_CN.txt")
dofile("Contents/mods/ForceIndoorArea/42/media/lua/shared/Translate/EN/IG_UI_EN.txt")
for _, language in ipairs({IG_UI_CN,IG_UI_EN}) do
    function getText(key) return language[key] or key end
    for _, size in ipairs({16,28,40}) do
        fontSize=size
        for _, screen in ipairs({{1779,778},{640,720}}) do
            viewWidth,viewHeight=screen[1],screen[2]
            local window=FIA.openManager(0)
            for _, mode in ipairs({"area","tile","view"}) do
                window.mode=mode ~= "view" and mode or nil
                window.drawn={}
                window:render()
                assert(window.width <= viewWidth-48 and window.height <= viewHeight-24, "window fits viewport")
                for _, text in ipairs(window.drawn) do
                    assert(text.x + getTextManager():MeasureStringX(text.font,text.text) <= window.width-12,
                        "all Chinese/English text fits at normal and large fonts")
                    assert(text.y + getTextManager():getFontHeight(text.font) <= window.buttonsY,
                        "wrapped descriptions never overlap buttons")
                end
                for _, button in ipairs(window.children) do
                    assert(button.x+button.width <= window.width and button.y+button.height <= window.height,
                        "all buttons fit after reflow")
                    assert(getTextManager():MeasureStringX(UIFont.Small,button.title) <= button.width-8,
                        "translated button labels fit")
                end
            end
            window:close()
        end
    end
end
local joined = table.concat(FIA.wrapText("中文区域说明",UIFont.Small,80), "")
assert(joined == "中文区域说明", "UTF-8 wrapping preserves complete Chinese characters")
fontSize,viewWidth,viewHeight=16,1779,778
function getText(key) return IG_UI_CN[key] or key end
local liveWindow=FIA.openManager(0)
liveWindow:render()
fontSize,viewWidth,viewHeight=40,640,720
function getText(key) return IG_UI_EN[key] or key end
liveWindow.drawn={}
liveWindow:render()
assert(liveWindow.layout.title == IG_UI_EN.IGUI_FIA_ManagerTitle and liveWindow.layout.small == 40,
    "open window reflows when language, font or viewport changes")
for _, text in ipairs(liveWindow.drawn) do
    assert(text.x+getTextManager():MeasureStringX(text.font,text.text) <= liveWindow.width-12,
        "live reflow keeps text inside the window")
end
assert(liveWindow.maxTextScroll > 0 and liveWindow:onMouseWheel(-1), "overflowing vertical text remains readable by scrolling")
liveWindow.drawn={}
liveWindow:render()
for _, text in ipairs(liveWindow.drawn) do
    assert(text.y+getTextManager():getFontHeight(text.font) <= liveWindow.buttonsY,
        "scrolling text never overlaps controls")
end
liveWindow:close()
print("PASS Lua: B42 client/server load order, right-click menu registration/action, persistence, reload, failure retention, multiplayer guard, reverse drag, size and floor limits")
print("PASS management: current-floor nearby/manual filtering, holes, tile eraser, whole-region deletion, save shapes, panel buttons and cancel lifecycle")
print("PASS layout: Chinese/English fonts 16/28/40, desktop/narrow viewports, UTF-8 wrapping, live reflow and scrolling")

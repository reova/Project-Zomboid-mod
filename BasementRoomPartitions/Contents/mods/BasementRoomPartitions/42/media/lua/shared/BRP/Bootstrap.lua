require "aparosa_BasementDig/aparosa_BD_Rooms"
require "aparosa_BasementDig/aparosa_BD_Sync"

BasementRoomPartitions = BasementRoomPartitions or {}
local BRP = BasementRoomPartitions
local Rooms = aparosa_BD_Rooms
local dirty, elapsed, requestTicks = true, 0, 0
local sourceReady = false
local warned = false
local DATA_KEY = "BasementRoomPartitions_v1"

local function native()
    local bridge = BRP.Native
    if bridge and bridge.isAvailable() then return bridge end
    if not warned then
        print("[BasementRoomPartitions] Native bridge unavailable. Enable ZombieBuddy and restart the game.")
        warned = true
    end
end

local function recordKey(record)
    local first = record.kind == "map" and record.extra and record.extra[1]
    return table.concat({ tostring(record.z), tostring(first and first.x or record.ax), tostring(first and first.y or record.ay),
        tostring(record.kind), tostring(record.orient) }, ":")
end

local function synchronize()
    local bridge = native()
    if not bridge then return end
    local records = {}
    for _, record in ipairs(Rooms.saved()) do
        records[#records + 1] = { key = recordKey(record), z = record.z,
            name = Rooms.nameOf(record), rects = Rooms.rectsOf(record) }
    end
    dirty = not bridge.syncRecords(records)
end

-- Keep the original routines and their return values. Delay repartitioning until
-- a whole construction / expansion / network update has completed.
local function wrap(name)
    local original = Rooms[name]
    if type(original) ~= "function" then return end
    Rooms[name] = function(...)
        dirty = true
        if name == "reapplyAll" then
            local function restored(...)
                sourceReady = true
                return ...
            end
            return restored(original(...))
        end
        return original(...)
    end
end

if not BRP.installed then
    BRP.installed = true
    for _, name in ipairs({ "remember", "registerRecord", "registerRecordsBatch", "registerRects",
        "growRecord", "shrinkRecord", "renameRecord", "removeRooms", "reapplyAll" }) do
        wrap(name)
    end
    local originalMark = Rooms.markExplored
    Rooms.markExplored = function(room, z)
        originalMark(room, z)
        local bridge = native()
        if bridge then bridge.protectAt(room.x, room.y, z) end
    end

    Events.OnReceiveGlobalModData.Add(function(key, data)
        if not isClient() then return end
        if key == Rooms.MODDATA_KEY then
            dirty = true
        elseif key == DATA_KEY and type(data) == "table" then
            ModData.add(DATA_KEY, data)
            local bridge = native()
            if bridge then bridge.plansReceived() end
        end
    end)

    local function start()
        local bridge = native()
        if bridge then bridge.reset() end
        dirty, elapsed, requestTicks = true, 0, isClient() and 90 or 0
        -- SP restores its base rooms on a later OnTick. Registering our saved
        -- partitions first would make that restore reject overlapping rooms.
        sourceReady = isClient() or isServer()
    end
    Events.OnGameStart.Add(start)
    Events.OnServerStarted.Add(start)

    Events.OnTick.Add(function()
        local bridge = native()
        if not bridge or not getCell() then return end
        if requestTicks > 0 then
            requestTicks = requestTicks - 1
            if requestTicks == 0 then ModData.request(DATA_KEY) end
        end
        elapsed = elapsed + 1
        if sourceReady and dirty and elapsed >= 30 then
            local ok, reason = pcall(synchronize)
            if not ok then print("[BasementRoomPartitions] sync failed: " .. tostring(reason)) end
            elapsed = 0
        end
        bridge.tick()
    end)
end

return BRP

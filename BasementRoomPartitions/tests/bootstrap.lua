local function event()
    local callbacks = {}
    return {
        Add = function(fn) callbacks[#callbacks + 1] = fn end,
        fire = function(...)
            for _, callback in ipairs(callbacks) do callback(...) end
        end,
    }
end
Events = { OnGameStart = event(), OnServerStarted = event(), OnTick = event(), OnReceiveGlobalModData = event() }
require = function() end
local client = false
local server = false
isClient = function() return client end
isServer = function() return server end
getCell = function() return {} end
local requested, added = {}, {}
ModData = {
    request = function(key) requested[#requested + 1] = key end,
    add = function(key, value) added[key] = value end,
}
local synced, protected, ticked, resetCount = {}, 0, 0, 0
local rect = function(x) return { { x = x, y = 20, w = 4, h = 2 } } end
local digs = {
    { ax = 10, ay = 20, z = -1, orient = "N" },
    { kind = "map", extra = { { x = 40, y = 20 } }, z = -1 },
    { kind = "map", extra = { { x = 60, y = 20 } }, z = -1 },
}
aparosa_BD_Rooms = {
    MODDATA_KEY = "aparosa_BasementDig",
    saved = function() return digs end,
    nameOf = function(r) return r.noGrid and "aparosa_basementdig_derelict" or "aparosa_basementdig" end,
    rectsOf = function(r) return rect(r.ax or r.extra[1].x) end,
    markExplored = function(room, z) assert(room.x and z < 0) end,
    growRecord = function(r, tiles) return true, nil, "kept" end,
    reapplyAll = function() return 7, nil, "restored" end,
}
BasementRoomPartitions = { Native = {
    isAvailable = function() return true end,
    syncRecords = function(records) synced = records; return true end,
    protectAt = function(x, y, z) protected = protected + 1 end,
    tick = function() ticked = ticked + 1 end,
    reset = function() resetCount = resetCount + 1; synced = {} end,
    plansReceived = function() protected = protected + 10 end,
} }

function runAssertions()
    Events.OnGameStart.fire()
    for i = 1, 59 do Events.OnTick.fire() end
    assert(#synced == 0, "saved partitions cannot register before original SP restore")
    local r1, r2, r3 = aparosa_BD_Rooms.reapplyAll()
    assert(r1 == 7 and r2 == nil and r3 == "restored", "restore preserves multiple returns")
    Events.OnTick.fire()
    assert(#synced == 3, "all records synchronized")
    assert(synced[2].key ~= synced[3].key, "separate map expansions have distinct keys")
    assert(resetCount == 1 and ticked == 60, "game start resets native session")
    local a, b, c = aparosa_BD_Rooms.growRecord(digs[1], {})
    assert(a == true and b == nil and c == "kept", "original multiple returns preserved")
    assert(aparosa_BD_Rooms.reapplyAll() == 7, "original reapply retained")
    aparosa_BD_Rooms.markExplored({ x = 10, y = 20 }, -1)
    assert(protected == 1, "spawn protection is synchronous")
    Events.OnReceiveGlobalModData.fire("BasementRoomPartitions_v1", { forged = true })
    assert(added.BasementRoomPartitions_v1 == nil, "server ignores incoming partition plans")
    Events.OnGameStart.fire()
    for i = 1, 30 do Events.OnTick.fire() end
    assert(#synced == 0, "entering a save again waits for its own original restore")
    aparosa_BD_Rooms.reapplyAll()
    Events.OnTick.fire()
    assert(#synced == 3, "second save entry restores partitions after base rooms")
    client = true
    Events.OnGameStart.fire()
    for i = 1, 90 do Events.OnTick.fire() end
    assert(requested[1] == "BasementRoomPartitions_v1", "client requests authoritative plans")
    local plans = { version = 1 }
    Events.OnReceiveGlobalModData.fire("BasementRoomPartitions_v1", plans)
    assert(added.BasementRoomPartitions_v1 == plans and protected == 11, "client accepts received plans")
    client, server = false, true
    Events.OnServerStarted.fire()
    for i = 1, 30 do Events.OnTick.fire() end
    assert(#synced == 3, "dedicated server uses completed OnServerStarted restore")
    server = false
    BasementRoomPartitions.Native.isAvailable = function() return false end
    assert(aparosa_BD_Rooms.reapplyAll() == 7, "missing native bridge keeps original feature")
    Events.OnTick.fire()
    print("PASS: Kahlua bootstrap / lifecycle / client-server role assertions")
end

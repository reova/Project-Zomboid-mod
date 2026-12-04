-- Tests for the Floor by Floor Spawn - Build 42 fix server script.
-- Run from the workspace root with a Lua interpreter that has the game's
-- global API mocked below.

local PATCH_PATH = "Contents/mods/FloorByFloorSpawn/42/media/lua/server/FloorByFloorSpawn_Server.lua"

-- ------------------------------------------------------------------ mocks
local clientMode = false
local currentTimeMs = 100000
local failures = 0
local onlinePlayers = {}
local localPlayer = nil

local queuedRooms = {}      -- isoRoom objects queued via cell:roomSpotted
local spawnedChunks = {}    -- { chunk = { roomId = true, ... } }
local chunkSpawnCalls = {}  -- { chunk = count }

Events = {
    OnSeeNewRoom = { handlers = {} },
    OnServerStarted = { handlers = {} },
    OnGameStart = { handlers = {} },
    OnTick = { handlers = {} },
}

local function addEvent(tbl)
    tbl.Add = function(callback)
        table.insert(tbl.handlers, callback)
    end
    tbl.Trigger = function(...)
        for _, handler in ipairs(tbl.handlers) do
            handler(...)
        end
    end
end

for _, tbl in pairs(Events) do
    addEvent(tbl)
end

function isClient()
    return clientMode
end

function getTimestampMs()
    return currentTimeMs
end

function getCell()
    return {
        roomSpotted = function(_, isoRoom)
            table.insert(queuedRooms, isoRoom)
            return nil
        end,
    }
end

function getOnlinePlayers()
    return {
        size = function()
            return #onlinePlayers
        end,
        get = function(_, index)
            return onlinePlayers[index + 1]
        end,
    }
end

function getSpecificPlayer(index)
    if index == 0 then
        return localPlayer
    end
    return nil
end

VirtualZombieManager = {
    instance = {
        addIndoorZombiesToChunk = function(_, chunk, isoRoom)
            chunkSpawnCalls[chunk] = (chunkSpawnCalls[chunk] or 0) + 1
            spawnedChunks[chunk] = spawnedChunks[chunk] or {}
            spawnedChunks[chunk][isoRoom.roomId] = true
            return nil
        end,
    },
}

local function check(condition, message)
    if condition then
        print("ok   - " .. message)
    else
        failures = failures + 1
        print("FAIL - " .. message)
    end
end

local function tableEmpty(tbl)
    for _ in pairs(tbl) do
        return false
    end
    return true
end

local function queuedContains(isoRoom)
    for _, queuedRoom in ipairs(queuedRooms) do
        if queuedRoom == isoRoom then
            return true
        end
    end
    return false
end

local function makeChunk(name)
    return {
        name = name,
        isSpawnedRoom = function(self, roomId)
            return spawnedChunks[self] ~= nil and spawnedChunks[self][roomId] == true
        end,
        addSpawnedRoom = function(self, roomId)
            spawnedChunks[self] = spawnedChunks[self] or {}
            spawnedChunks[self][roomId] = true
            return nil
        end,
    }
end

local function makeSquare(chunk)
    return {
        chunk = chunk,
        getChunk = function(self)
            return self.chunk
        end,
    }
end

local function makeList(items)
    return {
        items = items,
        size = function(self)
            return #self.items
        end,
        get = function(self, index)
            return self.items[index + 1]
        end,
    }
end

local function makeIsoRoom(roomId, squares)
    return {
        roomId = roomId,
        squares = squares,
        getSquares = function(self)
            return makeList(self.squares)
        end,
    }
end

local function makeRoom(id, building, isoRoom, level)
    local room = {
        id = id,
        level = level or 0,
        building = building,
        isoRoom = isoRoom,
        getID = function(self)
            return self.id
        end,
        getZ = function(self)
            return self.level
        end,
        getBuilding = function(self)
            return self.building
        end,
        getIsoRoom = function(self)
            return self.isoRoom
        end,
    }
    if isoRoom then
        isoRoom.roomId = id
        isoRoom.roomDef = room
        isoRoom.getRoomDef = function(self)
            return self.roomDef
        end
    end
    return room
end

local function makePlayerInRoom(roomDef)
    local square = {
        getRoom = function()
            return roomDef.isoRoom
        end,
    }
    local player = {
        getCurrentSquare = function()
            return square
        end,
    }
    return player
end

local function fireOnlinePlayersTick(roomDefs)
    onlinePlayers = {}
    for _, roomDef in ipairs(roomDefs) do
        onlinePlayers[#onlinePlayers + 1] = makePlayerInRoom(roomDef)
    end
    Events.OnTick.handlers[1]()
    onlinePlayers = {}
end

local function fireOnlinePlayerTick(roomDef)
    fireOnlinePlayersTick({ roomDef })
end

local function fireLocalPlayerTick(roomDef)
    localPlayer = makePlayerInRoom(roomDef)
    Events.OnTick.handlers[1]()
    localPlayer = nil
end

local function makeBuilding(id, rooms, fullyStreamed)
    local building = {
        id = id,
        rooms = rooms,
        fullyStreamed = fullyStreamed,
        getID = function(self)
            return self.id
        end,
        getRooms = function(self)
            return makeList(self.rooms)
        end,
        isFullyStreamedIn = function(self)
            return self.fullyStreamed
        end,
    }
    for _, room in ipairs(rooms) do
        room.building = building
    end
    return building
end

local function resetState()
    queuedRooms = {}
    onlinePlayers = {}
    localPlayer = nil
    spawnedChunks = {}
    chunkSpawnCalls = {}
    for _, tbl in pairs(Events) do
        tbl.handlers = {}
    end
    -- Drop the module's global table so the next dofile starts fresh.
    FloorByFloorSpawn = nil
    -- Re-run the module file to re-register handlers and reset its tables.
    dofile(PATCH_PATH)
end

local function runTick()
    for _, handler in ipairs(Events.OnTick.handlers) do
        handler()
    end
end

-- ------------------------------------------------------------- load patch
resetState()
check(#Events.OnSeeNewRoom.handlers == 0, "OnSeeNewRoom does not drive progression")
check(#Events.OnTick.handlers == 1, "OnTick handler registered")
check(#Events.OnServerStarted.handlers == 1, "OnServerStarted handler registered")
check(#Events.OnGameStart.handlers == 1, "OnGameStart handler registered")

-- Client mode must not register anything.
clientMode = true
dofile(PATCH_PATH)
check(#Events.OnTick.handlers == 1, "client mode registers nothing")
clientMode = false

-- ------------------------------------------------ three-floor building
-- From floor 0, the full three-floor building fits inside the +/-2 window.
local chunkA = makeChunk("chunkA")
local chunkB = makeChunk("chunkB")
local chunkC = makeChunk("chunkC")

local roomA = makeRoom(100, nil, makeIsoRoom(100, { makeSquare(chunkA) }), 0) -- floor 0 (seen by the player)
local roomB = makeRoom(101, nil, makeIsoRoom(101, { makeSquare(chunkB) }), 1) -- floor 1
local roomC = makeRoom(102, nil, makeIsoRoom(102, { makeSquare(chunkC) }), 2) -- floor 2
local building = makeBuilding(900, { roomA, roomB, roomC }, true)

resetState()
fireOnlinePlayerTick(roomA)
check(#queuedRooms == 2, "ground floor queues both floors above")
check(queuedContains(roomB.isoRoom), "floor 1 room is queued")
check(queuedContains(roomC.isoRoom), "floor 2 room is queued")
check(FloorByFloorSpawn.queuedLevels[900][-2] == true
    and FloorByFloorSpawn.queuedLevels[900][2] == true,
    "five-floor window is tracked at the building edge")
check(tableEmpty(FloorByFloorSpawn.pendingBuildings),
    "fully streamed building is not added to the pending poll")

-- Repeating the same window or moving inside it never double-queues rooms.
fireOnlinePlayerTick(roomB)
check(#queuedRooms == 2, "overlapping player windows do not re-queue rooms")

-- ------------------------------------------- partially streamed building
-- A room inside the +/-2 window is queued even when its chunk is not loaded;
-- the poll spawns it once the chunk streams in.
local chunkD = makeChunk("chunkD")
local chunkE = makeChunk("chunkE")
local roomD = makeRoom(200, nil, makeIsoRoom(200, { makeSquare(chunkD) }), 0) -- floor 0
local roomE = makeRoom(201, nil, makeIsoRoom(201, {}), 1) -- floor 1, chunk not loaded yet
local bigBuilding = makeBuilding(901, { roomD, roomE }, false)

resetState()
fireOnlinePlayerTick(roomD)
check(#queuedRooms == 1, "room in the five-floor window is queued")
check(FloorByFloorSpawn.pendingBuildings[901] ~= nil,
    "partially streamed building is added to the pending poll")

-- The poll runs, but the far chunk is not loaded yet: nothing to spawn.
currentTimeMs = currentTimeMs + 2100
runTick()
check(chunkSpawnCalls[chunkE] == nil, "no spawn while the far chunk is still unloaded")

-- The far chunk loads; the queued floor's share is spawned by the poll.
roomE.isoRoom.squares = { makeSquare(chunkE) }
currentTimeMs = currentTimeMs + 2100
runTick()
check(chunkSpawnCalls[chunkE] == 1, "late-loaded chunk of the queued floor is spawned")
check(spawnedChunks[chunkE] ~= nil and spawnedChunks[chunkE][201] == true,
    "late-loaded chunk is marked as spawned")

-- A subsequent poll must not double-spawn the marked chunk.
currentTimeMs = currentTimeMs + 2100
runTick()
check(chunkSpawnCalls[chunkE] == 1, "marked chunk is never double-spawned")

-- Reaching the already-queued floor queues nothing new.
fireOnlinePlayerTick(roomE)
check(#queuedRooms == 1, "reaching the already-queued floor does not re-queue")

-- ------------------------------------------------------- very tall tower
-- Verify bottom-up, top-down, middle-floor, distant sight and multiplayer
-- behavior without ever expanding beyond each player's +/-2 window.
local towerRooms = {}
for level = 0, 15 do
    local id = 500 + level
    towerRooms[#towerRooms + 1] = makeRoom(id, nil,
        makeIsoRoom(id, { makeSquare(makeChunk("tower" .. tostring(level))) }), level)
end
local tower = makeBuilding(904, towerRooms, true)

-- Bottom-up: floor 0 pre-generates floors 1 and 2, then floor 1 adds floor 3.
resetState()
fireOnlinePlayerTick(towerRooms[1])
check(#queuedRooms == 2, "tower bottom queues the next two floors")
check(queuedContains(towerRooms[2].isoRoom)
    and queuedContains(towerRooms[3].isoRoom),
    "bottom-up window includes levels 1 and 2")
check(FloorByFloorSpawn.queuedLevels[904][3] ~= true,
    "bottom-up window stops before level 3")

fireOnlinePlayerTick(towerRooms[2])
check(#queuedRooms == 3 and queuedContains(towerRooms[4].isoRoom),
    "climbing one level extends the upper edge by one")
check(FloorByFloorSpawn.queuedLevels[904][15] ~= true,
    "16-floor tower roof remains unqueued")

-- A naturally seen distant room cannot advance anything: no handler exists.
Events.OnSeeNewRoom.Trigger(towerRooms[11].isoRoom)
check(#queuedRooms == 3 and FloorByFloorSpawn.queuedLevels[904][10] ~= true,
    "distant and synthetic room events cannot expand the window")

-- Top-down: floor 15 pre-generates 13 and 14; descending adds 12 in advance.
resetState()
fireLocalPlayerTick(towerRooms[16])
check(#queuedRooms == 2, "tower roof queues the next two floors below")
check(queuedContains(towerRooms[14].isoRoom)
    and queuedContains(towerRooms[15].isoRoom),
    "top-down window includes levels 13 and 14")
check(FloorByFloorSpawn.queuedLevels[904][12] ~= true,
    "top-down window initially stops before level 12")

fireLocalPlayerTick(towerRooms[15])
check(#queuedRooms == 3 and queuedContains(towerRooms[13].isoRoom),
    "descending one level extends the lower edge by one")

-- Middle floor includes exactly two floors on each side.
resetState()
fireOnlinePlayerTick(towerRooms[9]) -- level 8
check(#queuedRooms == 4, "middle floor queues four surrounding floors")
check(queuedContains(towerRooms[7].isoRoom)
    and queuedContains(towerRooms[8].isoRoom)
    and queuedContains(towerRooms[10].isoRoom)
    and queuedContains(towerRooms[11].isoRoom),
    "middle window contains levels 6, 7, 9 and 10")
check(FloorByFloorSpawn.queuedLevels[904][5] ~= true
    and FloorByFloorSpawn.queuedLevels[904][11] ~= true,
    "middle window excludes levels beyond two floors")

-- Two online players contribute the union of their independent windows.
resetState()
fireOnlinePlayersTick({ towerRooms[5], towerRooms[12] }) -- levels 4 and 11
check(#queuedRooms == 8, "two players queue the union of two five-floor windows")
check(FloorByFloorSpawn.queuedLevels[904][2] == true
    and FloorByFloorSpawn.queuedLevels[904][6] == true
    and FloorByFloorSpawn.queuedLevels[904][9] == true
    and FloorByFloorSpawn.queuedLevels[904][13] == true,
    "both multiplayer window edges are tracked")
check(FloorByFloorSpawn.queuedLevels[904][7] ~= true
    and FloorByFloorSpawn.queuedLevels[904][8] ~= true,
    "floors between separated player windows stay unqueued")

-- ------------------------------------------------- multi-chunk room split
-- A queued room spans two chunks; one is already marked (spawned by the
-- vanilla seen-path) while the other is not. The poll must only handle the
-- unmarked chunk, and must not touch chunks of un-queued rooms.
local chunkF = makeChunk("chunkF")
local chunkH = makeChunk("chunkH")
local roomF = makeRoom(300, nil, makeIsoRoom(300, { makeSquare(chunkF) }), 0)
local roomG = makeRoom(301, nil, makeIsoRoom(301, {
    makeSquare(chunkF),
    makeSquare(chunkH),
}), 1)
local splitBuilding = makeBuilding(902, { roomF, roomG }, false)

resetState()
-- Pretend the vanilla seen-path already spawned the current room and roomG's
-- share of chunkF.
chunkF:addSpawnedRoom(300)
chunkF:addSpawnedRoom(301)
fireOnlinePlayerTick(roomF)
check(FloorByFloorSpawn.pendingBuildings[902] ~= nil,
    "split building is pending")

currentTimeMs = currentTimeMs + 2100
runTick()
check(chunkSpawnCalls[chunkH] == 1,
    "only the unmarked chunk of the queued room is spawned")
check(chunkSpawnCalls[chunkF] == nil,
    "already-marked chunks are not spawned again")
check(spawnedChunks[chunkH] ~= nil and spawnedChunks[chunkH][301] == true,
    "newly handled chunk is marked")

-- -------------------------------------------------- single-room building
local roomH = makeRoom(400, nil, makeIsoRoom(400, { makeSquare(chunkA) }), 0)
local singleBuilding = makeBuilding(903, { roomH }, true)

resetState()
fireOnlinePlayerTick(roomH)
check(#queuedRooms == 0, "single-room building queues nothing")
check(tableEmpty(FloorByFloorSpawn.pendingBuildings),
    "single-room building is not pending")

-- ------------------------------------------------------- session reset
resetState()
fireOnlinePlayerTick(roomA)
check(#queuedRooms == 2, "five-floor window is queued after a fresh session")
Events.OnGameStart.handlers[1]()
check(tableEmpty(FloorByFloorSpawn.queuedLevels),
    "queued floors are cleared on a new game")
check(tableEmpty(FloorByFloorSpawn.queuedRoomIds),
    "queued rooms are cleared on a new game")
check(tableEmpty(FloorByFloorSpawn.pendingBuildings),
    "pending buildings are cleared on a new game")

if failures == 0 then
    print("PASS: Floor by Floor Spawn Build 42 fix tests")
else
    print("FAIL: " .. failures .. " assertion(s) failed")
    error("test failed with " .. failures .. " assertion(s)")
end

-- Floor by Floor Spawn - Build 42 fix (server side)
--
-- Vanilla behavior: the game spawns a building's room zombies only when the
-- player first SEES those rooms, and only for rooms whose floor is within
-- +/- 1 level of the player (VirtualZombieManager.shouldSpawnZombiesOnLevel).
-- In a building with a 3rd floor or higher, the rooms two or more floors
-- away from the player stay unspawned. The first time the player climbs to
-- that floor, all of those rooms pop in at once (a fresh zombie burst), and
-- none of those zombies could have been attracted down by sound before they
-- even existed.
--
-- What this mod does: floors populate progressively around each player's
-- actual position. When a player is physically inside a room, the current
-- floor plus two floors above and two below are queued through the game's own
-- IsoCell.roomSpotted() path (a five-floor window). The vanilla
-- ProcessSpottedRooms loop then marks each queued room doneSpawn (persisted
-- in the metagrid) and spawns its zombies with the normal sandbox population
-- rules. OnSeeNewRoom is deliberately not used as a progression signal, so
-- rooms seen across a tall atrium and synthetic events from queued rooms can
-- never cascade through the rest of the tower.
--
-- A slow safety poll covers the rare case of a huge building whose far
-- chunks are not loaded yet: whenever a chunk of an already-queued room
-- loads later, the poll spawns that chunk's share of the room directly
-- (addIndoorZombiesToChunk, the same call the vanilla chunk loader uses)
-- and marks the chunk as spawned, so the vanilla chunk loader will not
-- double-spawn it later.

if isClient() then
    return
end

local MOD_NAME = "FloorByFloorSpawn"
local MOD_VERSION = "1.1.0"
local POLL_INTERVAL_MS = 2000

FloorByFloorSpawn = FloorByFloorSpawn or {}
FloorByFloorSpawn.queuedLevels = FloorByFloorSpawn.queuedLevels or {}
FloorByFloorSpawn.queuedRoomIds = FloorByFloorSpawn.queuedRoomIds or {}
FloorByFloorSpawn.pendingBuildings = FloorByFloorSpawn.pendingBuildings or {}
FloorByFloorSpawn.lastPollMs = FloorByFloorSpawn.lastPollMs or 0

-- Queue one room through the game's own "first time seen" path. The vanilla
-- loop sets the room's doneSpawn flag (persisted) and runs the normal spawn
-- logic, so the room can never be spawned twice.
local function callRoomSpotted(cell, isoRoom)
    cell:roomSpotted(isoRoom)
    return true
end

local function queueRoom(cell, isoRoom)
    if cell == nil or isoRoom == nil then
        return false
    end
    return pcall(callRoomSpotted, cell, isoRoom)
end

local function getBuildingOf(roomDef)
    return roomDef:getBuilding()
end

-- Resolve an IsoRoom to its RoomDef; as a defensive fallback, also accept a
-- caller that already passes the RoomDef directly.
local function resolveRoomDef(seen)
    if seen == nil then
        return nil
    end
    if seen.getRoomDef ~= nil then
        return seen:getRoomDef()
    end
    if seen.getBuilding ~= nil then
        return seen
    end
    return nil
end

local function getBuildingID(building)
    return building:getID()
end

local function getRoomLevel(room)
    return room:getZ()
end

local function getBuildingRooms(building)
    return building:getRooms()
end

local function getIsoRoomOf(room)
    return room:getIsoRoom()
end

local function getRoomID(room)
    return room:getID()
end

local function getRoomSquares(isoRoom)
    return isoRoom:getSquares()
end

local function getSquareChunk(square)
    return square:getChunk()
end

local function getPlayerSquare(player)
    return player:getCurrentSquare()
end

local function getSquareRoom(square)
    return square:getRoom()
end

local function getOnlinePlayerList()
    return getOnlinePlayers()
end

local function getListSize(list)
    return list:size()
end

local function getListItem(list, index)
    return list:get(index)
end

local function getLocalPlayer()
    return getSpecificPlayer(0)
end

local function getChunkSpawned(chunk, roomId)
    return chunk:isSpawnedRoom(roomId)
end

local function getStreamedState(building)
    return building:isFullyStreamedIn()
end

local function getNowMs()
    return getTimestampMs()
end

local function markChunkSpawned(chunk, roomId)
    chunk:addSpawnedRoom(roomId)
    return true
end

local function spawnChunkZombies(vzm, chunk, isoRoom)
    vzm:addIndoorZombiesToChunk(chunk, isoRoom)
    return true
end

-- Queue a five-floor window centered on the player's physical floor.
local function queueFloorWindow(roomDef)
    local okLevel, centerLevel = pcall(getRoomLevel, roomDef)
    if not okLevel or type(centerLevel) ~= "number" then
        return
    end

    local okBuilding, building = pcall(getBuildingOf, roomDef)
    if not okBuilding or building == nil then
        return
    end

    local okId, buildingId = pcall(getBuildingID, building)
    if not okId then
        return
    end

    local queuedRooms = FloorByFloorSpawn.queuedRoomIds[buildingId]
    local okSeenRoomId, seenRoomId = pcall(getRoomID, roomDef)

    -- Track which floors of this building already had their rooms queued.
    local queuedLevels = FloorByFloorSpawn.queuedLevels[buildingId]
    if queuedLevels == nil then
        queuedLevels = {}
        FloorByFloorSpawn.queuedLevels[buildingId] = queuedLevels
    end
    local newlyQueuedLevel = false
    for targetLevel = centerLevel - 2, centerLevel + 2 do
        if not queuedLevels[targetLevel] then
            queuedLevels[targetLevel] = true
            newlyQueuedLevel = true
        end
    end
    if not newlyQueuedLevel then
        return
    end

    if queuedRooms == nil then
        queuedRooms = {}
        FloorByFloorSpawn.queuedRoomIds[buildingId] = queuedRooms
    end

    -- The room occupied by the player is handled by the vanilla seen-room
    -- flow itself; record it so it is never re-queued or polled twice.
    if okSeenRoomId then
        queuedRooms[seenRoomId] = true
    end

    local okRooms, rooms = pcall(getBuildingRooms, building)
    if not okRooms or rooms == nil then
        return
    end

    local cell = getCell()
    local queued = 0
    local count = rooms:size()
    for i = 0, count - 1 do
        local room = rooms:get(i)
        if room ~= nil and room ~= roomDef then
            local okRoomLevel, roomLevel = pcall(getRoomLevel, room)
            if okRoomLevel and type(roomLevel) == "number" and queuedLevels[roomLevel] then
                local okRoomId, roomId = pcall(getRoomID, room)
                if okRoomId and not queuedRooms[roomId] then
                    local okIsoRoom, isoRoom = pcall(getIsoRoomOf, room)
                    if okIsoRoom and isoRoom ~= nil and queueRoom(cell, isoRoom) then
                        queuedRooms[roomId] = true
                        queued = queued + 1
                    end
                end
            end
        end
    end

    -- If the building is already fully streamed in, the vanilla queue will
    -- spawn all of its rooms immediately and no safety poll is needed.
    -- Otherwise keep watching it so chunks that stream in later still get
    -- their zombies without waiting for the vanilla floor-distance gate.
    if queued > 0 then
        local okStreamed, streamed = pcall(getStreamedState, building)
        if okStreamed and streamed == true then
            FloorByFloorSpawn.pendingBuildings[buildingId] = nil
        else
            FloorByFloorSpawn.pendingBuildings[buildingId] = building
        end
        print("[" .. MOD_NAME .. "] building " .. tostring(buildingId)
            .. " floors " .. tostring(centerLevel - 2) .. " through "
            .. tostring(centerLevel + 2) .. " (center " .. tostring(centerLevel) .. ")"
            .. ": queued " .. tostring(queued) .. " room(s)")
    end
end

-- Advance progression only from the player's real current room.
local function updatePlayerFloor(player)
    if player == nil then
        return
    end

    local okSquare, square = pcall(getPlayerSquare, player)
    if not okSquare or square == nil then
        return
    end

    local okIsoRoom, isoRoom = pcall(getSquareRoom, square)
    if not okIsoRoom or isoRoom == nil then
        return
    end

    local okRoomDef, roomDef = pcall(resolveRoomDef, isoRoom)
    if not okRoomDef or roomDef == nil then
        return
    end

    queueFloorWindow(roomDef)
end

-- OnPlayerUpdate is not fired for remote players on a dedicated server.
-- Scan the server's online-player list from OnTick instead; in single player
-- the list may be empty, so fall back to the local player slot.
local function pollPlayerFloors()
    local foundOnlinePlayer = false
    local okPlayers, players = pcall(getOnlinePlayerList)
    if okPlayers and players ~= nil then
        local okCount, count = pcall(getListSize, players)
        if okCount and type(count) == "number" then
            for i = 0, count - 1 do
                local okPlayer, player = pcall(getListItem, players, i)
                if okPlayer and player ~= nil then
                    foundOnlinePlayer = true
                    updatePlayerFloor(player)
                end
            end
        end
    end

    if not foundOnlinePlayer then
        local okPlayer, player = pcall(getLocalPlayer)
        if okPlayer and player ~= nil then
            updatePlayerFloor(player)
        end
    end
end

-- Spawn one room's share for a single chunk with the same call the vanilla
-- chunk loader uses. The chunk is marked first so nothing double-spawns.
local function spawnRoomChunk(chunk, isoRoom, roomId)
    if chunk == nil or isoRoom == nil then
        return false
    end
    local vzm = VirtualZombieManager.instance
    if vzm == nil or vzm.addIndoorZombiesToChunk == nil then
        return false
    end
    local okMark = pcall(markChunkSpawned, chunk, roomId)
    local okSpawn = pcall(spawnChunkZombies, vzm, chunk, isoRoom)
    return okMark and okSpawn
end

local function pollPendingBuildings()
    local okNow, now = pcall(getNowMs)
    if not okNow or type(now) ~= "number" then
        return
    end
    if now - FloorByFloorSpawn.lastPollMs < POLL_INTERVAL_MS then
        return
    end
    FloorByFloorSpawn.lastPollMs = now

    for buildingId, building in pairs(FloorByFloorSpawn.pendingBuildings) do
        if building == nil then
            FloorByFloorSpawn.pendingBuildings[buildingId] = nil
        else
            local queuedRooms = FloorByFloorSpawn.queuedRoomIds[buildingId]
            if queuedRooms == nil then
                FloorByFloorSpawn.pendingBuildings[buildingId] = nil
            else
                local okRooms, rooms = pcall(getBuildingRooms, building)
                if not okRooms or rooms == nil then
                    FloorByFloorSpawn.pendingBuildings[buildingId] = nil
                else
                    local count = rooms:size()
                    for i = 0, count - 1 do
                        local room = rooms:get(i)
                        if room ~= nil then
                            local okIsoRoom, isoRoom = pcall(getIsoRoomOf, room)
                            if okIsoRoom and isoRoom ~= nil then
                                local okRoomId, roomId = pcall(getRoomID, room)
                                if okRoomId and queuedRooms[roomId] then
                                    local okSquares, squares = pcall(getRoomSquares, isoRoom)
                                    if okSquares and squares ~= nil then
                                        local seenChunks = {}
                                        for j = 0, squares:size() - 1 do
                                            local square = squares:get(j)
                                            if square ~= nil then
                                                local okChunk, chunk = pcall(getSquareChunk, square)
                                                if okChunk and chunk ~= nil and not seenChunks[chunk] then
                                                    seenChunks[chunk] = true
                                                    local okSpawned, spawned =
                                                        pcall(getChunkSpawned, chunk, roomId)
                                                    if okSpawned and not spawned then
                                                        spawnRoomChunk(chunk, isoRoom, roomId)
                                                    end
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

local function hasPendingBuildings()
    for _ in pairs(FloorByFloorSpawn.pendingBuildings) do
        return true
    end
    return false
end

local function onTick()
    pollPlayerFloors()
    if hasPendingBuildings() then
        pollPendingBuildings()
    end
end

-- doneSpawn and the per-chunk spawned-room marks are world state and survive
-- on their own; only the in-memory per-session tracking is reset.
local function onNewSession()
    FloorByFloorSpawn.queuedLevels = {}
    FloorByFloorSpawn.queuedRoomIds = {}
    FloorByFloorSpawn.pendingBuildings = {}
    FloorByFloorSpawn.lastPollMs = 0
end

Events.OnServerStarted.Add(onNewSession)
Events.OnGameStart.Add(onNewSession)
Events.OnTick.Add(onTick)

print("[" .. MOD_NAME .. "] v" .. MOD_VERSION
    .. " loaded (current floor plus two above and two below)")

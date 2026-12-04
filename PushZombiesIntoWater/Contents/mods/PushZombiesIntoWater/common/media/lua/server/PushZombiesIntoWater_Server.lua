local MODULE = "PushZombiesIntoWater"
local REQUEST_COMMAND = "RequestSink"
local BEGIN_COMMAND = "BeginSink"
local FINISH_COMMAND = "FinishSink"
local UNDERWATER_KEY = "PushZombiesIntoWater_Underwater"
local WATER_X_KEY = "PushZombiesIntoWater_X"
local WATER_Y_KEY = "PushZombiesIntoWater_Y"
local WATER_Z_KEY = "PushZombiesIntoWater_Z"

local MAX_PLAYER_DISTANCE_SQUARED = 6.25
local MIN_DIRECTION_DOT = 0.65
local SINK_DURATION_MS = 1800
local CORPSE_TARGET_LIFETIME_MS = 15000
local MOD_VERSION = "1.1.4"

local activeSinks = {}
local hiddenCorpseTargets = {}

print("[PushZombiesIntoWater] server v" .. MOD_VERSION .. " loaded")

local function findZombieByOnlineId(onlineId)
    local zombies = getCell():getZombieList()
    for index = 0, zombies:size() - 1 do
        local zombie = zombies:get(index)
        if zombie:getOnlineID() == onlineId then
            return zombie
        end
    end

    return nil
end


local function isSinkActive(zombie)
    for index = 1, #activeSinks do
        if activeSinks[index].zombie == zombie then
            return true
        end
    end

    return false
end


local function isValidDrowning(player, zombie, waterSquare)
    if not player or not zombie or zombie:isDead() or isSinkActive(zombie)
            or not waterSquare or not waterSquare:isWaterSquare() then
        return false
    end

    local playerDeltaX = zombie:getX() - player:getX()
    local playerDeltaY = zombie:getY() - player:getY()
    if playerDeltaX * playerDeltaX + playerDeltaY * playerDeltaY > MAX_PLAYER_DISTANCE_SQUARED then
        return false
    end

    local sourceSquare = zombie:getSquare()
    if not sourceSquare or sourceSquare:getZ() ~= waterSquare:getZ() then
        return false
    end

    local waterDeltaX = waterSquare:getX() - sourceSquare:getX()
    local waterDeltaY = waterSquare:getY() - sourceSquare:getY()
    if math.abs(waterDeltaX) > 1 or math.abs(waterDeltaY) > 1
            or (waterDeltaX == 0 and waterDeltaY == 0) then
        return false
    end

    local pushLength = math.sqrt(playerDeltaX * playerDeltaX + playerDeltaY * playerDeltaY)
    local waterLength = math.sqrt(waterDeltaX * waterDeltaX + waterDeltaY * waterDeltaY)
    if pushLength == 0 or waterLength == 0 then
        return false
    end

    local directionDot = (playerDeltaX * waterDeltaX + playerDeltaY * waterDeltaY)
        / (pushLength * waterLength)
    return directionDot >= MIN_DIRECTION_DOT
end


local function addCorpseTarget(onlineId, x, y, z)
    table.insert(hiddenCorpseTargets, {
        onlineId = onlineId,
        x = x,
        y = y,
        z = z,
        expiresAt = getTimestampMs() + CORPSE_TARGET_LIFETIME_MS
    })
end


local function bodyMatchesTarget(body, target)
    local square = body:getSquare()
    if not square or square:getZ() ~= target.z
            or math.abs(square:getX() - target.x) > 1
            or math.abs(square:getY() - target.y) > 1 then
        return false
    end

    local characterOnlineId = body:getCharacterOnlineID()
    return target.onlineId == nil or target.onlineId < 0
        or characterOnlineId < 0 or characterOnlineId == target.onlineId
end


local function onDeadBodySpawn(body)
    if not body or not instanceof(body, "IsoDeadBody") then
        return
    end

    for index = #hiddenCorpseTargets, 1, -1 do
        if bodyMatchesTarget(body, hiddenCorpseTargets[index]) then
            local target = hiddenCorpseTargets[index]
            local modData = body:getModData()
            modData[UNDERWATER_KEY] = true
            modData[WATER_X_KEY] = target.x
            modData[WATER_Y_KEY] = target.y
            modData[WATER_Z_KEY] = target.z
            body:transmitModData()
            table.remove(hiddenCorpseTargets, index)
            return
        end
    end


    local square = body:getSquare()
    if square and square:isWaterSquare() then
        local modData = body:getModData()
        modData[UNDERWATER_KEY] = true
        modData[WATER_X_KEY] = square:getX()
        modData[WATER_Y_KEY] = square:getY()
        modData[WATER_Z_KEY] = square:getZ()
        body:transmitModData()
    end
end


local function startSink(player, zombie, waterSquare)
    zombie:setTarget(nil)
    zombie:knockDown(false)

    local sink = {
        player = player,
        zombie = zombie,
        onlineId = zombie:getOnlineID(),
        startTime = getTimestampMs(),
        fromX = zombie:getX(),
        fromY = zombie:getY(),
        x = waterSquare:getX(),
        y = waterSquare:getY(),
        z = waterSquare:getZ()
    }
    table.insert(activeSinks, sink)

    sendServerCommand(MODULE, BEGIN_COMMAND, {
        zombieId = sink.onlineId,
        x = sink.x,
        y = sink.y,
        z = sink.z,
        durationMs = SINK_DURATION_MS
    })
end


local function finishSink(sink)
    local zombie = sink.zombie
    addCorpseTarget(sink.onlineId, sink.x, sink.y, sink.z)

    sendServerCommand(MODULE, FINISH_COMMAND, {
        zombieId = sink.onlineId,
        x = sink.x,
        y = sink.y,
        z = sink.z
    })

    if not zombie:isDead() then
        zombie:setPosition(sink.x + 0.5, sink.y + 0.5, sink.z)
        zombie:setCurrentSquare(getCell():getGridSquare(sink.x, sink.y, sink.z))
        zombie:setOnFloor(true)
        local body = zombie:dieNetwork(sink.player, nil, false, nil)
        if body then
            local modData = body:getModData()
            modData[UNDERWATER_KEY] = true
            modData[WATER_X_KEY] = sink.x
            modData[WATER_Y_KEY] = sink.y
            modData[WATER_Z_KEY] = sink.z
            body:transmitModData()
        end
    end
end


local function onTick()
    local now = getTimestampMs()

    for index = #activeSinks, 1, -1 do
        local sink = activeSinks[index]
        local zombie = sink.zombie
        local progress = math.min((now - sink.startTime) / SINK_DURATION_MS, 1)

        if zombie:isDead() then
            finishSink(sink)
            table.remove(activeSinks, index)
        else
            local easedProgress = progress * progress * (3 - 2 * progress)
            local x = sink.fromX + (sink.x + 0.5 - sink.fromX) * easedProgress
            local y = sink.fromY + (sink.y + 0.5 - sink.fromY) * easedProgress
            zombie:setPosition(x, y, sink.z)
            zombie:setCurrentSquareFromPosition(x, y, sink.z)
            if progress >= 0.20 then
                zombie:setOnFloor(true)
            end

            if progress >= 1 then
                finishSink(sink)
                table.remove(activeSinks, index)
            end
        end
    end

    for index = #hiddenCorpseTargets, 1, -1 do
        if now >= hiddenCorpseTargets[index].expiresAt then
            table.remove(hiddenCorpseTargets, index)
        end
    end
end


local function onClientCommand(module, command, player, args)
    if module ~= MODULE or command ~= REQUEST_COMMAND or not args then
        return
    end

    local zombieId = tonumber(args.zombieId)
    local x = tonumber(args.x)
    local y = tonumber(args.y)
    local z = tonumber(args.z)
    if not zombieId or zombieId < 0 or not x or not y or not z then
        return
    end

    x = math.floor(x)
    y = math.floor(y)
    z = math.floor(z)

    local zombie = findZombieByOnlineId(zombieId)
    local waterSquare = getCell():getGridSquare(x, y, z)
    if isValidDrowning(player, zombie, waterSquare) then
        startSink(player, zombie, waterSquare)
    end
end


Events.OnClientCommand.Add(onClientCommand)
Events.OnDeadBodySpawn.Add(onDeadBodySpawn)
Events.OnTick.Add(onTick)

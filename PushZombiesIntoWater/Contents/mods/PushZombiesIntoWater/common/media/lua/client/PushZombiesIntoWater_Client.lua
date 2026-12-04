local MODULE = "PushZombiesIntoWater"
local REQUEST_COMMAND = "RequestSink"
local BEGIN_COMMAND = "BeginSink"
local FINISH_COMMAND = "FinishSink"
local UNDERWATER_KEY = "PushZombiesIntoWater_Underwater"
local WATER_X_KEY = "PushZombiesIntoWater_X"
local WATER_Y_KEY = "PushZombiesIntoWater_Y"
local WATER_Z_KEY = "PushZombiesIntoWater_Z"

local MAX_EDGE_DISTANCE = 0.80
local MIN_DIRECTION_DOT = 0.70
local SINK_DURATION_MS = 1800
local SINK_RENDER_OFFSET = 42
local CORPSE_TARGET_LIFETIME_MS = 15000
local HIDDEN_BODY_GRACE_MS = 5000
local MOD_VERSION = "1.1.4"

local activeSinks = {}
local hiddenCorpseTargets = {}
local hiddenBodies = {}

print("[PushZombiesIntoWater] client v" .. MOD_VERSION .. " loaded")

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

local function distanceToWaterEdge(zombie, sourceSquare, offsetX, offsetY)
    local distanceX = 0
    local distanceY = 0

    if offsetX > 0 then
        distanceX = sourceSquare:getX() + 1 - zombie:getX()
    elseif offsetX < 0 then
        distanceX = zombie:getX() - sourceSquare:getX()
    end

    if offsetY > 0 then
        distanceY = sourceSquare:getY() + 1 - zombie:getY()
    elseif offsetY < 0 then
        distanceY = zombie:getY() - sourceSquare:getY()
    end

    return math.sqrt(distanceX * distanceX + distanceY * distanceY)
end

local function findWaterBehind(attacker, zombie)
    local sourceSquare = zombie:getSquare()
    if not sourceSquare then
        return nil
    end

    local pushX = zombie:getX() - attacker:getX()
    local pushY = zombie:getY() - attacker:getY()
    local pushLength = math.sqrt(pushX * pushX + pushY * pushY)
    if pushLength == 0 then
        return nil
    end

    local bestSquare = nil
    local bestDot = MIN_DIRECTION_DOT
    local cell = getCell()

    for offsetX = -1, 1 do
        for offsetY = -1, 1 do
            if offsetX ~= 0 or offsetY ~= 0 then
                local square = cell:getGridSquare(
                    sourceSquare:getX() + offsetX,
                    sourceSquare:getY() + offsetY,
                    sourceSquare:getZ()
                )

                if square and square:isWaterSquare()
                        and distanceToWaterEdge(zombie, sourceSquare, offsetX, offsetY) <= MAX_EDGE_DISTANCE then
                    local offsetLength = math.sqrt(offsetX * offsetX + offsetY * offsetY)
                    local dot = (pushX * offsetX + pushY * offsetY) / (pushLength * offsetLength)
                    if dot > bestDot then
                        bestDot = dot
                        bestSquare = square
                    end
                end
            end
        end
    end

    return bestSquare
end


local function isSinkActive(zombie)
    for index = 1, #activeSinks do
        if activeSinks[index].zombie == zombie then
            return true
        end
    end

    return false
end


local function collectNearbyBodies(x, y, z)
    local bodies = {}

    for offsetX = -1, 1 do
        for offsetY = -1, 1 do
            local square = getCell():getGridSquare(x + offsetX, y + offsetY, z)
            if square then
                local objects = square:getStaticMovingObjects()
                for index = 0, objects:size() - 1 do
                    local object = objects:get(index)
                    if instanceof(object, "IsoDeadBody") then
                        bodies[object] = true
                    end
                end
            end
        end
    end

    return bodies
end


local function addCorpseTarget(onlineId, x, y, z, existingBodies)
    local target = {
        onlineId = onlineId,
        x = x,
        y = y,
        z = z,
        existingBodies = existingBodies,
        expiresAt = getTimestampMs() + CORPSE_TARGET_LIFETIME_MS
    }
    table.insert(hiddenCorpseTargets, target)
    return target
end


local function keepBodyHidden(body)
    body:setDoRender(false)
    body:setAlphaAndTarget(0)
    body:setTargetAlpha(0)
end


local function hideBody(body)
    local modData = body:getModData()
    modData[UNDERWATER_KEY] = true
    keepBodyHidden(body)

    for index = 1, #hiddenBodies do
        if hiddenBodies[index].body == body then
            hiddenBodies[index].missingSince = nil
            return
        end
    end

    local square = body:getSquare()
    if square then
        print(string.format(
            "[PushZombiesIntoWater] hiding corpse at %d,%d,%d",
            square:getX(), square:getY(), square:getZ()
        ))
    end

    table.insert(hiddenBodies, {
        body = body,
        missingSince = nil
    })
end


local function markBodyUnderwater(body, waterSquare)
    local modData = body:getModData()
    modData[UNDERWATER_KEY] = true
    modData[WATER_X_KEY] = waterSquare:getX()
    modData[WATER_Y_KEY] = waterSquare:getY()
    modData[WATER_Z_KEY] = waterSquare:getZ()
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


local function moveBodyIntoWater(body, target)
    local waterSquare = getCell():getGridSquare(target.x, target.y, target.z)
    local sourceSquare = body:getSquare()
    if not sourceSquare or not waterSquare or not waterSquare:isWaterSquare() then
        return false
    end

    markBodyUnderwater(body, waterSquare)
    keepBodyHidden(body)

    if sourceSquare ~= waterSquare then
        sourceSquare:removeCorpse(body, false)

        body:setX(waterSquare:getX() + 0.5)
        body:setY(waterSquare:getY() + 0.5)
        body:setZ(waterSquare:getZ())
        body:setSquare(waterSquare)
        body:setCurrent(waterSquare)

        waterSquare:addCorpse(body, false)
    end

    hideBody(body)
    if isClient() then
        body:transmitModData()
    end

    return true
end


local function tryHideBody(body)
    if not body or not instanceof(body, "IsoDeadBody") then
        return false
    end

    local modData = body:getModData()
    if modData[UNDERWATER_KEY] then
        local x = tonumber(modData[WATER_X_KEY])
        local y = tonumber(modData[WATER_Y_KEY])
        local z = tonumber(modData[WATER_Z_KEY])
        if x and y and z and moveBodyIntoWater(body, { x = x, y = y, z = z }) then
            return true
        end

        hideBody(body)
        return true
    end

    for index = #hiddenCorpseTargets, 1, -1 do
        local target = hiddenCorpseTargets[index]
        if (not target.existingBodies or not target.existingBodies[body])
                and bodyMatchesTarget(body, target) then
            if moveBodyIntoWater(body, target) then
                table.remove(hiddenCorpseTargets, index)
                return true
            end
        end
    end

    local square = body:getSquare()
    if square and square:isWaterSquare() then
        markBodyUnderwater(body, square)
        hideBody(body)
        if isClient() then
            body:transmitModData()
        end
        return true
    end

    return false
end


local function hideBodiesAtTarget(target)
    local matchingBodies = {}
    local scanRadius = 0
    if target.existingBodies or (target.onlineId and target.onlineId >= 0) then
        scanRadius = 1
    end

    for offsetX = -scanRadius, scanRadius do
        for offsetY = -scanRadius, scanRadius do
            local square = getCell():getGridSquare(target.x + offsetX, target.y + offsetY, target.z)
            if square then
                local objects = square:getStaticMovingObjects()
                for index = 0, objects:size() - 1 do
                    local object = objects:get(index)
                    if instanceof(object, "IsoDeadBody")
                            and (not target.existingBodies or not target.existingBodies[object])
                            and bodyMatchesTarget(object, target) then
                        table.insert(matchingBodies, object)
                    end
                end
            end
        end
    end

    if #matchingBodies > 0 then
        return moveBodyIntoWater(matchingBodies[1], target)
    end

    return false
end


local function startSink(zombie, killer, waterSquare, durationMs)
    if not zombie or zombie:isDead() or isSinkActive(zombie) then
        return
    end

    zombie:setTarget(nil)
    zombie:knockDown(false)

    table.insert(activeSinks, {
        zombie = zombie,
        killer = killer,
        onlineId = zombie:getOnlineID(),
        startTime = getTimestampMs(),
        durationMs = durationMs or SINK_DURATION_MS,
        fromX = zombie:getX(),
        fromY = zombie:getY(),
        x = waterSquare:getX(),
        y = waterSquare:getY(),
        z = waterSquare:getZ(),
        existingBodies = collectNearbyBodies(waterSquare:getX(), waterSquare:getY(), waterSquare:getZ()),
        originalRenderOffset = zombie:getRenderYOffset()
    })
end


local function updateSink(sink, now)
    local zombie = sink.zombie
    if zombie:isDead() then
        local target = addCorpseTarget(
            sink.onlineId, sink.x, sink.y, sink.z, sink.existingBodies
        )
        hideBodiesAtTarget(target)
        return true
    end

    local progress = math.min((now - sink.startTime) / sink.durationMs, 1)
    local easedProgress = progress * progress * (3 - 2 * progress)
    local x = sink.fromX + (sink.x + 0.5 - sink.fromX) * easedProgress
    local y = sink.fromY + (sink.y + 0.5 - sink.fromY) * easedProgress

    zombie:setPosition(x, y, sink.z)
    zombie:setCurrentSquareFromPosition(x, y, sink.z)
    if progress >= 0.20 then
        zombie:setOnFloor(true)
    end

    zombie:setRenderYOffset(sink.originalRenderOffset + SINK_RENDER_OFFSET * easedProgress)

    if progress < 1 then
        return false
    end

    zombie:setPosition(sink.x + 0.5, sink.y + 0.5, sink.z)
    zombie:setCurrentSquare(getCell():getGridSquare(sink.x, sink.y, sink.z))

    if not isClient() then
        local target = {
            onlineId = sink.onlineId,
            x = sink.x,
            y = sink.y,
            z = sink.z
        }
        target.existingBodies = sink.existingBodies
        target.expiresAt = getTimestampMs() + CORPSE_TARGET_LIFETIME_MS
        table.insert(hiddenCorpseTargets, target)

        local body = zombie:dieNetwork(sink.killer, nil, false, nil)
        if body then
            print("[PushZombiesIntoWater] captured corpse directly")
            moveBodyIntoWater(body, target)
        else
            print("[PushZombiesIntoWater] direct corpse capture returned nil")
            hideBodiesAtTarget(target)
        end
        return true
    end

    return false
end


local function onTick()
    local now = getTimestampMs()

    for index = #activeSinks, 1, -1 do
        if updateSink(activeSinks[index], now) then
            table.remove(activeSinks, index)
        end
    end

    for index = #hiddenCorpseTargets, 1, -1 do
        if now >= hiddenCorpseTargets[index].expiresAt then
            table.remove(hiddenCorpseTargets, index)
        elseif hideBodiesAtTarget(hiddenCorpseTargets[index]) then
            table.remove(hiddenCorpseTargets, index)
        end
    end

    for index = #hiddenBodies, 1, -1 do
        local entry = hiddenBodies[index]
        local body = entry.body
        keepBodyHidden(body)

        if body:getSquare() and body:getStaticMovingObjectIndex() ~= -1 then
            entry.missingSince = nil
        elseif not entry.missingSince then
            entry.missingSince = now
        elseif now - entry.missingSince >= HIDDEN_BODY_GRACE_MS then
            table.remove(hiddenBodies, index)
        end
    end
end


local function onDeadBodySpawn(body)
    tryHideBody(body)
end


local function onObjectAdded(object)
    if instanceof(object, "IsoDeadBody") then
        tryHideBody(object)
    end
end


local function onLoadGridSquare(square)
    if not square then
        return
    end

    local objects = square:getStaticMovingObjects()
    local bodies = {}
    for index = 0, objects:size() - 1 do
        local object = objects:get(index)
        if instanceof(object, "IsoDeadBody") then
            table.insert(bodies, object)
        end
    end


    for index = 1, #bodies do
        tryHideBody(bodies[index])
    end
end


local function onServerCommand(module, command, args)
    if module ~= MODULE or not args then
        return
    end

    if command == BEGIN_COMMAND then
        local zombie = findZombieByOnlineId(tonumber(args.zombieId))
        local x = math.floor(tonumber(args.x))
        local y = math.floor(tonumber(args.y))
        local z = math.floor(tonumber(args.z))
        local waterSquare = getCell():getGridSquare(x, y, z)
        if zombie and waterSquare and waterSquare:isWaterSquare() then
            startSink(zombie, nil, waterSquare, tonumber(args.durationMs))
        end
    elseif command == FINISH_COMMAND then
        local target = {
            onlineId = tonumber(args.zombieId),
            x = math.floor(tonumber(args.x)),
            y = math.floor(tonumber(args.y)),
            z = math.floor(tonumber(args.z))
        }
        addCorpseTarget(target.onlineId, target.x, target.y, target.z)
        hideBodiesAtTarget(target)
    end
end


local function onWeaponHitCharacter(attacker, target, weapon, damage)
    if not instanceof(target, "IsoZombie") or target:isDead() or target:isOnFloor() or isSinkActive(target) then
        return
    end

    if not attacker:isPerformingShoveAnimation() then
        return
    end

    local waterSquare = findWaterBehind(attacker, target)
    if not waterSquare then
        return
    end

    if isClient() then
        sendClientCommand(attacker, MODULE, REQUEST_COMMAND, {
            zombieId = target:getOnlineID(),
            x = waterSquare:getX(),
            y = waterSquare:getY(),
            z = waterSquare:getZ()
        })
    else
        startSink(target, attacker, waterSquare, SINK_DURATION_MS)
    end
end


Events.OnWeaponHitCharacter.Add(onWeaponHitCharacter)
Events.OnServerCommand.Add(onServerCommand)
Events.OnDeadBodySpawn.Add(onDeadBodySpawn)
Events.OnObjectAdded.Add(onObjectAdded)
Events.LoadGridsquare.Add(onLoadGridSquare)
Events.OnTick.Add(onTick)

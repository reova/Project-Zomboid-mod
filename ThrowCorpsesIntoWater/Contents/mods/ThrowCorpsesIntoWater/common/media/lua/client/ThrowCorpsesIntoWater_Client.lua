local UNDERWATER_KEY = "ThrowCorpsesIntoWater_Underwater"
local WATER_X_KEY = "ThrowCorpsesIntoWater_X"
local WATER_Y_KEY = "ThrowCorpsesIntoWater_Y"
local WATER_Z_KEY = "ThrowCorpsesIntoWater_Z"

local MAX_GRABBER_DISTANCE_SQUARED = 16

local hiddenBodies = {}


local function keepBodyHidden(body)
    body:setDoRender(false)
    body:setAlphaAndTarget(0)
    body:setTargetAlpha(0)
end


local function hideBody(body)
    if not body or not instanceof(body, "IsoDeadBody") then
        return
    end

    keepBodyHidden(body)
    hiddenBodies[body] = true
end


local function isUnderwater(body)
    return body and body:getModData()[UNDERWATER_KEY] == true
end


local function findLocalGrabber(body)
    local grabbedBy = tonumber(body:getModData().lastPlayerGrabbed)
    if not grabbedBy then
        return nil
    end

    for playerIndex = 0, getNumActivePlayers() - 1 do
        local player = getSpecificPlayer(playerIndex)
        if player and (not isClient() or player:isLocalPlayer()) then
            local playerId
            if isClient() then
                playerId = player:getOnlineID()
            else
                playerId = player:getPlayerNum()
            end

            if tonumber(playerId) == grabbedBy then
                return player
            end
        end
    end

    return nil
end


local function isGrabberCloseToBody(player, body)
    if not player or not player:getSquare() or not body:getSquare()
            or player:getSquare():getZ() ~= body:getSquare():getZ() then
        return false
    end

    local deltaX = player:getX() - body:getX()
    local deltaY = player:getY() - body:getY()
    return deltaX * deltaX + deltaY * deltaY <= MAX_GRABBER_DISTANCE_SQUARED
end


local function findBestAdjacentWater(body, player)
    local sourceSquare = body:getSquare()
    if not sourceSquare then
        return nil
    end

    if sourceSquare:isWaterSquare() then
        return sourceSquare
    end

    local throwX = body:getX() - player:getX()
    local throwY = body:getY() - player:getY()
    local throwLength = math.sqrt(throwX * throwX + throwY * throwY)
    local bestSquare = nil
    local bestScore = nil

    for offsetX = -1, 1 do
        for offsetY = -1, 1 do
            if offsetX ~= 0 or offsetY ~= 0 then
                local square = getCell():getGridSquare(
                    sourceSquare:getX() + offsetX,
                    sourceSquare:getY() + offsetY,
                    sourceSquare:getZ()
                )

                if square and square:isWaterSquare() then
                    local centerX = square:getX() + 0.5
                    local centerY = square:getY() + 0.5
                    local deltaX = centerX - body:getX()
                    local deltaY = centerY - body:getY()
                    local score = deltaX * deltaX + deltaY * deltaY

                    -- When two water squares are equally close, prefer the one
                    -- continuing away from the player through the dropped body.
                    if throwLength > 0 then
                        local waterLength = math.sqrt(deltaX * deltaX + deltaY * deltaY)
                        if waterLength > 0 then
                            local alignment = (throwX * deltaX + throwY * deltaY)
                                / (throwLength * waterLength)
                            score = score - alignment * 0.20
                        end
                    end

                    if not bestScore or score < bestScore then
                        bestScore = score
                        bestSquare = square
                    end
                end
            end
        end
    end

    return bestSquare
end


local function showSplash(waterSquare)
    local offsetX = ZombRandFloat(-0.15, 0.15)
    local offsetY = ZombRandFloat(-0.15, 0.15)
    waterSquare:startWaterSplash(true, offsetX, offsetY)

    if isClient() then
        transmitBigWaterSplash(waterSquare:getX(), waterSquare:getY(), offsetX, offsetY)
    end
end


local function moveBodyIntoWater(body, waterSquare)
    local sourceSquare = body:getSquare()
    if not sourceSquare or not waterSquare then
        return false
    end

    local modData = body:getModData()
    modData[UNDERWATER_KEY] = true
    modData[WATER_X_KEY] = waterSquare:getX()
    modData[WATER_Y_KEY] = waterSquare:getY()
    modData[WATER_Z_KEY] = waterSquare:getZ()

    hideBody(body)

    if sourceSquare ~= waterSquare then
        sourceSquare:removeCorpse(body, false)

        body:setX(waterSquare:getX() + 0.5)
        body:setY(waterSquare:getY() + 0.5)
        body:setZ(waterSquare:getZ())
        body:setSquare(waterSquare)
        body:setCurrent(waterSquare)

        waterSquare:addCorpse(body, false)
    end

    if isClient() then
        body:transmitModData()
    end

    showSplash(waterSquare)
    return true
end


local function onDeadBodySpawn(body)
    if not body or not instanceof(body, "IsoDeadBody") then
        return
    end

    if isUnderwater(body) then
        hideBody(body)
        return
    end

    local player = findLocalGrabber(body)
    if not isGrabberCloseToBody(player, body) then
        return
    end

    local waterSquare = findBestAdjacentWater(body, player)
    if waterSquare then
        moveBodyIntoWater(body, waterSquare)
    end
end


local function onObjectAdded(object)
    if instanceof(object, "IsoDeadBody") and isUnderwater(object) then
        hideBody(object)
    end
end


local function onLoadGridSquare(square)
    if not square then
        return
    end

    local objects = square:getStaticMovingObjects()
    for index = 0, objects:size() - 1 do
        local object = objects:get(index)
        if instanceof(object, "IsoDeadBody") and isUnderwater(object) then
            hideBody(object)
        end
    end
end


local function onTick()
    for body in pairs(hiddenBodies) do
        if body:getStaticMovingObjectIndex() == -1 then
            hiddenBodies[body] = nil
        else
            keepBodyHidden(body)
        end
    end
end


Events.OnDeadBodySpawn.Add(onDeadBodySpawn)
Events.OnObjectAdded.Add(onObjectAdded)
Events.LoadGridsquare.Add(onLoadGridSquare)
Events.OnTick.Add(onTick)

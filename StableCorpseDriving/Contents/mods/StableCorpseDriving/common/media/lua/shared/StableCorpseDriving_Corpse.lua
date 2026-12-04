--[[
	Stable Corpse Driving - corpse physics tuning (shared)

	When a vehicle wheel runs over a corpse, the vanilla physics applies an
	upward impulse to that wheel. Its strength is scaled by the corpse's
	modData.corpseSize (vanilla zombie corpses have no explicit size, so the
	code falls back to 1.0). At high speed, or with several corpses in one
	tile, those impulses stack and launch the car, leaving it briefly
	uncontrollable.

	This script sets corpseSize on zombie corpses to a small value. The car
	still collides with the corpse (the hit is registered, the run-over sound
	still plays, the usual damage still applies), but it no longer gets
	launched into the air. Nothing is moved and no corpse is removed.
]]

-- Lower = smoother. 0 removes the bump completely.
local CORPSE_BUMP_SCALE = 0.1

-- How often (in ticks) the belt-and-suspenders sweep runs near each player.
local SWEEP_INTERVAL_TICKS = 120
-- Radius (in tiles) of the periodic sweep around each player.
local SWEEP_RADIUS = 8


local function shouldTuneCorpse(body)
	if not body or not instanceof(body, "IsoDeadBody") then
		return false
	end

	local ok, isZombie = pcall(function() return body:isZombie() end)
	if ok then
		return isZombie == true
	end

	-- Fallback for builds where isZombie() is unavailable: only tune corpses
	-- that have no explicit size set yet (i.e. vanilla zombie corpses).
	local modData = body:getModData()
	return not modData or modData.corpseSize == nil
end


local function applyCorpseSize(body)
	if not shouldTuneCorpse(body) then
		return
	end

	local modData = body:getModData()
	if not modData then
		return
	end
	modData.corpseSize = CORPSE_BUMP_SCALE
end


local function applyToSquare(square)
	if not square then
		return
	end

	local objects = square:getStaticMovingObjects()
	if not objects then
		return
	end
	for index = 0, objects:size() - 1 do
		applyCorpseSize(objects:get(index))
	end
end


local function onObjectAdded(object)
	applyCorpseSize(object)
end


local function onLoadGridSquare(square)
	applyToSquare(square)
end


local function collectNearbyPlayers()
	local players = {}
	local foundAny = false

	-- Guard environment globals (they are not all registered in every Lua
	-- environment) and avoid the next() builtin, which Kahlua does not provide.
	local serverSide = isServer and isServer()
	if serverSide then
		local getOnlinePlayersFn = getOnlinePlayers
		local online = getOnlinePlayersFn and getOnlinePlayersFn()
		if online then
			for index = 0, online:size() - 1 do
				local player = online:get(index)
				if player then
					players[player] = true
					foundAny = true
				end
			end
		end
	end

	local clientSide = isClient and isClient()
	if (clientSide or not foundAny) and getNumActivePlayers then
		for index = 0, getNumActivePlayers() - 1 do
			local getPlayer = getSpecificPlayer
			local player = getPlayer and getPlayer(index)
			if player and (not clientSide or player:isLocalPlayer()) then
				players[player] = true
				foundAny = true
			end
		end
	end

	return players
end


local sweepTick = 0
local function onTick()
	sweepTick = sweepTick + 1
	if sweepTick < SWEEP_INTERVAL_TICKS then
		return
	end
	sweepTick = 0

	local players = collectNearbyPlayers()
	for player in pairs(players) do
		local square = player and player:getSquare()
		if square then
			local z = square:getZ()
			for offsetX = -SWEEP_RADIUS, SWEEP_RADIUS do
				for offsetY = -SWEEP_RADIUS, SWEEP_RADIUS do
					applyToSquare(getCell():getGridSquare(
						square:getX() + offsetX,
						square:getY() + offsetY,
						z
					))
				end
			end
		end
	end
end


Events.OnDeadBodySpawn.Add(applyCorpseSize)
Events.OnObjectAdded.Add(onObjectAdded)
Events.LoadGridsquare.Add(onLoadGridSquare)
Events.OnTick.Add(onTick)

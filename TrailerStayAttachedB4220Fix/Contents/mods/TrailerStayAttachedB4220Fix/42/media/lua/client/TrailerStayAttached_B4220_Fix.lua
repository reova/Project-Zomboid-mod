-- Trailer Stay Attached - Build 42.20 Fix (client)
--
-- Vanilla behavior: while a trailer is attached, the game keeps a Bullet
-- 6DOF (or rope) constraint between the towing vehicle and the trailer.
-- When the towing vehicle collides with a zombie, obstacle or building, the
-- physics engine reports the hitch impulse through
-- Bullet.onVehicleConstraintImpulse(). If that impulse reaches the game's
-- threshold (1500 while both vehicles are upright, 500 otherwise) AND the
-- constraint has not been "recently changed" (constraintChangedTime within
-- the last 2000ms), the game detaches the trailer and plays a metal break
-- sound. Separately, every frame the game runs checkTrailerVerticalAlignment:
-- if either hitched vehicle's up-vector drops below 0.8 (tilted more than
-- ~37 degrees), it also detaches the trailer.
--
-- How this mod keeps the trailer attached:
--  1. Anti-detach: while a pair is being driven or still moving, this mod
--     refreshes constraintChangedTime on both vehicles every 200ms, so
--     collision impulses always land inside the game's 2000ms ignore window
--     and never trigger the impulse detach.
--  2. Anti-fling: every frame it compares the towing vehicle's hitch point
--     with the trailer's tow point. If the trailer has been thrown away from
--     the hitch (B42 physics bug), it calls the game's own
--     BaseVehicle.positionTrailer() to snap it back and rebuild the
--     constraint. Snapping is throttled to avoid teleporting every frame.
--  3. Auto re-hitch: if the trailer still gets detached (e.g. the vanilla
--     tipped-over check fires during a violent collision), and the rig was
--     being driven/moved, this mod re-attaches it through the same server
--     command the vanilla hitch action uses. It never re-hitches a genuinely
--     tipped-over trailer, and never after a manual detach (the driver is
--     outside the vehicle then, so re-hitching is skipped).
--  4. Jackknife safety: while reversing and turning, the trailer can fold
--     sideways until it touches the towing vehicle. The physics solver does
--     NOT like two connected bodies overlapping, so this mod never forces
--     the trailer's orientation (that fights the constraint and locks both
--     vehicles up). Instead:
--       * While the fold is deep, the towing vehicle's steering input is
--         eased toward straight, so the fold stops deepening and backing up
--         straight naturally straightens the rig again.
--       * If the trailer still gets flung off the hitch, the anti-fling
--         snap (with the soft constraint window) pulls it back gently.
--       * If the trailer detaches, it only re-hitches once the rig has
--         straightened out again.
--
-- What is NOT changed:
--  * Manual detach from the vehicle radial menu (the driver is outside the
--    vehicle, so the auto re-hitch does not apply).
--  * A trailer that is genuinely tipped over stays detached (up-vector below
--    0.8), keeping the vanilla safety net.
--  * Vehicle scripts, stats, cargo and livestock are untouched.

local MOD_NAME = "TrailerStayAttached_B4220_Fix"
local MOD_VERSION = "1.3.2"
local REFRESH_INTERVAL_MS = 200 -- the game's ignore window is 2000ms
local ACTIVE_SPEED_KMH = 0.05
-- Separation (in meters) beyond which we consider the trailer "thrown away"
-- from the hitch and snap it back. Normal constraint play is far below this.
local STABILIZE_HORIZONTAL_M = 3.0
local STABILIZE_VERTICAL_M = 3.0
-- Minimum time between two snap-backs, so a stuck/landing trailer is not
-- teleported every frame.
local STABILIZE_COOLDOWN_MS = 250
-- Same value the vanilla game uses to decide a vehicle is tipped over
-- (getUpVectorDot < 0.8): we never snap a tipped trailer back.
local STABILIZE_UP_DOT_MIN = 0.8
-- Steering safety: once the fold exceeds this angle, the towing vehicle's
-- steering input is reduced (kept at this fraction) so the fold cannot
-- deepen into an overlap/fling. Backing up straight then straightens the
-- rig naturally.
local STEER_FOLD_LIMIT = 45
local STEER_KEEP_FRACTION = 0.5
-- After a detach, re-hitch within this window while the rig is still being
-- driven; a trailer that stays detached longer is left alone.
local RECONNECT_WINDOW_MS = 8000
-- Maximum re-hitch attempts per detach, so we never spam the server.
local RECONNECT_MAX_TRIES = 3
-- Forget tracked pairs that have been gone for this long.
local FORGET_PAIRS_MS = 10000
-- Fold angle below which the auto re-hitch is allowed (a folded re-hitch
-- bakes the fold into the constraint and makes the next jackknife worse).
local REHITCH_MAX_FOLD = 35

TrailerStayAttached_B4220 = TrailerStayAttached_B4220 or {}
TrailerStayAttached_B4220.lastRefreshMs = 0
TrailerStayAttached_B4220.lastStabilizeMs = 0
TrailerStayAttached_B4220.knownPairs = {}

local function nowMs()
	-- getTimestamp() returns SECONDS; the game's ignore window works in
	-- milliseconds, so use getTimestampMs() (with a safe fallback).
	local ok, ms = pcall(function() return getTimestampMs() end)
	if ok and type(ms) == "number" then
		return ms
	end
	return getTimestamp() * 1000
end

local function isBeingDriven(vehicle)
	return vehicle ~= nil and vehicle:getDriver() ~= nil
end

local function isMoving(vehicle)
	if vehicle == nil then
		return false
	end
	local ok, speed = pcall(function() return vehicle:getCurrentSpeedKmHour() end)
	if not ok or type(speed) ~= "number" then
		return false
	end
	return math.abs(speed) > ACTIVE_SPEED_KMH
end

local function isActivePair(towing, trailer)
	return isBeingDriven(towing) or isBeingDriven(trailer)
		or isMoving(towing) or isMoving(trailer)
end

local function isSimulatedLocally(vehicle)
	if not isClient() then
		return true
	end
	local ok, result = pcall(function() return vehicle:isLocalPhysicSim() end)
	if not ok then
		return false
	end
	return result == true
end

local function refreshPair(towing, trailer)
	if towing == nil or trailer == nil then
		return
	end
	if not isSimulatedLocally(towing) or not isSimulatedLocally(trailer) then
		return
	end
	if not isActivePair(towing, trailer) then
		return
	end
	-- Keep the game's "constraint just changed" window open so collision
	-- impulses on the hitch constraint are ignored by the engine callback.
	pcall(function() towing:constraintChanged() end)
	pcall(function() trailer:constraintChanged() end)
end

local function isTooTilted(vehicle)
	if vehicle == nil then
		return false
	end
	local ok, dot = pcall(function() return vehicle:getUpVectorDot() end)
	if not ok or type(dot) ~= "number" then
		return false
	end
	return dot < STABILIZE_UP_DOT_MIN
end

-- Returns the horizontal and vertical separation between the towing vehicle's
-- hitch point and the trailer's tow point, or nil if the points cannot be
-- resolved (e.g. pair no longer hitched or attachments missing).
local function wrapAngleDeg(angle)
	while angle > 180 do
		angle = angle - 360
	end
	while angle < -180 do
		angle = angle + 360
	end
	return angle
end

-- The fold angle (0..180 degrees) between the towing vehicle's heading and
-- the trailer's heading, or nil if it cannot be read.
local function getFoldAngleDeg(towing, trailer)
	if towing == nil or trailer == nil then
		return nil
	end
	local okA, tz = pcall(function() return towing:getAngleZ() end)
	if not okA or type(tz) ~= "number" then
		return nil
	end
	local okB, az = pcall(function() return trailer:getAngleZ() end)
	if not okB or type(az) ~= "number" then
		return nil
	end
	return math.abs(wrapAngleDeg(az - tz))
end

-- Safety nanny: while the pair is folded deeply (jackknifing), reduce the
-- towing vehicle's steering input toward straight. This stops the fold from
-- deepening into a body overlap/fling, without touching the physics bodies
-- or the constraint, so it cannot lock the rig up. Once the fold is shallow
-- again (usually after backing up straight), steering returns to normal.
local function steeringNanny(towing, trailer)
	if towing == nil or trailer == nil then
		return
	end
	if not isActivePair(towing, trailer) then
		return
	end
	if not isSimulatedLocally(towing) or not isSimulatedLocally(trailer) then
		return
	end
	local fold = getFoldAngleDeg(towing, trailer)
	if fold == nil or fold < STEER_FOLD_LIMIT then
		return
	end
	local ok, current = pcall(function() return towing:getCurrentSteering() end)
	if not ok or type(current) ~= "number" then
		return
	end
	pcall(function() towing:setCurrentSteering(current * STEER_KEEP_FRACTION) end)
end

local function getHitchSeparation(towing, trailer)
	local towAttachment = towing:getTowAttachmentSelf()
	local trailerAttachment = trailer:getTowAttachmentSelf()
	if towAttachment == nil or trailerAttachment == nil then
		return nil
	end
	local towPos = Vector3f.new()
	local trailerPos = Vector3f.new()
	local ok = pcall(function()
		towing:getTowingWorldPos(towAttachment, towPos)
		trailer:getTowedByWorldPos(trailerAttachment, trailerPos)
	end)
	if not ok or towPos == nil or trailerPos == nil then
		return nil
	end
	local dx = towPos:x() - trailerPos:x()
	local dy = towPos:y() - trailerPos:y()
	local dz = towPos:z() - trailerPos:z()
	return math.sqrt(dx * dx + dy * dy), math.abs(dz)
end

local function stabilizePair(towing, trailer, now)
	if towing == nil or trailer == nil then
		return
	end
	if not isSimulatedLocally(towing) or not isSimulatedLocally(trailer) then
		return
	end
	if not isActivePair(towing, trailer) then
		return
	end
	-- Never yank a flipped/tipped trailer back: that is the vanilla
	-- "trailer tipped over" detach scenario and snapping would shove the
	-- trailer into whatever it fell onto.
	if isTooTilted(towing) or isTooTilted(trailer) then
		return
	end
	local horizontal, vertical = getHitchSeparation(towing, trailer)
	if horizontal == nil then
		return
	end
	if horizontal < STABILIZE_HORIZONTAL_M and vertical < STABILIZE_VERTICAL_M then
		return
	end
	if now - TrailerStayAttached_B4220.lastStabilizeMs < STABILIZE_COOLDOWN_MS then
		return
	end
	TrailerStayAttached_B4220.lastStabilizeMs = now
	-- The vanilla attach action marks the 2 seconds right after hitching as a
	-- "soft" period (constraint ERP 0.02) so the trailer settles gently.
	-- positionTrailer() alone rebuilds a fully stiff constraint, which yanks
	-- both the trailer AND the towing vehicle. Open the soft window first:
	-- the game restores the normal ERP (0.2) by itself after ~2 seconds.
	pcall(function() towing:beginAttachingTrailer() end)
	-- Vanilla API: place the trailer back onto the towing vehicle's hitch
	-- point and rebuild the point constraint between the two.
	pcall(function() towing:positionTrailer(trailer) end)
end

-- Track connected pairs so we know when one of them detaches while driving.
local function rememberPair(towing, trailer, now)
	if not isSimulatedLocally(towing) or not isSimulatedLocally(trailer) then
		return
	end
	local key = tostring(towing:getId()) .. "|" .. tostring(trailer:getId())
	local entry = TrailerStayAttached_B4220.knownPairs[key]
	if entry == nil then
		entry = {
			towing = towing,
			trailer = trailer,
			attachmentA = towing:getTowAttachmentSelf(),
			attachmentB = trailer:getTowAttachmentSelf(),
			lastSeenMs = now,
			lastActiveMs = now,
			wasMoving = false,
			tries = 0,
		}
		TrailerStayAttached_B4220.knownPairs[key] = entry
	else
		entry.towing = towing
		entry.trailer = trailer
		entry.lastSeenMs = now
		entry.tries = 0
	end
	if isActivePair(towing, trailer) then
		entry.lastActiveMs = now
		if isMoving(towing) or isMoving(trailer) then
			entry.wasMoving = true
		end
	end
end

local function reconnectDetachedPairs(connectedKeys, now)
	local pairsTable = TrailerStayAttached_B4220.knownPairs
	for key, entry in pairs(pairsTable) do
		if connectedKeys[key] then
			-- still hitched; leave as is
		else
			local age = now - entry.lastActiveMs
			if entry.wasMoving and entry.tries < RECONNECT_MAX_TRIES
				and age >= 0 and age <= RECONNECT_WINDOW_MS then
				local towing = entry.towing
				local trailer = entry.trailer
				local driver = nil
				if towing ~= nil then
					local ok, drv = pcall(function() return towing:getDriver() end)
					if ok then
						driver = drv
					end
				end
				local okLocal = false
				if driver ~= nil then
					local okCall, isLocal = pcall(function() return driver:isLocalPlayer() end)
					okLocal = okCall and isLocal == true
				end
				-- The driver is present (so this is not a manual detach) and
				-- is a local player, and neither vehicle is tipped over.
				if okLocal
					and isSimulatedLocally(towing)
					and isSimulatedLocally(trailer)
					and not isTooTilted(towing)
					and not isTooTilted(trailer) then
					-- Only re-hitch once the rig is (nearly) straight again:
					-- re-hitching a folded trailer bakes the fold into the
					-- constraint and makes the next jackknife worse.
					local fold = getFoldAngleDeg(towing, trailer)
					if fold == nil or fold < REHITCH_MAX_FOLD then
						entry.tries = entry.tries + 1
						local args = {
							vehicleA = towing:getId(),
							vehicleB = trailer:getId(),
							attachmentA = entry.attachmentA,
							attachmentB = entry.attachmentB,
						}
						-- Same authoritative command the vanilla hitch action sends.
						pcall(function() sendClientCommand(driver, "vehicle", "attachTrailer", args) end)
					end
				end
			end
			if now - (entry.lastSeenMs or 0) > FORGET_PAIRS_MS then
				pairsTable[key] = nil
			end
		end
	end
end

local function onTick()
	local now = nowMs()
	local refreshDue = false
	if now - TrailerStayAttached_B4220.lastRefreshMs >= REFRESH_INTERVAL_MS then
		TrailerStayAttached_B4220.lastRefreshMs = now
		refreshDue = true
	end

	local cell = getCell()
	if cell == nil then
		return
	end
	local vehicles = cell:getVehicles()
	if vehicles == nil then
		return
	end
	-- Build 42 returns a java.util.Set, which has no get(i) method. Convert
	-- it to a Lua array (the game turns toArray() into a plain Lua table).
	local vehicleArray = vehicles:toArray()
	if vehicleArray == nil then
		return
	end

	local connectedKeys = {}
	local function processPair(towing, trailer)
		local key = tostring(towing:getId()) .. "|" .. tostring(trailer:getId())
		if not connectedKeys[key] then
			connectedKeys[key] = true
			if refreshDue then
				refreshPair(towing, trailer)
			end
			stabilizePair(towing, trailer, now)
			steeringNanny(towing, trailer)
			rememberPair(towing, trailer, now)
		end
	end

	for i = 1, #vehicleArray do
		local vehicle = vehicleArray[i]
		if vehicle ~= nil then
			local trailer = vehicle:getVehicleTowedBy()
			if trailer ~= nil then
				processPair(vehicle, trailer)
			end
			local towing = vehicle:getVehicleTowing()
			if towing ~= nil then
				processPair(towing, vehicle)
			end
		end
	end

	reconnectDetachedPairs(connectedKeys, now)
end

Events.OnTick.Add(onTick)

print("[" .. MOD_NAME .. "] v" .. MOD_VERSION .. " loaded (Build 42.20 trailer detach + anti-fling + auto re-hitch fix)")

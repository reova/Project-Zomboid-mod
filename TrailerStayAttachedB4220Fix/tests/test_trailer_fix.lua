-- Tests for the Trailer Stay Attached - Build 42.20 Fix client script.
-- Run from the workspace root with a Lua interpreter that has the game's
-- global API mocked below.

local PATCH_PATH = "Contents/mods/TrailerStayAttachedB4220Fix/42/media/lua/client/TrailerStayAttached_B4220_Fix.lua"

-- ---------------------------------------------------------------- mocks
local clientMode = false
local nowMs = 100000
local tickHandler = nil
local vehicleList = {}
local failures = 0
local sentCommands = {}

Vector3f = {
	new = function()
		return {
			_x = 0,
			_y = 0,
			_z = 0,
			x = function(self)
				return self._x
			end,
			y = function(self)
				return self._y
			end,
			z = function(self)
				return self._z
			end,
		}
	end,
}

-- The standalone runner's MathLib lacks max/min; the game provides them.
if math.max == nil then
	function math.max(a, b)
		if a > b then
			return a
		end
		return b
	end
end
if math.min == nil then
	function math.min(a, b)
		if a < b then
			return a
		end
		return b
	end
end

Events = {
	OnTick = {
		Add = function(callback)
			tickHandler = callback
		end,
	},
}

local function resetModuleState()
	TrailerStayAttached_B4220.lastRefreshMs = 0
	TrailerStayAttached_B4220.lastStabilizeMs = 0
	TrailerStayAttached_B4220.knownPairs = {}
	sentCommands = {}
end

function isClient()
	return clientMode
end

function getTimestamp()
	return nowMs
end

function getTimestampMs()
	return nowMs
end

function sendClientCommand(player, commandType, command, args)
	table.insert(sentCommands, {
		player = player,
		commandType = commandType,
		command = command,
		args = args,
	})
	return nil
end

function getCell()
	return {
		getVehicles = function()
			return {
				list = vehicleList,
				toArray = function(self)
					return self.list
				end,
			}
		end,
	}
end

local function check(condition, message)
	if condition then
		print("ok   - " .. message)
	else
		failures = failures + 1
		print("FAIL - " .. message)
	end
end

local function asPlayer(driver)
	if type(driver) == "string" then
		return {
			name = driver,
			isLocalPlayer = function()
				return true
			end,
		}
	end
	return driver
end

local function makeVehicle(name, driver, speed, localSim, towing, towedBy)
	return {
		id = name,
		name = name,
		driver = asPlayer(driver),
		speed = speed,
		localSim = localSim,
		towing = towing,
		towedBy = towedBy,
		attachment = "trailer",
		hitchPos = { x = 0, y = 0, z = 0 },
		towPoint = { x = 0, y = 0, z = 0 },
		upDot = 1.0,
		changedCalls = 0,
		positionTrailerCalls = 0,
		beginAttachingTrailerCalls = 0,
		overlapWith = {},
		angleX = 0,
		angleY = 0,
		angleZ = 0,
		setAnglesCalls = 0,
		currentSteering = 0.4,
		getId = function(self)
			return self.id
		end,
		getDriver = function(self)
			return self.driver
		end,
		getCurrentSpeedKmHour = function(self)
			return self.speed
		end,
		isLocalPhysicSim = function(self)
			return self.localSim
		end,
		getVehicleTowing = function(self)
			return self.towing
		end,
		getVehicleTowedBy = function(self)
			return self.towedBy
		end,
		constraintChanged = function(self)
			self.changedCalls = self.changedCalls + 1
		end,
		getTowAttachmentSelf = function(self)
			return self.attachment
		end,
		getTowingWorldPos = function(self, att, vec)
			vec._x = self.hitchPos.x
			vec._y = self.hitchPos.y
			vec._z = self.hitchPos.z
			return vec
		end,
		getTowedByWorldPos = function(self, att, vec)
			vec._x = self.towPoint.x
			vec._y = self.towPoint.y
			vec._z = self.towPoint.z
			return vec
		end,
		getUpVectorDot = function(self)
			return self.upDot
		end,
		positionTrailer = function(self, trailer)
			self.positionTrailerCalls = self.positionTrailerCalls + 1
			self.lastPositionedTrailer = trailer
			return nil
		end,
		beginAttachingTrailer = function(self)
			self.beginAttachingTrailerCalls = self.beginAttachingTrailerCalls + 1
			return nil
		end,
		stopAttachingTrailer = function(self)
			return nil
		end,
		testCollisionWithVehicle = function(self, other)
			return self.overlapWith[other.name] == true
		end,
		getAngleX = function(self)
			return self.angleX
		end,
		getAngleY = function(self)
			return self.angleY
		end,
		getAngleZ = function(self)
			return self.angleZ
		end,
		setAngles = function(self, x, y, z)
			self.angleX = x
			self.angleY = y
			self.angleZ = z
			self.setAnglesCalls = self.setAnglesCalls + 1
			return nil
		end,
		getCurrentSteering = function(self)
			return self.currentSteering
		end,
		setCurrentSteering = function(self, value)
			self.currentSteering = value
			return nil
		end,
	}
end

local function resetVehicles()
	vehicleList = {}
end

local function runTick()
	tickHandler()
end

-- ------------------------------------------------------------- load patch
dofile(PATCH_PATH)
check(tickHandler ~= nil, "OnTick handler registered")
check(Vector3f.new() ~= nil, "Vector3f mock usable")

-- ------------------------------------------- attached pair, driver present
resetVehicles()
local car = makeVehicle("car", "player", 40, true, nil, nil)
local trailer = makeVehicle("trailer", nil, 40, true, car, nil)
car.towedBy = trailer
trailer.towing = car
vehicleList = { car, trailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(car.changedCalls == 1, "towing vehicle refreshed once per tick")
check(trailer.changedCalls == 1, "trailer refreshed once per tick")
check(car.positionTrailerCalls == 0, "no stabilization while hitch points are aligned")

-- throttle: a tick inside the interval does not refresh again
nowMs = nowMs + 100
runTick()
check(car.changedCalls == 1 and trailer.changedCalls == 1, "refresh is throttled to the interval")
check(car.positionTrailerCalls == 0, "no stabilization on throttled ticks")

-- next interval refreshes again (both directions of the pair are deduped by
-- the refresh itself being idempotent; each side may touch the pair once)
nowMs = nowMs + 200
runTick()
check(car.changedCalls == 2, "refresh continues while pair is active")
check(trailer.changedCalls == 2, "trailer refresh continues while pair is active")

-- --------------------------------------- parked pair with no driver stops
resetVehicles()
local parkedCar = makeVehicle("parkedCar", nil, 0, true, nil, nil)
local parkedTrailer = makeVehicle("parkedTrailer", nil, 0, true, parkedCar, nil)
parkedCar.towedBy = parkedTrailer
vehicleList = { parkedCar, parkedTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(parkedCar.changedCalls == 0, "parked pair is not refreshed")
check(parkedTrailer.changedCalls == 0, "parked trailer is not refreshed")
check(parkedCar.positionTrailerCalls == 0, "parked pair is not stabilized")

-- ----------------------------------------------------- manual detach stops
resetVehicles()
local car2 = makeVehicle("car2", "player", 30, true, nil, nil)
local trailer2 = makeVehicle("trailer2", nil, 30, true, nil, nil)
car2.towedBy = nil
trailer2.towing = nil
trailer2.towedBy = nil -- detached state: no towing references remain
vehicleList = { car2, trailer2 }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(car2.changedCalls == 0, "detached pair is not refreshed")
check(trailer2.changedCalls == 0, "detached trailer is not refreshed")
check(car2.positionTrailerCalls == 0, "detached pair is not stabilized")

-- ------------------------------------------------ multiplayer local-sim gate
resetVehicles()
clientMode = true
local remoteCar = makeVehicle("remoteCar", "otherPlayer", 50, false, nil, nil)
local remoteTrailer = makeVehicle("remoteTrailer", nil, 50, false, remoteCar, nil)
remoteCar.towedBy = remoteTrailer
vehicleList = { remoteCar, remoteTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(remoteCar.changedCalls == 0, "non-local-sim pair is not refreshed in multiplayer")
check(remoteCar.positionTrailerCalls == 0, "non-local-sim pair is not stabilized in multiplayer")

local localCar = makeVehicle("localCar", "player", 50, true, nil, nil)
local localTrailer = makeVehicle("localTrailer", nil, 50, true, localCar, nil)
localCar.towedBy = localTrailer
vehicleList = { localCar, localTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(localCar.changedCalls == 1, "local-sim pair is refreshed in multiplayer")
check(localCar.positionTrailerCalls == 0, "local-sim pair not stabilized while aligned")

clientMode = false

-- ------------------------------------------------------- missing world data
local originalCell = getCell
local function nilCell()
	return nil
end
getCell = nilCell
resetModuleState()
nowMs = nowMs + 250
runTick() -- must not throw
check(true, "tick tolerates a missing cell")
getCell = originalCell

-- ------------------------------------------------- trailer thrown sideways
resetVehicles()
local flingCar = makeVehicle("flingCar", "player", 40, true, nil, nil)
local flingTrailer = makeVehicle("flingTrailer", nil, 40, true, flingCar, nil)
flingCar.towedBy = flingTrailer
flingTrailer.towing = flingCar
-- the trailer has been launched 8 tiles away from the hitch
flingCar.hitchPos = { x = 100, y = 100, z = 0 }
flingTrailer.towPoint = { x = 108, y = 100, z = 0 }
vehicleList = { flingCar, flingTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(flingCar.positionTrailerCalls == 1, "thrown-away trailer is snapped back onto the hitch")
check(flingCar.beginAttachingTrailerCalls == 1, "snap-back opens the vanilla soft-constraint window")

-- cooldown: still separated, but the snap is throttled
nowMs = nowMs + 100
runTick()
check(flingCar.positionTrailerCalls == 1, "snap-back is throttled by the cooldown")

-- after the cooldown expires, a still-separated trailer is snapped again
nowMs = nowMs + 300
runTick()
check(flingCar.positionTrailerCalls == 2, "persistent separation snaps again after cooldown")

-- --------------------------------------------- trailer launched straight up
resetVehicles()
local upCar = makeVehicle("upCar", "player", 40, true, nil, nil)
local upTrailer = makeVehicle("upTrailer", nil, 40, true, upCar, nil)
upCar.towedBy = upTrailer
upTrailer.towing = upCar
upCar.hitchPos = { x = 200, y = 200, z = 0 }
upTrailer.towPoint = { x = 200, y = 200, z = 12 }
vehicleList = { upCar, upTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(upCar.positionTrailerCalls == 1, "vertically launched trailer is snapped back onto the hitch")
check(upCar.beginAttachingTrailerCalls == 1, "vertical snap-back also opens the soft-constraint window")

-- -------------------------------------------- tipped trailer is not snapped
resetVehicles()
local tipCar = makeVehicle("tipCar", "player", 40, true, nil, nil)
local tipTrailer = makeVehicle("tipTrailer", nil, 40, true, tipCar, nil)
tipCar.towedBy = tipTrailer
tipTrailer.towing = tipCar
tipCar.hitchPos = { x = 300, y = 300, z = 0 }
tipTrailer.towPoint = { x = 320, y = 300, z = 0 }
tipTrailer.upDot = 0.4 -- trailer rolled onto its side
vehicleList = { tipCar, tipTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(tipCar.positionTrailerCalls == 0, "tipped-over trailer is not snapped back (vanilla safeguard kept)")

-- ----------------------------------- normal off-road bounce stays below bar
resetVehicles()
local bumpCar = makeVehicle("bumpCar", "player", 40, true, nil, nil)
local bumpTrailer = makeVehicle("bumpTrailer", nil, 40, true, bumpCar, nil)
bumpCar.towedBy = bumpTrailer
bumpTrailer.towing = bumpCar
bumpCar.hitchPos = { x = 400, y = 400, z = 0 }
bumpTrailer.towPoint = { x = 400.5, y = 399.8, z = 0.9 }
vehicleList = { bumpCar, bumpTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(bumpCar.positionTrailerCalls == 0, "small off-road bounce is not treated as a fling")

-- ------------------------------------------------- collision detach re-hitch
resetVehicles()
local crashCar = makeVehicle("crashCar", "player", 40, true, nil, nil)
local crashTrailer = makeVehicle("crashTrailer", nil, 40, true, crashCar, nil)
crashCar.towedBy = crashTrailer
crashTrailer.towing = crashCar
vehicleList = { crashCar, crashTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick() -- the pair is remembered as active and moving
check(#sentCommands == 0, "connected pair sends no re-hitch command")

-- the collision detaches the trailer (vanilla breaks the constraint)
crashCar.towedBy = nil
crashTrailer.towing = nil
crashTrailer.towedBy = nil
nowMs = nowMs + 100
runTick()
check(#sentCommands == 1, "detached active pair is re-hitched via server command")
check(sentCommands[1].commandType == "vehicle" and sentCommands[1].command == "attachTrailer",
	"re-hitch uses the vanilla attachTrailer command")
check(sentCommands[1].args.vehicleA == "crashCar" and sentCommands[1].args.vehicleB == "crashTrailer",
	"re-hitch targets the remembered towing/trailer ids")
check(sentCommands[1].args.attachmentA == "trailer" and sentCommands[1].args.attachmentB == "trailer",
	"re-hitch keeps the remembered attachment names")

-- re-hitch attempts are capped so the server is not spammed
for _ = 1, 6 do
	nowMs = nowMs + 100
	runTick()
end
check(#sentCommands == 3, "re-hitch attempts are capped")

-- ------------------------------------------------ manual detach is respected
resetVehicles()
local manCar = makeVehicle("manCar", "player", 40, true, nil, nil)
local manTrailer = makeVehicle("manTrailer", nil, 40, true, manCar, nil)
manCar.towedBy = manTrailer
manTrailer.towing = manCar
vehicleList = { manCar, manTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick() -- remembered while driven

-- the player got out and unhitched from the radial menu
manCar.driver = nil
manCar.speed = 0
manCar.towedBy = nil
manTrailer.towing = nil
manTrailer.towedBy = nil
nowMs = nowMs + 100
runTick()
check(#sentCommands == 0, "manual detach (no driver) is not re-hitched")

-- ------------------------------------------- genuinely tipped trailer stays off
resetVehicles()
local rollCar = makeVehicle("rollCar", "player", 40, true, nil, nil)
local rollTrailer = makeVehicle("rollTrailer", nil, 40, true, rollCar, nil)
rollCar.towedBy = rollTrailer
rollTrailer.towing = rollCar
rollTrailer.upDot = 0.4
vehicleList = { rollCar, rollTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()

rollCar.towedBy = nil
rollTrailer.towing = nil
rollTrailer.towedBy = nil
nowMs = nowMs + 100
runTick()
check(#sentCommands == 0, "tipped-over trailer is not re-hitched (vanilla safeguard kept)")

-- -------------------------------------------- never-moved pair is not re-hitched
resetVehicles()
local idleCar = makeVehicle("idleCar", "player", 0, true, nil, nil)
local idleTrailer = makeVehicle("idleTrailer", nil, 0, true, idleCar, nil)
idleCar.towedBy = idleTrailer
idleTrailer.towing = idleCar
vehicleList = { idleCar, idleTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()

idleCar.towedBy = nil
idleTrailer.towing = nil
idleTrailer.towedBy = nil
nowMs = nowMs + 100
runTick()
check(#sentCommands == 0, "pair that never moved is not re-hitched")

-- --------------------------------- anti-fling snaps flung trailers even folded
resetVehicles()
local foldCar = makeVehicle("foldCar", "player", 40, true, nil, nil)
local foldTrailer = makeVehicle("foldTrailer", nil, 40, true, foldCar, nil)
foldCar.towedBy = foldTrailer
foldTrailer.towing = foldCar
foldCar.hitchPos = { x = 100, y = 100, z = 0 }
foldTrailer.towPoint = { x = 107, y = 100, z = 0 } -- flung 7m from the hitch
foldTrailer.angleZ = 70 -- ...even while deeply folded (jackknifing)
vehicleList = { foldCar, foldTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(foldCar.positionTrailerCalls == 1, "flung trailer is snapped back even while folded")

-- ----------------------------------------------- steering nanny limits folds
resetVehicles()
local nannyCar = makeVehicle("nannyCar", "player", 40, true, nil, nil)
local nannyTrailer = makeVehicle("nannyTrailer", nil, 40, true, nannyCar, nil)
nannyCar.towedBy = nannyTrailer
nannyTrailer.towing = nannyCar
nannyTrailer.angleZ = 60 -- deeply folded while backing up
nannyCar.currentSteering = 0.4
vehicleList = { nannyCar, nannyTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(nannyCar.currentSteering == 0.2, "steering input is halved while deeply folded")

-- once the rig straightens, steering is left alone
nannyTrailer.angleZ = 10
nowMs = nowMs + 100
runTick()
check(nannyCar.currentSteering == 0.2, "steering is not touched once the fold is shallow")

-- parked pair: steering is not reduced
resetVehicles()
local parkNannyCar = makeVehicle("parkNannyCar", nil, 0, true, nil, nil)
local parkNannyTrailer = makeVehicle("parkNannyTrailer", nil, 0, true, parkNannyCar, nil)
parkNannyCar.towedBy = parkNannyTrailer
parkNannyTrailer.towing = parkNannyCar
parkNannyTrailer.angleZ = 60
parkNannyCar.currentSteering = 0.4
vehicleList = { parkNannyCar, parkNannyTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick()
check(parkNannyCar.currentSteering == 0.4, "parked pair steering is not reduced")

-- ------------------------------------------- re-hitch waits for a straight rig
resetVehicles()
local rehitchCar = makeVehicle("rehitchCar", "player", 40, true, nil, nil)
local rehitchTrailer = makeVehicle("rehitchTrailer", nil, 40, true, rehitchCar, nil)
rehitchCar.towedBy = rehitchTrailer
rehitchTrailer.towing = rehitchCar
vehicleList = { rehitchCar, rehitchTrailer }

resetModuleState()
nowMs = nowMs + 250
runTick() -- remembered while driving

-- the trailer detaches while jackknifed (folded 60 degrees)
rehitchCar.towedBy = nil
rehitchTrailer.towing = nil
rehitchTrailer.towedBy = nil
rehitchTrailer.angleZ = 60
nowMs = nowMs + 100
runTick()
check(#sentCommands == 0, "detached folded trailer is not re-hitched yet")

-- the player straightens the rig and the trailer is re-hitched
rehitchTrailer.angleZ = 10
nowMs = nowMs + 100
runTick()
check(#sentCommands == 1, "detached trailer is re-hitched once the rig is straight")

if failures == 0 then
	print("PASS: Trailer Stay Attached Build 42.20 fix tests")
else
	print("FAIL: " .. failures .. " assertion(s) failed")
	os.exit(1)
end

local function event()
	local value = { handlers = {} }
	value.Add = function(handler)
		table.insert(value.handlers, handler)
	end
	value.Remove = function(handler)
		for index = #value.handlers, 1, -1 do
				if value.handlers[index] == handler then
					table.remove(value.handlers, index)
				end
			end
	end
	return value
end

Events = {
	OnKeyPressed = event(),
	OnGameStart = event(),
	OnTick = event(),
}

function require(_)
end

ISButton = {
	new = function(self, x, y, width, height, title, target, onclick)
		local button = {
			x = x,
			y = y,
			width = width,
			height = height,
			title = title,
			target = target,
			onclick = onclick,
			initialise = function() end,
			instantiate = function(value)
				value.javaObject = value
			end,
		}
		return button
	end,
}
SpeedControlsHandler = {
	onKeyPressed = function() end,
	previousSpeed = 1,
}
ISTimedActionQueue = {}

local gameSpeed = 1
local multiplier = 1
local doingAction = false
local player = {}

function setGameSpeed(value)
	gameSpeed = value
	-- Matches SpeedControls:SetCurrentGameSpeed resetting the multiplier.
	multiplier = 1
end

function getGameSpeed()
	return gameSpeed
end

local gameTime = {
	setMultiplier = function(self, value)
		multiplier = value
	end,
	getTrueMultiplier = function(self)
		return multiplier
	end,
}

function getGameTime()
	return gameTime
end

function getNumActivePlayers()
	return 1
end

function getSpecificPlayer(index)
	if index == 0 then
		return player
	end
	return nil
end

function ISTimedActionQueue.isPlayerDoingAction(candidate)
	return candidate == player and doingAction
end

function isClient()
	return false
end

MainScreen = {
	instance = {
		inGame = true,
		getIsVisible = function() return false end,
	},
}
Keyboard = { KEY_ESCAPE = 27 }
local keyBindings = {
	[101] = "Normal Speed",
	[102] = "Fast Forward x1",
	[103] = "Fast Forward x2",
	[104] = "Fast Forward x3",
}
local core = {
	isKey = function(self, name, key)
		return keyBindings[key] == name
	end,
}
function getCore()
	return core
end

local mockSpeedControls = nil
UIManager = {
	getSpeedControls = function()
		return mockSpeedControls
	end,
}

local function assertEqual(expected, actual, label)
	if expected ~= actual then
		error(label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
	end
end

local function reset(speed, trueMultiplier, active)
	gameSpeed = speed
	multiplier = trueMultiplier
	doingAction = active
end

dofile("Contents/mods/HighSpeedActionFix/common/media/lua/client/HighSpeedActionFix.lua")

-- No action: preserve vanilla immediate switching.
reset(1, 1, false)
HighSpeedActionFix.requestSpeed(3)
assertEqual(3, gameSpeed, "no-action speed")
assertEqual(20, multiplier, "no-action multiplier")

-- Active action: direct speed 3 request must spend a complete tick at speed 2.
reset(1, 1, true)
HighSpeedActionFix.requestSpeed(3)
assertEqual(2, gameSpeed, "transition starts at speed 2")
assertEqual(5, multiplier, "transition starts at multiplier 5")
HighSpeedActionFix.onTick()
assertEqual(2, gameSpeed, "first transition tick stays at speed 2")
HighSpeedActionFix.onTick()
assertEqual(3, gameSpeed, "second transition tick applies target")
assertEqual(20, multiplier, "second transition tick applies target multiplier")

-- Highest speed uses the same transition and reaches multiplier 40.
reset(0, 1, true)
HighSpeedActionFix.requestSpeed(4)
assertEqual(2, gameSpeed, "paused action transition starts at speed 2")
HighSpeedActionFix.onTick()
HighSpeedActionFix.onTick()
assertEqual(4, gameSpeed, "highest target speed")
assertEqual(40, multiplier, "highest target multiplier")

-- A vanilla danger slowdown during the transition must win permanently.
reset(1, 1, true)
HighSpeedActionFix.requestSpeed(3)
gameSpeed = 1
multiplier = 1
HighSpeedActionFix.onTick()
HighSpeedActionFix.onTick()
HighSpeedActionFix.onTick()
assertEqual(1, gameSpeed, "danger slowdown is preserved")
assertEqual(1, multiplier, "danger multiplier is preserved")

-- Already being at speed 2 is the user's safe path and remains immediate.
reset(2, 5, true)
HighSpeedActionFix.requestSpeed(3)
assertEqual(3, gameSpeed, "speed 2 to speed 3 stays immediate")
assertEqual(20, multiplier, "speed 2 to speed 3 multiplier")

-- A later normal-speed request cancels any pending transition.
reset(1, 1, true)
HighSpeedActionFix.requestSpeed(4)
HighSpeedActionFix.requestSpeed(1)
HighSpeedActionFix.onTick()
HighSpeedActionFix.onTick()
assertEqual(1, gameSpeed, "manual normal-speed request cancels pending target")

-- The replacement keyboard handler routes the high-speed binding through the fix.
reset(1, 1, true)
HighSpeedActionFix.onKeyPressed(103)
assertEqual(2, gameSpeed, "keyboard high-speed request starts transition")
HighSpeedActionFix.onTick()
HighSpeedActionFix.onTick()
assertEqual(3, gameSpeed, "keyboard high-speed request reaches target")

assertEqual(1, #Events.OnKeyPressed.handlers, "one replacement key handler")
assertEqual(1, #Events.OnGameStart.handlers, "one game-start handler")
assertEqual(1, #Events.OnTick.handlers, "one tick handler")

-- The final two vanilla controls receive invisible high-speed click overlays.
local sourceControls = {}
for index = 1, 5 do
	sourceControls[index] = {
		getX = function() return index * 10 end,
		getY = function() return 0 end,
		getWidth = function() return 8 end,
		getHeight = function() return 12 end,
	}
end
local addedChildren = {}
mockSpeedControls = {
	getControls = function()
		return {
			size = function() return #sourceControls end,
			get = function(_, index) return sourceControls[index + 1] end,
		}
	end,
	AddChild = function(_, child)
		table.insert(addedChildren, child)
	end,
}
HighSpeedActionFix.onGameStart()
assertEqual(2, #addedChildren, "two mouse overlays")
assertEqual(3, addedChildren[1].targetSpeed, "speed-3 mouse overlay")
assertEqual(4, addedChildren[2].targetSpeed, "speed-4 mouse overlay")
assertEqual(40, addedChildren[1].x, "speed-3 overlay position")
assertEqual(50, addedChildren[2].x, "speed-4 overlay position")

print("HighSpeedActionFix behavior tests passed")

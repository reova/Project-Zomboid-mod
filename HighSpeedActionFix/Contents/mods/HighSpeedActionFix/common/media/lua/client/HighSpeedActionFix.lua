--[[
	High-Speed Action Fix (Build 42.20+)

	Vanilla walk-to timed actions are valid only while getGameSpeed() <= 2.
	Selecting speed 3 or 4 directly while a walk-to action still leads a work
	queue invalidates that action, and the vanilla stop path resets the queue.

	This Mod reproduces the safe player workaround automatically: when a timed
	action is active and a high speed is requested directly from speed 0/1, it
	uses speed 2 for one complete update frame before applying the requested
	high speed. It does not change any timed action or pathfinding validity rule.
]]

require "ISUI/ISButton"
require "ISUI/SpeedControlsHandler"
require "TimedActions/ISTimedActionQueue"

-- Clean up handlers if this file is reloaded by the Lua debugger.
if HighSpeedActionFix then
	if HighSpeedActionFix.onKeyPressed then
		Events.OnKeyPressed.Remove(HighSpeedActionFix.onKeyPressed)
	end
	if HighSpeedActionFix.onTick then
		Events.OnTick.Remove(HighSpeedActionFix.onTick)
	end
	if HighSpeedActionFix.onGameStart then
		Events.OnGameStart.Remove(HighSpeedActionFix.onGameStart)
	end
end

HighSpeedActionFix = {}

local SPEED_MULTIPLIERS = {
	[1] = 1,
	[2] = 5,
	[3] = 20,
	[4] = 40,
}

local pendingSpeed = nil
local transitionTicks = 0
local overlayButtons = {}
local overlayParent = nil


local function cancelPendingSpeed()
	pendingSpeed = nil
	transitionTicks = 0
end


local function setSpeed(speed)
	setGameSpeed(speed)
	local multiplier = SPEED_MULTIPLIERS[speed]
	if multiplier then
		getGameTime():setMultiplier(multiplier)
	end
end


local function isAnyPlayerDoingAction()
	if not getNumActivePlayers or not getSpecificPlayer then
		return false
	end

	for playerIndex = 0, getNumActivePlayers() - 1 do
		local player = getSpecificPlayer(playerIndex)
		if player and ISTimedActionQueue.isPlayerDoingAction(player) then
			return true
		end
	end
	return false
end


function HighSpeedActionFix.requestSpeed(targetSpeed)
	cancelPendingSpeed()

	local currentSpeed = getGameSpeed()
	if targetSpeed >= 3 and currentSpeed <= 1 and isAnyPlayerDoingAction() then
		-- Two OnTick callbacks guarantee at least one complete game update stays
		-- at speed 2 regardless of whether OnTick runs before or after actions.
		setSpeed(2)
		pendingSpeed = targetSpeed
		transitionTicks = 2
		return
	end

	setSpeed(targetSpeed)
end


function HighSpeedActionFix.onKeyPressed(key)
	if isClient() then
		return
	end

	if not MainScreen.instance or not MainScreen.instance.inGame or MainScreen.instance:getIsVisible() then
		return
	end

	if getCore():isKey("Pause", key) then
		cancelPendingSpeed()
		if not MainScreen.instance.inGame or MainScreen.instance:getIsVisible() then
			-- Default Pause can share the Main Menu key.
		elseif key == Keyboard.KEY_ESCAPE and getCell() and getCell():getDrag(0) then
			-- ToggleEscapeMenu clears the drag object.
		elseif getGameSpeed() > 0 then
			SpeedControlsHandler.previousSpeed = getGameTime():getTrueMultiplier()
			setGameSpeed(0)
		else
			setGameSpeed(1)
			getGameTime():setMultiplier(SpeedControlsHandler.previousSpeed or 1)
			SpeedControlsHandler.previousSpeed = nil
		end
	elseif getCore():isKey("Normal Speed", key) then
		HighSpeedActionFix.requestSpeed(1)
	elseif getCore():isKey("Fast Forward x1", key) then
		HighSpeedActionFix.requestSpeed(2)
	elseif getCore():isKey("Fast Forward x2", key) then
		HighSpeedActionFix.requestSpeed(3)
	elseif getCore():isKey("Fast Forward x3", key) then
		HighSpeedActionFix.requestSpeed(4)
	elseif getCore():isKey("Step Forward", key) then
		cancelPendingSpeed()
		stepForward()
		getGameTime():setMultiplier(1)
	end
end


function HighSpeedActionFix.onSpeedButtonClick(_, button)
	HighSpeedActionFix.requestSpeed(button.targetSpeed)
end


local function addSpeedButtonOverlay(speedControls, sourceButton, targetSpeed)
	local button = ISButton:new(
		sourceButton:getX(),
		sourceButton:getY(),
		sourceButton:getWidth(),
		sourceButton:getHeight(),
		"",
		HighSpeedActionFix,
		HighSpeedActionFix.onSpeedButtonClick
	)
	button.targetSpeed = targetSpeed
	button.displayBackground = false
	button.isBaseBackgroundVisible = false
	button.isHighlightedBackgroundVisible = false
	button.isBorderVisible = false
	button:initialise()
	button:instantiate()
	speedControls:AddChild(button.javaObject)
	table.insert(overlayButtons, button)
end


local function installMouseOverlays()
	if isClient() then
		return true
	end

	local speedControls = UIManager.getSpeedControls()
	if not speedControls then
		return false
	end
	if overlayParent == speedControls then
		return true
	end

	local controls = speedControls:getControls()
	local count = controls and controls:size() or 0
	if count < 5 then
		return false
	end

	-- Vanilla appends the speed-3 and speed-4 buttons as its final two
	-- children (also in debug mode, where Step Forward is inserted first).
	overlayButtons = {}
	overlayParent = speedControls
	addSpeedButtonOverlay(speedControls, controls:get(count - 2), 3)
	addSpeedButtonOverlay(speedControls, controls:get(count - 1), 4)
	return true
end


function HighSpeedActionFix.onGameStart()
	installMouseOverlays()
end


function HighSpeedActionFix.onTick()
	if not overlayParent then
		installMouseOverlays()
	end

	if not pendingSpeed then
		return
	end

	-- Respect every vanilla/player slowdown. If anything changes the
	-- intermediate speed or multiplier, never restore the pending high speed.
	if getGameSpeed() ~= 2 or getGameTime():getTrueMultiplier() ~= 5 then
		cancelPendingSpeed()
		return
	end

	transitionTicks = transitionTicks - 1
	if transitionTicks > 0 then
		return
	end

	local targetSpeed = pendingSpeed
	cancelPendingSpeed()
	setSpeed(targetSpeed)
end


-- Replace only the vanilla speed-key handler; all unrelated key handlers stay.
Events.OnKeyPressed.Remove(SpeedControlsHandler.onKeyPressed)
Events.OnKeyPressed.Add(HighSpeedActionFix.onKeyPressed)
Events.OnGameStart.Add(HighSpeedActionFix.onGameStart)
Events.OnTick.Add(HighSpeedActionFix.onTick)

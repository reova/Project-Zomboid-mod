--[[
	Stable Corpse Driving - dashboard flash tuning (client)

	Vanilla flashes the whole dashboard whenever any vehicle part loses more
	than 10 condition between two checks. Driving through corpse piles
	damages wheels in small increments, so the dashboard constantly blinks
	while running over bodies.

	The vanilla damage checker is left untouched; this file only gates
	ISVehicleDashboard.damageFlick so the panel flashes for significant
	damage or a destroyed part, not for minor run-over wear.
]]

-- Condition a single part must lose between checks to flash the dashboard.
local FLASH_MIN_DAMAGE = 60


local function getVehicleCondition(vehicle)
	local parts = {}
	for index = 0, vehicle:getPartCount() do
		local part = vehicle:getPartByIndex(index)
		if part then
			parts[part] = part:getCondition()
		end
	end
	return parts
end


local function getWorstDamage(partsBefore, partsAfter)
	local worst = 0
	for part, oldCondition in pairs(partsBefore) do
		local newCondition = partsAfter[part]
		if newCondition ~= nil then
			local drop = oldCondition - newCondition
			if drop > worst then
				worst = drop
			end
		end
	end
	return worst
end


local function partWasDestroyed(partsBefore, partsAfter)
	for part, oldCondition in pairs(partsBefore) do
		if oldCondition > 0 and partsAfter[part] == 0 then
			return true
		end
	end
	return false
end


local origDamageFlick = ISVehicleDashboard.damageFlick
local lastVehicle = nil
local lastConditions = nil

function ISVehicleDashboard.damageFlick(character)
	if not character then
		return
	end

	local vehicle = character:getVehicle()
	if not vehicle then
		lastVehicle = nil
		lastConditions = nil
		origDamageFlick(character)
		return
	end

	if vehicle ~= lastVehicle then
		lastVehicle = vehicle
		lastConditions = getVehicleCondition(vehicle)
		return
	end

	if not lastConditions then
		lastConditions = getVehicleCondition(vehicle)
		return
	end

	local conditions = getVehicleCondition(vehicle)
	local worst = getWorstDamage(lastConditions, conditions)
	if worst >= FLASH_MIN_DAMAGE or partWasDestroyed(lastConditions, conditions) then
		origDamageFlick(character)
	end
	lastConditions = conditions
end

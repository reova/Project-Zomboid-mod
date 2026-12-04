--[[
	AutoPipeRoom 自动接管 (Build 42.20+)

	问题：
		原版/模组房屋自带的水管设备（贴图带 waterPiped 标志）只有在其格子属于
		地图房间（getRoom() ~= nil）且没有被标记为 canBeWaterPiped 时，才能接到
		市政水管。玩家在房屋内自建房间后放置的水槽/马桶/淋浴等，默认会被标上
		canBeWaterPiped = true，于是新房间的用水设备无水可用。

	做法：
		1. 设备放在原房屋房间内（或离原房屋房间 extendRadius 格内的自建区域）时：
		   - 市政水未断：清掉 canBeWaterPiped，让游戏按“原房屋水管”提供无限水；
		   - 停水后：恢复 canBeWaterPiped，玩家可以像原版一样用扳手接管上方雨水桶。
		2. 自建扩建房间（格子没有地图房间）里的设备没有 roomId，无法走原版无限水
		   判定，改为在有水箱的设备（水槽/马桶/浴缸/洗衣机等）上每分钟把水箱补满，
		   模拟接通了水管；淋浴等没有水箱的设备仍需要雨水桶。
		3. 纯玩家自建、附近没有原房屋的设施不处理，保持原版行为。

	所有判定都尽量复刻原版逻辑（isWaterInfinite / ISWorldObjectContextMenuLogic）。
]]

AutoPipeRoom = {}
AutoPipeRoom.version = "1.0.0"

-- 配置区 ---------------------------------------------------------------------
AutoPipeRoom.extendRadius = 3    -- 距原房屋房间 N 格内的自建区域也视为“连着原水管”
AutoPipeRoom.scanRadius = 24     -- 定期扫描玩家周围多少格（用于接管安装 mod 前的旧设备）
AutoPipeRoom.scanEveryMinutes = 2
-- -----------------------------------------------------------------------------

AutoPipeRoom.tracked = {}        -- 正在维护的设备: IsoObject -> true
AutoPipeRoom.scannedCells = {}   -- 已扫描过的 8x8 区域 key
AutoPipeRoom.minuteCounter = 0

-- 市政水是否还在供应（与原版 isWaterInfinite 相同公式）
local function isCityWaterOn()
	local day = getGameTime():getWorldAgeHours() / 24.0
	local apo = getSandboxOptions():getTimeSinceApo()
	local shut = getSandboxOptions():getWaterShutModifier()
	return day + (apo - 1) * 30.0 < shut
end

-- 是否为水管设备（贴图带 waterPiped：水槽/马桶/淋浴/浴缸/洗衣机等）
local function isPipedFixture(obj)
	if not obj or not obj:getSprite() then
		return false
	end
	local props = obj:getSprite():getProperties()
	return props ~= nil and props:has(IsoFlagType.waterPiped)
end

-- 无水源区域（原版 isWaterInfinite 也会拒绝这类格子）
local function isNoWaterSquare(sq)
	-- 注意：本游戏版本的 Kahlua 对单参数 pcall 有空指针 bug，必须带一个哑参数
	local ok, noWater = pcall(function() return sq:isNoWater() end, 0)
	return ok and noWater == true
end

-- 在 (x,y,z) 周围 radius 格内查找属于地图房间（原房屋）的格子
local function findOriginalRoomSquare(x, y, z, radius)
	for r = 0, radius do
		for dx = -r, r do
			for dy = -r, r do
				if r == 0 or math.abs(dx) == r or math.abs(dy) == r then
					local sq = getCell():getGridSquare(x + dx, y + dy, z)
					if sq and sq:getRoom() ~= nil then
						return sq
					end
				end
			end
		end
	end
	return nil
end

-- 处理一个设备：让它像原房屋设备一样用水
local function processFixture(obj)
	if not isPipedFixture(obj) then
		return
	end
	if obj:getUsesExternalWaterSource() then
		return -- 已经接管到雨水桶等水源，保持不动
	end
	local sq = obj:getSquare()
	if not sq then
		return
	end
	if isNoWaterSquare(sq) then
		return
	end

	local roomSq = findOriginalRoomSquare(sq:getX(), sq:getY(), sq:getZ(), AutoPipeRoom.extendRadius)
	if not roomSq then
		return -- 不在原房屋（及紧邻自建区）内，保持原版行为
	end

	local md = obj:getModData()
	local waterOn = isCityWaterOn()
	local managed = false

	if waterOn then
		if sq:getRoom() ~= nil and md.canBeWaterPiped == true then
			md.canBeWaterPiped = false
			md.autoPipedState = "on"
			obj:transmitModData()
			managed = true
		end
		if sq:getRoom() == nil and md.autoPipedRefill ~= true then
			-- 扩建房间没有地图房间，走“补满水箱”模拟接通水管
			md.autoPipedRefill = true
			obj:transmitModData()
			managed = true
		end
	else
		-- 已停水：恢复手动接管（原版自建设备行为）
		if md.canBeWaterPiped == false and md.autoPipedState == "on" then
			md.canBeWaterPiped = true
			md.autoPipedState = "off"
			obj:transmitModData()
			managed = true
		end
	end

	if managed or md.autoPipedState ~= nil or md.autoPipedRefill == true then
		AutoPipeRoom.tracked[obj] = true
	end
end

-- 扩建房间设备：把水箱补满，模拟持续供水
local function refillFixture(obj)
	local cap = obj:getFluidCapacity()
	if cap <= 0 then
		return
	end
	local amt = obj:getFluidAmount()
	if amt < cap - 0.05 then
		obj:addFluid(FluidType.Water, cap - amt)
	end
end

-- 扫描玩家周围未处理过的 8x8 区域（PZ 的地块粒度）
local function scanCellsAroundPlayers()
	local players = IsoPlayer.getPlayers()
	if not players then
		return
	end
	local cellRadius = math.ceil(AutoPipeRoom.scanRadius / 8)
	for i = 0, players:size() - 1 do
		local player = players:get(i)
		if player and not player:isDead() then
			local px = player:getX()
			local py = player:getY()
			local pz = player:getZ()
			local cx = math.floor(px / 8)
			local cy = math.floor(py / 8)
			for dx = -cellRadius, cellRadius do
				for dy = -cellRadius, cellRadius do
					local cxp = cx + dx
					local cyp = cy + dy
					local key = cxp .. "_" .. cyp .. "_" .. pz
					if not AutoPipeRoom.scannedCells[key] then
						AutoPipeRoom.scannedCells[key] = true
						local originX = cxp * 8
						local originY = cyp * 8
						for sx = 0, 7 do
							for sy = 0, 7 do
								local sq = getCell():getGridSquare(originX + sx, originY + sy, pz)
								if sq then
									local objects = sq:getObjects()
									for oi = 0, objects:size() - 1 do
										processFixture(objects:get(oi))
									end
								end
							end
						end
					end
				end
			end
		end
	end
	-- 防止长期存档里 key 无限增长；清空后最多是重新扫描一遍，结果幂等
	local count = 0
	for _ in pairs(AutoPipeRoom.scannedCells) do
		count = count + 1
		if count > 20000 then
			AutoPipeRoom.scannedCells = {}
			break
		end
	end
end

-- 每分钟维护：停水时恢复接管权限；扩建房间设备补满水；顺便扫描玩家周围新区域
local function everyMinute()
	if not isServer() then
		return
	end
	local waterOn = isCityWaterOn()
	local dead = {}
	for obj in pairs(AutoPipeRoom.tracked) do
		local sq = obj:getSquare()
		if not sq then
			dead[#dead + 1] = obj
		else
			local md = obj:getModData()
			if waterOn then
				if md.autoPipedRefill == true then
					refillFixture(obj)
				end
			else
				if md.autoPipedState == "on" and md.canBeWaterPiped == false then
					md.canBeWaterPiped = true
					md.autoPipedState = "off"
					obj:transmitModData()
				end
			end
		end
	end
	for i = 1, #dead do
		AutoPipeRoom.tracked[dead[i]] = nil
	end

	-- 定期扫描玩家周围，接管安装本 mod 之前就存在的设备
	AutoPipeRoom.minuteCounter = AutoPipeRoom.minuteCounter + 1
	if AutoPipeRoom.minuteCounter % AutoPipeRoom.scanEveryMinutes == 0 then
		scanCellsAroundPlayers()
	end
end

Events.OnObjectAdded.Add(function(obj)
	if isServer() then
		processFixture(obj)
	end
end)

Events.OnObjectAboutToBeRemoved.Add(function(obj)
	AutoPipeRoom.tracked[obj] = nil
end)

Events.EveryOneMinute.Add(everyMinute)

-- 开局先扫一遍当前所在区域
local function initialScan()
	if isServer() then
		scanCellsAroundPlayers()
	end
end
Events.OnGameStart.Add(initialScan)
Events.OnServerStarted.Add(initialScan)

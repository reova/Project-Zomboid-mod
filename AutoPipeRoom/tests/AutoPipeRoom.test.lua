-- AutoPipeRoom 行为测试（由 tools/LuaTestRunner 运行）
-- 运行方式:
--   java -cp "tools\bin;E:\steam\steamapps\common\ProjectZomboid\projectzomboid.jar" \
--        LuaTestRunner "AutoPipeRoom\tests\AutoPipeRoom.test.lua"

local failures = 0
local checks = 0

local function check(name, cond)
	checks = checks + 1
	if cond then
		print("PASS " .. name)
	else
		failures = failures + 1
		print("FAIL " .. name)
	end
end

-- ---- 游戏 API mock ----
local waterShut = 14
local apo = 1
local worldAgeHours = 10 * 24 -- 10 天，未停水

getGameTime = function() return { getWorldAgeHours = function() return worldAgeHours end } end
getSandboxOptions = function()
	return {
		getTimeSinceApo = function() return apo end,
		getWaterShutModifier = function() return waterShut end,
	}
end
isServer = function() return true end
IsoFlagType = { waterPiped = "waterPiped" }
FluidType = { Water = "Water", TaintedWater = "TaintedWater" }

local grid = {}
getCell = function()
	return {
		getGridSquare = function(self, x, y, z)
			return grid[(x .. "_" .. y .. "_" .. z)]
		end,
	}
end

IsoPlayer = {
	getPlayers = function()
		local t = { size = function() return 0 end }
		return t
	end,
}

local function makeEvent()
	local t = { handlers = {} }
	function t.Add(fn) t.handlers[#t.handlers + 1] = fn end
	return t
end
Events = {
	OnObjectAdded = makeEvent(),
	OnObjectAboutToBeRemoved = makeEvent(),
	EveryOneMinute = makeEvent(),
	OnGameStart = makeEvent(),
	OnServerStarted = makeEvent(),
}

-- ---- 世界 mock ----
local function makeSquare(x, y, z, room)
	return {
		getX = function() return x end,
		getY = function() return y end,
		getZ = function() return z end,
		getRoom = function() return room end,
		isNoWater = function() return false end,
	}
end

local houseRoom = {}
grid["12_10_0"] = makeSquare(12, 10, 0, houseRoom) -- 原房屋房间

local function makeFixture(sq, opts)
	opts = opts or {}
	local md = opts.modData or {}
	local state = {
		md = md,
		transmitted = 0,
		square = sq,
		external = opts.external == true,
		props = { [IsoFlagType.waterPiped] = true },
		fluidAmount = opts.fluidAmount or 0,
		fluidCapacity = opts.fluidCapacity or 20,
		added = {},
		removed = false,
	}
	state.props = { [IsoFlagType.waterPiped] = true }
	function state.props:has(flag) return self[flag] == true end
	local obj = {}
	function obj:getSprite() return { getProperties = function() return state.props end } end
	function obj:getUsesExternalWaterSource() return state.external end
	function obj:getSquare() return state.removed and nil or state.square end
	function obj:getModData() return state.md end
	function obj:transmitModData() state.transmitted = state.transmitted + 1 end
	function obj:getFluidCapacity() return state.fluidCapacity end
	function obj:getFluidAmount() return state.fluidAmount end
	function obj:addFluid(fluidType, amount)
		state.added[#state.added + 1] = { fluidType, amount }
		local v = state.fluidAmount + amount
		if v > state.fluidCapacity then v = state.fluidCapacity end
		state.fluidAmount = v
	end
	obj._state = state
	return obj
end

-- ---- 加载被测 mod ----
dofile("Contents/mods/AutoPipeRoom/42/media/lua/shared/AutoPipeRoom.lua")

local onAdded = Events.OnObjectAdded.handlers[1]
local onRemoved = Events.OnObjectAboutToBeRemoved.handlers[1]
local everyMinute = Events.EveryOneMinute.handlers[1]

local function runTests()
	print("T: runTests start")

check("事件已注册", type(onAdded) == "function" and type(onRemoved) == "function" and type(everyMinute) == "function")

-- A. 市政水未断，玩家放在原房间里的水槽 -> 自动接入水管
do
	local sink = makeFixture(grid["12_10_0"], { modData = { canBeWaterPiped = true } })
	print("T: A made fixture")
	onAdded(sink)
	print("T: A onAdded done")
	local md = sink:getModData()
	check("A1 清除 canBeWaterPiped", md.canBeWaterPiped == false)
	check("A2 记录接管状态", md.autoPipedState == "on")
	check("A3 已同步 modData", sink._state.transmitted >= 1)
	check("A4 进入维护列表", AutoPipeRoom.tracked[sink] == true)
	check("A5 不误改扩展标记", md.autoPipedRefill == nil)
end

-- B. 市政水未断，原房屋自带（未标记）设备 -> 保持原版行为
do
	local sink = makeFixture(grid["12_10_0"])
	onAdded(sink)
	local md = sink:getModData()
	check("B1 不添加 canBeWaterPiped", md.canBeWaterPiped == nil)
	check("B2 不进入维护列表", AutoPipeRoom.tracked[sink] == nil)
end

-- C. 市政水未断，扩建房间（无地图房间但紧邻原房）的水槽 -> 保留接管选项 + 补满水箱
do
	local sq = makeSquare(10, 10, 0, nil) -- 距房间 (12,10) 两格
	grid["10_10_0"] = sq
	local sink = makeFixture(sq, { modData = { canBeWaterPiped = true }, fluidCapacity = 20, fluidAmount = 0 })
	onAdded(sink)
	local md = sink:getModData()
	check("C1 保留 canBeWaterPiped", md.canBeWaterPiped == true)
	check("C2 标记补满", md.autoPipedRefill == true)
	check("C3 进入维护列表", AutoPipeRoom.tracked[sink] == true)

	everyMinute()
	check("C4 水箱被补满", math.abs(sink:getFluidAmount() - 20) < 0.001)
	check("C5 补充的是 Water", sink._state.added[1] ~= nil and sink._state.added[1][1] == FluidType.Water)
end

-- D. 纯玩家自建（附近没有原房屋）-> 保持原版行为
do
	local sq = makeSquare(100, 100, 0, nil)
	grid["100_100_0"] = sq
	local sink = makeFixture(sq, { modData = { canBeWaterPiped = true } })
	onAdded(sink)
	local md = sink:getModData()
	check("D1 不修改 canBeWaterPiped", md.canBeWaterPiped == true)
	check("D2 不进入维护列表", AutoPipeRoom.tracked[sink] == nil)
end

-- E. 停水后恢复手动接管
do
	local sink = makeFixture(grid["12_10_0"], { modData = { canBeWaterPiped = false, autoPipedState = "on" } })
	onAdded(sink)
	worldAgeHours = 15 * 24 -- 15 天，已停水
	everyMinute()
	local md = sink:getModData()
	check("E1 恢复 canBeWaterPiped", md.canBeWaterPiped == true)
	check("E2 状态标记为停水", md.autoPipedState == "off")
end

-- F. 已接雨水桶的设备 -> 不干预
do
	local sink = makeFixture(grid["12_10_0"], { modData = { canBeWaterPiped = true }, external = true })
	onAdded(sink)
	local md = sink:getModData()
	check("F1 保持 canBeWaterPiped", md.canBeWaterPiped == true)
	check("F2 不进入维护列表", AutoPipeRoom.tracked[sink] == nil)
end

-- G. 移除设备后清理维护列表
do
	worldAgeHours = 10 * 24 -- 恢复市政供水状态
	local sq = makeSquare(13, 10, 0, houseRoom)
	grid["13_10_0"] = sq
	local sink = makeFixture(sq, { modData = { canBeWaterPiped = true } })
	onAdded(sink)
	check("G1 已进入维护列表", AutoPipeRoom.tracked[sink] == true)
	onRemoved(sink)
	check("G2 已移出维护列表", AutoPipeRoom.tracked[sink] == nil)
end

	print(string.format("RESULT: %d/%d passed", checks - failures, checks))
	if failures > 0 then
		error(string.format("%d check(s) failed", failures))
	end
end

local ok, err = pcall(runTests, 0)
if not ok then
	print("TEST ERROR: " .. tostring(err))
end

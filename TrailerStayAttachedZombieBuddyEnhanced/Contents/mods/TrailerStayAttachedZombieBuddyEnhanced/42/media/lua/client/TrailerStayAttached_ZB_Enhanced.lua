-- Trailer Stay Attached - ZombieBuddy Enhanced
--
-- The actual fix is implemented by the bundled ZombieBuddy Java patches.
-- This Lua file intentionally performs no per-frame vehicle scan, teleport,
-- steering override, or automatic re-hitch. It only reports whether the Java
-- component was exposed successfully so failures are visible in console.txt.

local MOD_NAME = "TrailerStayAttached_ZB_Enhanced"
local MOD_VERSION = "1.1.1"

TrailerStayAttachedZB = TrailerStayAttachedZB or {}
TrailerStayAttachedZB.luaVersion = MOD_VERSION

local function reportJavaStatus()
    local status = TrailerStayAttachedZB and TrailerStayAttachedZB.JavaStatus
    if status == nil then
        print("[" .. MOD_NAME .. "] ERROR: ZombieBuddy Java component was not exposed; enhanced physics patches are inactive")
        return
    end

    local ok, version = pcall(function()
        return status.getVersion()
    end)
    if ok then
        print("[" .. MOD_NAME .. "] v" .. tostring(version) .. " active (native constraint + impulse + tilt patches)")
    else
        print("[" .. MOD_NAME .. "] ERROR: Java status API is unavailable: " .. tostring(version))
    end
end

Events.OnGameStart.Add(reportJavaStatus)

print("[" .. MOD_NAME .. "] Lua bootstrap v" .. MOD_VERSION .. " loaded")

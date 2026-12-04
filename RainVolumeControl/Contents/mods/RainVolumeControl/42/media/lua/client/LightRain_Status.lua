-- Once per world, with no per-frame Lua audio override or custom loop.
Events.OnGameStart.Add(function()
    if LightRain and LightRain.Native then
        print("[LightRain] " .. tostring(LightRain.Native.getDiagnostics()))
    else
        print("[LightRain] ERROR: Java component unavailable. Enable/install ZombieBuddy and restart the game.")
    end
end)

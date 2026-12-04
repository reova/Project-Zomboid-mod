-- Once per world, with no per-frame Lua audio override or custom loop.
Events.OnGameStart.Add(function()
    if RainWind20 and RainWind20.Native then
        print("[RainWind20] " .. tostring(RainWind20.Native.getDiagnostics()))
    else
        print("[RainWind20] ERROR: Java component unavailable. Enable/install ZombieBuddy and restart the game.")
    end
end)

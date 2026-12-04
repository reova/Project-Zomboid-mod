-- Once per world, with no per-frame Lua audio override or custom loop.
Events.OnGameStart.Add(function()
    if AlwaysLightRainZB and AlwaysLightRainZB.Native then
        print("[AlwaysLightRainZB] " .. tostring(AlwaysLightRainZB.Native.getDiagnostics()))
    else
        print("[AlwaysLightRainZB] ERROR: Java component unavailable. Enable/install ZombieBuddy and restart the game.")
    end
end)

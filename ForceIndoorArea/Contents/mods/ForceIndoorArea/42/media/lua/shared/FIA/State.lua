ForceIndoorArea = ForceIndoorArea or {}
local FIA = ForceIndoorArea
FIA.DATA_KEY = "ForceIndoorArea_v1"
FIA.loaded = false
FIA.revision = 0

function FIA.available()
    return not isClient() and not isServer() and FIA.Native and FIA.Native.isAvailable()
end

function FIA.save()
    if not FIA.loaded or not FIA.available() then return end
    local data = ModData.getOrCreate(FIA.DATA_KEY)
    data.version = 1
    data.records = FIA.Native.exportRecords()
    FIA.revision = FIA.revision + 1
end

function FIA.start()
    FIA.loaded = false
    FIA.revision = FIA.revision + 1
    if not FIA.available() then return end
    FIA.Native.reset()
    local data = ModData.getOrCreate(FIA.DATA_KEY)
    if data.version and data.version ~= 1 then
        print("[ForceIndoorArea] Unsupported save version; original records retained.")
        return
    end
    FIA.loaded = FIA.Native.loadRecords(data.records or {})
    if not FIA.loaded then
        print("[ForceIndoorArea] Restore failed: " .. FIA.Native.getError())
    else
        FIA.recover()
    end
end

function FIA.add(x1, y1, x2, y2, z)
    if not FIA.loaded or not FIA.available() then return false end
    if not FIA.Native.add(x1, y1, x2, y2, z) then return false end
    FIA.save()
    return true
end

function FIA.remove(index)
    if not FIA.loaded or not FIA.available() then return false end
    if not FIA.Native.remove(index) then return false end
    FIA.save()
    return true
end

function FIA.erase(x, y, z)
    if not FIA.loaded or not FIA.available() then return false end
    if not FIA.Native.eraseAt(x, y, z) then return false end
    FIA.save()
    return true
end

function FIA.recover()
    if not FIA.loaded or not FIA.available() then return 0 end
    local recovered = FIA.Native.recoverOrphans()
    if recovered > 0 then FIA.save() end
    return recovered
end

Events.OnGameStart.Add(FIA.start)
Events.OnSave.Add(FIA.save)
return FIA

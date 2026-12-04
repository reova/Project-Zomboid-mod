-- Shared phase runs before the clients that cache ModTag/ModFolders settings.
if isServer and isServer() then return end
CNModPresets = CNModPresets or {}
if CNModPresets.attempted then return end
CNModPresets.attempted = true

local function start()
    local active = getActivatedMods()
    if not active or not active:contains("modtag") or not active:contains("ModFolders") then
        print("[CNModPresets] Enable ModTag and ModFolders, then restart the game.")
        return
    end
    -- Do not change on-disk configuration after either dependency cached it.
    for i = 0, getLoadedLuaCount() - 1 do
        local name = (getLoadedLua(i) or ""):gsub("\\", "/"):lower()
        local basename = name:match("([^/]+)$")
        if basename == "modfolders.lua" or basename == "modtag.lua" then
            print("[CNModPresets] Dependencies already initialized; restart to import safely.")
            return
        end
    end
    local engine = require "CNModPresets/Engine"
    local data = require "CNModPresets/Data"
    local installed = {}
    for _, directory in ipairs(getModDirectoryTable()) do
        local info = getModInfo(directory)
        if info then installed[info:getId()] = true end
    end
    local io = {}
    function io.read(path)
        local reader = getFileReader(path, false)
        if not reader then
            if cacheFileExists(path) then error("Unable to read existing " .. path) end
            return nil
        end
        local ok, value = pcall(function()
            local lines = {}
            local line = reader:readLine()
            while line ~= nil do
                lines[#lines + 1] = line
                line = reader:readLine()
            end
            return #lines == 0 and "" or table.concat(lines, "\n") .. "\n"
        end)
        reader:close()
        if not ok then error(value) end
        return value
    end
    function io.write(path, value)
        local writer = getFileWriter(path, true, false)
        if not writer then error("Unable to write " .. path) end
        local ok, err = pcall(function() writer:write(value) end)
        writer:close()
        if not ok then error(err) end
    end
    local stats = engine.run(data, installed, io)
    CNModPresets.result = stats
    if stats.processed > 0 then
        print("[CNModPresets] Imported once: " .. stats.tags .. " Chinese notes, "
            .. stats.assignments .. " memberships, " .. stats.folders .. " folders; "
            .. stats.preservedTags .. " existing notes preserved. User edits stay authoritative.")
    end
    if stats.suppressed > 0 then
        print("[CNModPresets] Left " .. stats.suppressed .. " mods unassigned: folder deleted or limit reached.")
    end
end

local ok, err = pcall(start)
if not ok then
    CNModPresets.error = tostring(err)
    print("[CNModPresets] Automatic import stopped: " .. tostring(err))
end

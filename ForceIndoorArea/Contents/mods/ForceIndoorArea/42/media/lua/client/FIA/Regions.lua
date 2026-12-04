require "FIA/State"
local FIA = ForceIndoorArea
local cached, revision = {}, -1
FIA.VIEW_RADIUS = 80

function FIA.records()
    if revision ~= FIA.revision then
        cached = (FIA.loaded and FIA.available()) and FIA.Native.exportRecords() or {}
        revision = FIA.revision
    end
    return cached
end

function FIA.manualAt(x, y, z)
    for index, record in ipairs(FIA.records()) do
        for _, part in ipairs(record.parts or {}) do
            if part.z == z and x >= part.x and x < part.x + part.w
                    and y >= part.y and y < part.y + part.h then return index, record end
        end
    end
end

function FIA.nearby(playerNum)
    local player = getSpecificPlayer(playerNum)
    if not player then return {} end
    local x, y, z = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
    local radius = FIA.VIEW_RADIUS
    local result = {}
    for index, record in ipairs(FIA.records()) do
        local parts = {}
        for _, part in ipairs(record.parts or {}) do
            if part.z == z and part.x < x + radius + 1 and part.x + part.w > x - radius
                    and part.y < y + radius + 1 and part.y + part.h > y - radius then
                local x1, y1, x2, y2 = part.x, part.y, part.x + part.w, part.y + part.h
                if x1 < x - radius then x1 = x - radius end
                if y1 < y - radius then y1 = y - radius end
                if x2 > x + radius + 1 then x2 = x + radius + 1 end
                if y2 > y + radius + 1 then y2 = y + radius + 1 end
                parts[#parts + 1] = {x=x1, y=y1, w=x2-x1, h=y2-y1, z=z}
            end
        end
        if #parts > 0 then result[#result + 1] = {index=index, parts=parts} end
    end
    return result
end

function FIA.highlight(playerNum, parts, r, g, b, a)
    for _, part in ipairs(parts) do
        addAreaHighlightForPlayer(playerNum, part.x, part.y, part.x + part.w, part.y + part.h,
            part.z, r, g, b, a)
    end
end
return FIA

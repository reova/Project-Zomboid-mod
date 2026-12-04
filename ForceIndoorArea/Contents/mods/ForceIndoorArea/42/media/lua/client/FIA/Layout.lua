require "FIA/State"
local FIA = ForceIndoorArea
local bodyKeys = {"OnlyManual", "ClickToDelete", "CancelEditing"}
local statusKeys = {"ViewMode", "AreaMode", "TileMode"}

function FIA.wrapText(text, font, width)
    local lines, row, i = {}, "", 1
    while i <= #text do
        local byte = string.byte(text, i)
        local length = 1
        if byte >= 240 then length = 4 elseif byte >= 224 then length = 3 elseif byte >= 192 then length = 2 end
        local char = string.sub(text, i, i + length - 1)
        i = i + length
        if char == "\n" then
            lines[#lines + 1], row = row, ""
        else
            local candidate = row .. char
            if row ~= "" and getTextManager():MeasureStringX(font, candidate) > width then
                local space = string.match(row, "^.*()%s")
                if space and space > 1 then
                    lines[#lines + 1] = string.sub(row, 1, space - 1)
                    row = string.sub(row, space + 1) .. char
                else
                    lines[#lines + 1], row = row, char
                end
            else row = candidate end
        end
    end
    if row ~= "" or #lines == 0 then lines[#lines + 1] = row end
    return lines
end

function FIA.managerLayout(playerNum)
    local tm = getTextManager()
    local small, medium = tm:getFontHeight(UIFont.Small), tm:getFontHeight(UIFont.Medium)
    local closeWidth = tm:MeasureStringX(UIFont.Small, getText("IGUI_FIA_Close")) + 12
    if closeWidth < 28 then closeWidth = 28 end
    local title = getText("IGUI_FIA_ManagerTitle")
    local width = tm:MeasureStringX(UIFont.Medium, title) + closeWidth + 36
    if width < 480 then width = 480 end
    local summary = getText("IGUI_FIA_Nearby") .. " 64   |   " .. getText("IGUI_FIA_Floor") .. " -32"
    local strings = {summary, getText("IGUI_FIA_ShowAreas"), getText("IGUI_FIA_HideAreas"), getText("IGUI_FIA_StopEditing")}
    for _, key in ipairs(bodyKeys) do strings[#strings + 1] = getText("IGUI_FIA_" .. key) end
    for _, key in ipairs(statusKeys) do strings[#strings + 1] = getText("IGUI_FIA_" .. key) end
    for _, text in ipairs(strings) do
        local desired = tm:MeasureStringX(UIFont.Small, text) + 24
        if desired > width then width = desired end
    end
    local deleteWidth = tm:MeasureStringX(UIFont.Small, getText("IGUI_FIA_DeleteArea"))
    local eraseWidth = tm:MeasureStringX(UIFont.Small, getText("IGUI_FIA_EraseTiles"))
    if eraseWidth > deleteWidth then deleteWidth = eraseWidth end
    local twoButtons = (deleteWidth + 24) * 2 + 32
    if twoButtons > width then width = twoButtons end
    local availableWidth = getPlayerScreenWidth(playerNum) - 48
    if availableWidth < 160 then availableWidth = 160 end
    if width > availableWidth then width = availableWidth end
    local contentWidth = width - 24
    local rows = #FIA.wrapText(summary, UIFont.Small, contentWidth)
    local bodies, statuses = {}, {}
    for _, key in ipairs(bodyKeys) do
        bodies[key] = FIA.wrapText(getText("IGUI_FIA_" .. key), UIFont.Small, contentWidth)
        rows = rows + #bodies[key]
    end
    local statusRows = 0
    for _, key in ipairs(statusKeys) do
        statuses[key] = FIA.wrapText(getText("IGUI_FIA_" .. key), UIFont.Small, contentWidth)
        if #statuses[key] > statusRows then statusRows = #statuses[key] end
    end
    rows = rows + statusRows
    local lineHeight, buttonHeight = small + 6, small + 16
    local titleLines = FIA.wrapText(title, UIFont.Medium, width - closeWidth - 36)
    local infoY = #titleLines * (medium + 2) + 20
    if infoY < buttonHeight + 13 then infoY = buttonHeight + 13 end
    local stacked = twoButtons > width
    local buttonRows = stacked and 4 or 3
    local footerHeight = (buttonHeight + 8) * buttonRows + 4
    local buttonsY = infoY + rows * lineHeight + 10
    local height = buttonsY + footerHeight
    local availableHeight = getPlayerScreenHeight(playerNum) - 24
    if height > availableHeight then
        height = availableHeight
        buttonsY = height - footerHeight
    end
    return {width=width, height=height, title=title, titleLines=titleLines, small=small, medium=medium,
        closeWidth=closeWidth, infoY=infoY, buttonsY=buttonsY, buttonHeight=buttonHeight,
        lineHeight=lineHeight, stacked=stacked, bodies=bodies, statuses=statuses,
        visibleRows=math.floor((buttonsY - infoY - 10) / lineHeight),
        viewWidth=getPlayerScreenWidth(playerNum), viewHeight=getPlayerScreenHeight(playerNum)}
end
return FIA

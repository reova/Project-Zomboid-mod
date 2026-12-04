require "GateMotor/GateMotorShared"

AutoGateMotorAddon = AutoGateMotorAddon or {}

local BINDING_GROUP = "AutoGateMotorAddon"
local BINDING_TRIGGER = "AutoGateMotorAddon_Trigger"
local MODULE = "GateMotor"
local SHORTCUT_REMOTE_ID = "AutoGateMotorAddonShortcutRemoteId"

local function text(key, ...)
    if getText then return getText(key, ...) end
    return tostring(key)
end

local function notify(playerObj, good, key, ...)
    if not playerObj then return end
    local message = text(key, ...)
    if HaloTextHelper then
        if good and HaloTextHelper.addGoodText then
            HaloTextHelper.addGoodText(playerObj, message)
            return
        end
        if not good and HaloTextHelper.addBadText then
            HaloTextHelper.addBadText(playerObj, message)
            return
        end
    end
    if playerObj.Say then playerObj:Say(message) end
end

local function remoteIdOf(item)
    if not item or not item.isRemoteController or not item:isRemoteController() then
        return -1
    end
    return tonumber(item:getRemoteControlID()) or -1
end

local function inventoryItems(playerObj)
    if not playerObj or not playerObj.getInventory then return nil end
    local inventory = playerObj:getInventory()
    if not inventory then return nil end
    return inventory:getItems()
end

local function findRemote(playerObj, remoteId)
    remoteId = tonumber(remoteId) or -1
    if remoteId < 0 then return nil end
    local items = inventoryItems(playerObj)
    if not items then return nil end
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if remoteIdOf(item) == remoteId then return item end
    end
    return nil
end

local function pairedRemoteSummary(playerObj)
    local count = 0
    local first = nil
    local items = inventoryItems(playerObj)
    if not items then return count, first end
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if remoteIdOf(item) >= 0 then
            count = count + 1
            if not first then first = item end
        end
    end
    return count, first
end

local function transmitPlayerModData(playerObj)
    if playerObj and playerObj.transmitModData then
        pcall(function() playerObj:transmitModData() end)
    end
end

function AutoGateMotorAddon.getShortcutRemoteId(playerObj)
    if not playerObj then return -1 end
    local modData = playerObj:getModData()
    return tonumber(modData and modData[SHORTCUT_REMOTE_ID]) or -1
end

function AutoGateMotorAddon.setShortcutRemote(playerObj, remote, automatic)
    local remoteId = remoteIdOf(remote)
    if not playerObj or remoteId < 0 then
        notify(playerObj, false, "IGUI_AGMAddon_NoPairedRemote")
        return false
    end

    playerObj:getModData()[SHORTCUT_REMOTE_ID] = remoteId
    transmitPlayerModData(playerObj)
    notify(playerObj, true,
        automatic and "IGUI_AGMAddon_ShortcutRemoteAutoSet" or "IGUI_AGMAddon_ShortcutRemoteSet",
        remoteId)
    return true
end

function AutoGateMotorAddon.clearShortcutRemote(playerObj)
    if not playerObj then return end
    playerObj:getModData()[SHORTCUT_REMOTE_ID] = nil
    transmitPlayerModData(playerObj)
    notify(playerObj, true, "IGUI_AGMAddon_ShortcutRemoteCleared")
end

local function getActualItems(items)
    if ISInventoryPane and ISInventoryPane.getActualItems then
        return ISInventoryPane.getActualItems(items)
    end
    return items
end

function AutoGateMotorAddon.onFillInventoryObjectContextMenu(playerNum, context, items)
    local playerObj = getSpecificPlayer(playerNum)
    if not playerObj then return end

    local actualItems = getActualItems(items)
    if not actualItems then return end
    for _, item in ipairs(actualItems) do
        local remoteId = remoteIdOf(item)
        if remoteId >= 0 then
            if AutoGateMotorAddon.getShortcutRemoteId(playerObj) == remoteId then
                local current = context:addOption(
                    text("ContextMenu_AGMAddon_CurrentShortcutRemote", remoteId), nil, nil)
                current.notAvailable = true
                context:addOption(
                    text("ContextMenu_AGMAddon_ClearShortcutRemote"),
                    playerObj,
                    AutoGateMotorAddon.clearShortcutRemote)
            else
                context:addOption(
                    text("ContextMenu_AGMAddon_SetShortcutRemote", remoteId),
                    playerObj,
                    AutoGateMotorAddon.setShortcutRemote,
                    item,
                    false)
            end
            return
        end
    end
end

function AutoGateMotorAddon.triggerShortcutRemote(playerObj)
    if not playerObj or (playerObj.isDead and playerObj:isDead()) then return false end

    local remoteId = AutoGateMotorAddon.getShortcutRemoteId(playerObj)
    local remote = findRemote(playerObj, remoteId)

    if remoteId < 0 then
        local count, first = pairedRemoteSummary(playerObj)
        if count == 0 then
            notify(playerObj, false, "IGUI_AGMAddon_NoPairedRemote")
            return false
        end
        if count > 1 then
            notify(playerObj, false, "IGUI_AGMAddon_ChooseShortcutRemote")
            return false
        end
        remote = first
        remoteId = remoteIdOf(first)
        AutoGateMotorAddon.setShortcutRemote(playerObj, first, false)
    elseif not remote then
        notify(playerObj, false, "IGUI_AGMAddon_SelectedRemoteMissing", remoteId)
        return false
    end

    sendClientCommand(playerObj, MODULE, "TriggerRemote", { remoteId = remoteId })
    return true
end

function AutoGateMotorAddon.onKeyPressed(key)
    local core = getCore()
    if not core or not core:isKey(BINDING_TRIGGER, key) then return end
    AutoGateMotorAddon.triggerShortcutRemote(getPlayer())
end

function AutoGateMotorAddon.onServerCommand(module, command, args)
    if module ~= MODULE or command ~= "Notify" or not args then return end
    if args.key ~= "IGUI_GateMotor_RemotePairedExistingId" and
            args.key ~= "IGUI_GateMotor_MotorPairedRemoteId" then
        return
    end

    local playerObj = getPlayer()
    local remoteId = tonumber(args.arg1) or -1
    local remote = findRemote(playerObj, remoteId)
    if remote then
        AutoGateMotorAddon.setShortcutRemote(playerObj, remote, true)
    end
end

local function hasBinding(value)
    if type(keyBinding) ~= "table" then return false end
    for i = 1, #keyBinding do
        if keyBinding[i] and keyBinding[i].value == value then return true end
    end
    return false
end

function AutoGateMotorAddon.registerBindings()
    if type(keyBinding) ~= "table" then return end
    if not hasBinding("[" .. BINDING_GROUP .. "]") then
        table.insert(keyBinding, { value = "[" .. BINDING_GROUP .. "]" })
    end
    if not hasBinding(BINDING_TRIGGER) then
        table.insert(keyBinding, { value = BINDING_TRIGGER, key = 0 })
    end
end

AutoGateMotorAddon.registerBindings()
Events.OnGameBoot.Add(AutoGateMotorAddon.registerBindings)
Events.OnFillInventoryObjectContextMenu.Add(AutoGateMotorAddon.onFillInventoryObjectContextMenu)
Events.OnKeyPressed.Add(AutoGateMotorAddon.onKeyPressed)
Events.OnServerCommand.Add(AutoGateMotorAddon.onServerCommand)

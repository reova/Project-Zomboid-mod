local callbacks = {}

Events = {
    OnGameBoot = { Add = function(fn) callbacks.boot = fn end },
    OnFillInventoryObjectContextMenu = { Add = function(fn) callbacks.context = fn end },
    OnKeyPressed = { Add = function(fn) callbacks.key = fn end },
    OnServerCommand = { Add = function(fn) callbacks.server = fn end },
}

keyBinding = {}
GateMotor = {}
function require(name) return name end

local messages = {}
HaloTextHelper = {
    addGoodText = function(player, message) table.insert(messages, { good = true, text = message }) end,
    addBadText = function(player, message) table.insert(messages, { good = false, text = message }) end,
}

function getText(key, value)
    if value ~= nil then return key .. ":" .. tostring(value) end
    return key
end

local sent = {}
function sendClientCommand(player, module, command, args)
    table.insert(sent, { player = player, module = module, command = command, args = args })
end

local currentKey = 88
function getCore()
    return {
        isKey = function(self, binding, key)
            return binding == "AutoGateMotorAddon_Trigger" and key == currentKey
        end,
    }
end

local function remote(id, name)
    return {
        id = id,
        name = name,
        isRemoteController = function(self) return true end,
        getRemoteControlID = function(self) return self.id end,
        getName = function(self) return self.name end,
    }
end

local remotes = { remote(123, "V1") }
local inventoryItems = {
    size = function(self) return #remotes end,
    get = function(self, index) return remotes[index + 1] end,
}
local modData = {}
local transmitted = 0
local player = {
    getInventory = function(self)
        return { getItems = function() return inventoryItems end }
    end,
    getModData = function(self) return modData end,
    transmitModData = function(self) transmitted = transmitted + 1 end,
    isDead = function(self) return false end,
    Say = function(self, message) table.insert(messages, { good = nil, text = message }) end,
}

function getPlayer() return player end
function getSpecificPlayer(index) return index == 0 and player or nil end
ISInventoryPane = { getActualItems = function(items) return items end }

dofile("validation/AutoGateMotorAddon.lua")

assert(#keyBinding == 2, "binding group and action were not registered")
assert(keyBinding[1].value == "[AutoGateMotorAddon]", "binding group is wrong")
assert(keyBinding[2].value == "AutoGateMotorAddon_Trigger", "binding action is wrong")
assert(keyBinding[2].key == 0, "shortcut must be unbound by default")
assert(type(callbacks.context) == "function", "context callback missing")
assert(type(callbacks.key) == "function", "key callback missing")
assert(type(callbacks.server) == "function", "server callback missing")
callbacks.boot()
assert(#keyBinding == 2, "OnGameBoot registered duplicate bindings")

local options = {}
local context = {
    addOption = function(self, label, target, callback, arg1, arg2)
        local option = { label = label, target = target, callback = callback, arg1 = arg1, arg2 = arg2 }
        table.insert(options, option)
        return option
    end,
}

callbacks.context(0, context, { remotes[1] })
assert(#options == 1, "unselected paired remote should have one set-shortcut option")
assert(type(options[1].callback) == "function", "set-shortcut callback missing")
options[1].callback(options[1].target, options[1].arg1, options[1].arg2)
assert(modData.AutoGateMotorAddonShortcutRemoteId == 123, "selected remote ID was not persisted")
assert(transmitted == 1, "player modData was not transmitted")

options = {}
callbacks.context(0, context, { remotes[1] })
assert(#options == 2, "current shortcut remote should show status and clear options")
assert(options[1].notAvailable == true, "current shortcut status should be disabled")
options[2].callback(options[2].target)
assert(modData.AutoGateMotorAddonShortcutRemoteId == nil, "clear shortcut option did not clear the ID")
AutoGateMotorAddon.setShortcutRemote(player, remotes[1], false)

callbacks.key(currentKey)
assert(#sent == 1, "shortcut did not send one command")
assert(sent[1].module == "GateMotor" and sent[1].command == "TriggerRemote", "wrong original-mod command")
assert(sent[1].args.remoteId == 123, "wrong remote ID sent")

local second = remote(456, "V2")
table.insert(remotes, second)
callbacks.server("GateMotor", "Notify", {
    key = "IGUI_GateMotor_MotorPairedRemoteId",
    arg1 = 456,
})
assert(modData.AutoGateMotorAddonShortcutRemoteId == 456, "newly paired remote was not selected automatically")

sent = {}
callbacks.key(currentKey)
assert(#sent == 1 and sent[1].args.remoteId == 456, "shortcut did not use the last paired remote")

modData.AutoGateMotorAddonShortcutRemoteId = nil
sent = {}
callbacks.key(currentKey)
assert(#sent == 0, "multiple paired remotes must require an explicit selection")
assert(messages[#messages].text == "IGUI_AGMAddon_ChooseShortcutRemote", "multiple-remote guidance missing")

modData.AutoGateMotorAddonShortcutRemoteId = 999
sent = {}
callbacks.key(currentKey)
assert(#sent == 0, "missing selected remote must not send a command")
assert(messages[#messages].text == "IGUI_AGMAddon_SelectedRemoteMissing:999", "missing-remote guidance is wrong")

remotes = { remote(-1, "Blank") }
modData.AutoGateMotorAddonShortcutRemoteId = nil
sent = {}
callbacks.key(currentKey)
assert(#sent == 0, "unpaired remote must not trigger")
assert(messages[#messages].text == "IGUI_AGMAddon_NoPairedRemote", "unpaired-remote guidance missing")

print("Auto Gate Motor add-on behavior: PASS")

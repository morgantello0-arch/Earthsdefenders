
--========================================================
-- EARTH DEFENDERS COMMAND NETWORK
-- File: network.lua
-- Purpose: Mainframe network controller
--========================================================

local Config = dofile("network_config.lua")

local Network = {}

Network.running = false
Network.modems = {}
Network.devices = {}
Network.rejected = {}
Network.handlers = {}

local DISCOVERY_PROTOCOL = Config.DISCOVERY_PROTOCOL
local MAIN_PROTOCOL = Config.MAIN_PROTOCOL

--========================================================
-- INTERNAL UTILITIES
--========================================================

local function timestamp()
    return os.epoch("utc")
end

local function logRejected(sender, reason)
    table.insert(Network.rejected, {
        sender = sender,
        reason = reason,
        time = timestamp()
    })

    while #Network.rejected > 100 do
        table.remove(Network.rejected, 1)
    end
end

local function send(target, message)
    message.sender_id = os.getComputerID()
    message.sender_name = os.getComputerLabel() or "UNKNOWN"
    message.network_id = Config.NETWORK_ID
    message.timestamp = timestamp()

    if target then
        rednet.send(target, message, MAIN_PROTOCOL)
    else
        rednet.broadcast(message, MAIN_PROTOCOL)
    end
end

--========================================================
-- DEVICE REGISTRY
--========================================================

function Network.registerDevice(sender, message)
    if not sender or type(message) ~= "table" then
        return false
    end

    local existing = Network.devices[sender]

    Network.devices[sender] = {
        computer_id = sender,
        name = message.sender_name or "UNKNOWN",
        device_type = message.device_type or "FACILITY",
        connection_status = "CONNECTED",
        first_seen = existing and existing.first_seen or timestamp(),
        last_communication = timestamp()
    }

    return true
end

function Network.getDevices()
    return Network.devices
end

function Network.getRejectedAttempts()
    return Network.rejected
end

--========================================================
-- MESSAGE HANDLERS
--========================================================

function Network.registerHandler(message_type, callback)
    if type(message_type) ~= "string" then
        return false
    end

    if type(callback) ~= "function" then
        return false
    end

    Network.handlers[message_type] = callback
    return true
end

local function processMessage(sender, message, protocol)
    if type(message) ~= "table" then
        logRejected(sender, "Invalid message format")
        return
    end

    if protocol == DISCOVERY_PROTOCOL then
        if message.type == "DISCOVER_MAINFRAME" then
            send(sender, {
                type = "MAINFRAME_DISCOVERY_RESPONSE",
                mainframe = Config.getIdentity()
            })
        end

        return
    end

    if protocol ~= MAIN_PROTOCOL then
        logRejected(sender, "Unknown protocol")
        return
    end

    if message.type == "DEVICE_HEARTBEAT" then
        Network.registerDevice(sender, message)
        return
    end

    if message.type == "DEVICE_DISCONNECT" then
        local device = Network.devices[sender]

        if device then
            device.connection_status = "DISCONNECTED"
            device.last_communication = timestamp()
        end

        return
    end

    local handler = Network.handlers[message.type]

    if handler then
        Network.registerDevice(sender, message)

        local success, err = pcall(handler, sender, message)

        if not success then
            logRejected(sender, "Handler error: " .. tostring(err))
        end
    else
        logRejected(sender, "Unknown message type")
    end
end

--========================================================
-- NETWORK STARTUP
--========================================================

function Network.initialize()
    Network.modems = Config.openWiredNetwork()

    if #Network.modems == 0 then
        return false, "No wired modem detected"
    end

    return true, "Wired network initialized"
end

--========================================================
-- MAINFRAME ANNOUNCEMENT
--========================================================

function Network.announce()
    send(nil, {
        type = "MAINFRAME_ANNOUNCEMENT",
        mainframe = Config.getIdentity()
    })
end

--========================================================
-- MESSAGE SENDING
--========================================================

function Network.sendMessage(target, message_type, data)
    if type(message_type) ~= "string" then
        return false, "Invalid message type"
    end

    if type(data) ~= "table" then
        data = {}
    end

    local message = {
        type = message_type,
        data = data
    }

    if target then
        send(target, message)
    else
        send(nil, message)
    end

    return true
end

--========================================================
-- NETWORK EVENT LOOP
--========================================================

function Network.start()
    if Network.running then
        return false, "Network already running"
    end

    local success, reason = Network.initialize()

    if not success then
        return false, reason
    end

    Network.running = true

    Network.announce()

    local nextHeartbeat = os.clock() + Config.HEARTBEAT_INTERVAL

    while Network.running do
        local event, sender, message, protocol =
            os.pullEvent("rednet_message")

        processMessage(sender, message, protocol)

        if os.clock() >= nextHeartbeat then
            Network.announce()
            nextHeartbeat =
                os.clock() + Config.HEARTBEAT_INTERVAL
        end
    end

    return true
end

function Network.stop()
    Network.running = false

    for _, name in ipairs(Network.modems) do
        if rednet.isOpen(name) then
            rednet.close(name)
        end
    end

    Network.modems = {}

    return true
end

return Network

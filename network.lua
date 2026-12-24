--========================================================
-- EARTH DEFENDERS COMMAND NETWORK
-- File: network.lua
-- Purpose: Mainframe network controller
-- Version: 1.1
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

local HEARTBEAT_TIMEOUT = 60000 -- 60 seconds
local CHECK_INTERVAL = 5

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
-- DISCONNECT MANAGEMENT
--========================================================

local function disconnectDevice(computerID, reason)
    local device = Network.devices[computerID]

    if not device then
        return false
    end

    if device.connection_status == "DISCONNECTED" then
        return false
    end

    device.connection_status = "DISCONNECTED"
    device.disconnected_at = timestamp()
    device.disconnect_reason = reason or "Heartbeat timeout"

    -- Revoke active security session.
    if Security and Security.initialized then
        local session = Security.getSession(computerID)

        if session then
            Security.logout(computerID)
        end

        Security.data.sessions[tostring(computerID)] = nil

        Security.data.logs = Security.data.logs or {}

        table.insert(Security.data.logs, {
            event = "NETWORK_DISCONNECT",
            computer_id = tostring(computerID),
            details = device.disconnect_reason,
            timestamp = timestamp()
        })

        while #Security.data.logs > 500 do
            table.remove(Security.data.logs, 1)
        end

        Security.data.sessions[tostring(computerID)] = nil

        if Security.data then
            -- Persist the revoked session and audit record.
            Security.data.sessions[tostring(computerID)] = nil

            if DB and DB.save then
                DB.save("security", {
                    schema_version = 1,
                    records = { Security.data }
                })
            end
        end
    end

    return true
end

function Network.checkDisconnected()
    local currentTime = timestamp()
    local disconnected = {}

    for computerID, device in pairs(Network.devices) do
        if device.connection_status == "CONNECTED" then
            local lastSeen = device.last_communication or 0

            if currentTime - lastSeen >= HEARTBEAT_TIMEOUT then
                if disconnectDevice(computerID, "Heartbeat timeout") then
                    table.insert(disconnected, computerID)
                end
            end
        end
    end

    return disconnected
end

function Network.getHeartbeatTimeout()
    return HEARTBEAT_TIMEOUT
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

    if message.network_id ~= Config.NETWORK_ID then
        logRejected(sender, "Network ID mismatch")
        return
    end

    if message.type == "DEVICE_HEARTBEAT" then
        Network.registerDevice(sender, message)
        return
    end

    if message.type == "DEVICE_DISCONNECT" then
        disconnectDevice(sender, "Device reported disconnect")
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

    send(target, {
        type = message_type,
        data = data
    })

    return true
end

--========================================================
-- NETWORK EVENT LOOP
--========================================================


function Network.start()
    local success, message = Network.initialize()

    if not success then
        print("[NETWORK ERROR] " .. tostring(message))
        return false
    end

    Network.running = true

    print("[NETWORK] Network service started")

    local lastCheck = os.epoch("utc")
    local timer = os.startTimer(1)

    Network.broadcastStatus()

    while Network.running do
        local event, senderID, message = os.pullEvent()

        if event == "rednet_message" then
            Network.processMessage(senderID, message)
        end

        if event == "timer" and senderID == timer then
            local currentTime = os.epoch("utc")

            if currentTime - lastCheck >=
                Network.CHECK_INTERVAL * 1000 then

                Network.checkDisconnected()
                Network.broadcastStatus()

                lastCheck = currentTime
            end

            timer = os.startTimer(1)
        end
    end

    print("[NETWORK] Network service stopped")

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

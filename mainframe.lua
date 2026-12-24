
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- File: network.lua
-- Earth Defenders Network Controller
--========================================================

local Network = {}

Network.running = false
Network.initialized = false

Network.devices = {}

Network.HEARTBEAT_TIMEOUT = 60000
Network.CHECK_INTERVAL = 5

Network.services = {
    rednet = false,
    modem = false,
    configuration = false
}

--========================================================
-- LOAD CONFIGURATION
--========================================================

function Network.loadConfiguration()
    local ok, result = pcall(dofile, "network_config.lua")

    if not ok then
        return false, "Network configuration failed: " .. tostring(result)
    end

    Network.Config = result

    if type(Network.Config) ~= "table" then
        return false, "Invalid network configuration"
    end

    Network.services.configuration = true

    return true
end

--========================================================
-- OPEN WIRED NETWORK
--========================================================

function Network.openNetwork()
    if not Network.Config then
        return false, "Configuration not loaded"
    end

    local ok, result = pcall(
        Network.Config.openWiredNetwork
    )

    if not ok or not result then
        return false, "Unable to open wired network"
    end

    Network.services.modem = true
    Network.services.rednet = true

    return true
end

--========================================================
-- INITIALIZE
--========================================================

function Network.initialize()
    if Network.initialized then
        return true
    end

    local success, message = Network.loadConfiguration()

    if not success then
        return false, message
    end

    success, message = Network.openNetwork()

    if not success then
        return false, message
    end

    Network.initialized = true

    print("[NETWORK] Network initialized")

    return true
end

--========================================================
-- DEVICE REGISTRY
--========================================================

function Network.registerDevice(computerID, information)
    if type(computerID) ~= "number" then
        return false, "Invalid computer ID"
    end

    information = information or {}

    Network.devices[computerID] = {
        computer_id = computerID,
        sender_name = information.sender_name or "UNKNOWN",
        device_type = information.device_type or "UNKNOWN",
        connection_status = "CONNECTED",
        last_communication = os.epoch("utc")
    }

    return true
end

--========================================================
-- DISCONNECT DEVICE
--========================================================

function Network.disconnectDevice(computerID, reason)
    local device = Network.devices[computerID]

    if not device then
        return false
    end

    device.connection_status = "DISCONNECTED"
    device.disconnect_reason = reason or "Connection timeout"

    device.disconnected_at = os.epoch("utc")

    print(
        "[NETWORK] Device disconnected: "
        .. tostring(computerID)
    )

    if Security and Security.getSession then
        local session = Security.getSession(computerID)

        if session then
            Security.logout(computerID)
        end
    end

    if DB and DB.save then
        pcall(function()
            DB.save("network", {
                schema_version = 1,
                records = { Network.devices }
            })
        end)
    end

    return true
end

--========================================================
-- HEARTBEAT UPDATE
--========================================================

function Network.updateHeartbeat(computerID)
    local device = Network.devices[computerID]

    if not device then
        return false
    end

    device.last_communication = os.epoch("utc")
    device.connection_status = "CONNECTED"

    return true
end

--========================================================
-- CHECK DISCONNECTED DEVICES
--========================================================

function Network.checkDisconnected()
    local currentTime = os.epoch("utc")

    for computerID, device in pairs(Network.devices) do

        if device.connection_status == "CONNECTED" then

            local elapsed =
                currentTime - device.last_communication

            if elapsed > Network.HEARTBEAT_TIMEOUT then
                Network.disconnectDevice(
                    computerID,
                    "Heartbeat timeout"
                )
            end
        end
    end

    return true
end

--========================================================
-- PROCESS NETWORK MESSAGE
--========================================================

function Network.processMessage(senderID, message)
    if type(message) ~= "table" then
        return false
    end

    if not Network.Config then
        return false
    end

    if message.network_id ~= Network.Config.NETWORK_ID then
        return false
    end

    if message.type == "DEVICE_REGISTER" then

        return Network.registerDevice(
            senderID,
            message.information
        )

    elseif message.type == "DEVICE_HEARTBEAT" then

        if not Network.devices[senderID] then
            return false
        end

        return Network.updateHeartbeat(senderID)

    elseif message.type == "DEVICE_DISCONNECT" then

        return Network.disconnectDevice(
            senderID,
            "Device reported disconnect"
        )
    end

    return false
end

--========================================================
-- BROADCAST MAINFRAME STATUS
--========================================================

function Network.broadcastStatus()
    if not Network.Config then
        return false
    end

    local message = {
        type = "MAINFRAME_STATUS",
        network_id = Network.Config.NETWORK_ID,
        mainframe_id = os.getComputerID(),
        mainframe_name = os.getComputerLabel()
            or "EARTH_DEFENDERS_MAINFRAME",
        timestamp = os.epoch("utc")
    }

    rednet.broadcast(
        message,
        Network.Config.DISCOVERY_PROTOCOL
    )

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

    Network.broadcastStatus()

    while Network.running do

        -- Correct CC:Tweaked function capitalization.
        local event, senderID, message =
            os.pullEventTimeout(1)

        if event == "rednet_message" then

            Network.processMessage(
                senderID,
                message
            )
        end

        local currentTime = os.epoch("utc")

        if currentTime - lastCheck >=
            Network.CHECK_INTERVAL * 1000 then

            Network.checkDisconnected()
            Network.broadcastStatus()

            lastCheck = currentTime
        end
    end

    print("[NETWORK] Network service stopped")

    return true
end

--========================================================
-- STOP NETWORK
--========================================================

function Network.stop()
    Network.running = false
    return true
end

--========================================================
-- INFORMATION
--========================================================

function Network.getHeartbeatTimeout()
    return Network.HEARTBEAT_TIMEOUT
end

function Network.getStatus()
    return {
        initialized = Network.initialized,
        running = Network.running,
        devices = Network.devices,
        services = Network.services
    }
end

--========================================================
-- RETURN MODULE
--========================================================

return Network

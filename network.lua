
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
    configuration = false,
    modem = false,
    rednet = false
}

--========================================================
-- LOAD CONFIGURATION
--========================================================

function Network.loadConfiguration()

    local ok, config = pcall(dofile, "network_config.lua")

    if not ok then
        return false, tostring(config)
    end

    if type(config) ~= "table" then
        return false, "Invalid network configuration"
    end

    if type(config.openWiredNetwork) ~= "function" then
        return false, "openWiredNetwork function missing"
    end

    Network.Config = config
    Network.services.configuration = true

    return true
end

--========================================================
-- OPEN WIRED NETWORK
--========================================================

function Network.openNetwork()

    local ok, result = pcall(
        Network.Config.openWiredNetwork
    )

    if not ok then
        return false, tostring(result)
    end

    if result == false then
        return false, "Wired network failed to open"
    end

    if not rednet.isOpen() then
        return false, "Rednet is not open"
    end

    Network.services.modem = true
    Network.services.rednet = true

    print("[NETWORK] Wired network initialized")

    return true
end

--========================================================
-- INITIALIZE
--========================================================

function Network.initialize()

    if Network.initialized then
        return true
    end

    local success, message =
        Network.loadConfiguration()

    if not success then
        return false, message
    end

    success, message =
        Network.openNetwork()

    if not success then
        return false, message
    end

    Network.initialized = true

    print("[NETWORK] Network initialized")

    return true
end

--========================================================
-- DEVICE REGISTRATION
--========================================================

function Network.registerDevice(computerID, information)

    if type(computerID) ~= "number" then
        return false, "Invalid computer ID"
    end

    information = information or {}

    Network.devices[computerID] = {
        computer_id = computerID,

        sender_name =
            information.sender_name or "UNKNOWN",

        device_type =
            information.device_type or "UNKNOWN",

        connection_status = "CONNECTED",

        last_communication = os.epoch("utc")
    }

    print("[NETWORK] Registered device: " .. computerID)

    return true
end

--========================================================
-- GET DEVICES
--========================================================

function Network.getDevices()
    return Network.devices
end

--========================================================
-- GET DEVICE
--========================================================

function Network.getDevice(computerID)
    return Network.devices[computerID]
end

--========================================================
-- HEARTBEAT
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
-- DISCONNECT DEVICE
--========================================================

function Network.disconnectDevice(computerID, reason)

    local device = Network.devices[computerID]

    if not device then
        return false
    end

    if device.connection_status == "DISCONNECTED" then
        return true
    end

    device.connection_status = "DISCONNECTED"

    device.disconnect_reason =
        reason or "Connection timeout"

    device.disconnected_at = os.epoch("utc")

    print(
        "[NETWORK] Device disconnected: "
        .. tostring(computerID)
    )

    if Security and Security.getSession
        and Security.logout then

        local ok, session = pcall(
            Security.getSession,
            computerID
        )

        if ok and session then
            pcall(Security.logout, computerID)
        end
    end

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

    if message.network_id ~= Network.Config.NETWORK_ID then
        return false
    end

    if message.type == "DEVICE_REGISTER" then

        return Network.registerDevice(
            senderID,
            message.information
        )

    elseif message.type == "DEVICE_HEARTBEAT" then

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

    if not Network.initialized then
        return false
    end

    local message = {
        type = "MAINFRAME_STATUS",

        network_id = Network.Config.NETWORK_ID,

        mainframe_id = os.getComputerID(),

        mainframe_name =
            os.getComputerLabel()
            or "EARTH_DEFENDERS_MAINFRAME",

        timestamp = os.epoch("utc")
    }

    local protocol =
        Network.Config.DISCOVERY_PROTOCOL

    if protocol then
        rednet.broadcast(message, protocol)
    else
        rednet.broadcast(message)
    end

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

    local timer = os.startTimer(1)

    while Network.running do

        local event, parameter1, parameter2 =
            os.pullEvent()

        if event == "rednet_message" then

            Network.processMessage(
                parameter1,
                parameter2
            )

        elseif event == "timer" and parameter1 == timer then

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

--========================================================
-- STOP
--========================================================

function Network.stop()
    Network.running = false
    return true
end

--========================================================
-- HEARTBEAT TIMEOUT
--========================================================

function Network.getHeartbeatTimeout()
    return Network.HEARTBEAT_TIMEOUT
end

--========================================================
-- NETWORK STATUS
--========================================================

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

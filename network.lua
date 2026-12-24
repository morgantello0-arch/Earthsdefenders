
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

Network.DISCOVERY_PROTOCOL = "EDCN_DISCOVERY_V1"
Network.MAIN_PROTOCOL = "EDCN_MAIN_V1"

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
-- OPEN NETWORK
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
-- REGISTER DEVICE
--========================================================

function Network.registerDevice(computerID, information)

    if type(computerID) ~= "number" then
        return false, "Invalid computer ID"
    end

    information = information or {}

    local existing = Network.devices[computerID]

    Network.devices[computerID] = {
        computer_id = computerID,

        sender_name =
            information.sender_name
            or (existing and existing.sender_name)
            or "UNKNOWN",

        device_type =
            information.device_type
            or (existing and existing.device_type)
            or "UNKNOWN",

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

Network.getdevices = Network.getDevices

--========================================================
-- GET DEVICE
--========================================================

function Network.getDevice(computerID)
    return Network.devices[computerID]
end

--========================================================
-- UPDATE HEARTBEAT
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

    if Security and Security.getSession and Security.logout then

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
-- PROCESS MESSAGE
--========================================================

function Network.processMessage(senderID, message, protocol)

    if type(message) ~= "table" then
        return false
    end

    -- Discovery request
    if message.type == "DISCOVER_MAINFRAME" then

        rednet.send(senderID, {
            type = "MAINFRAME_DISCOVERY_RESPONSE",
            network_id = Network.Config.NETWORK_ID,
            mainframe_name = "EARTH_DEFENDERS_MAINFRAME",
            mainframe_id = os.getComputerID()
        }, Network.DISCOVERY_PROTOCOL)

        return true
    end

    -- Validate network ID
    if message.network_id ~= Network.Config.NETWORK_ID then
        return false
    end

    -- Device registration
    if message.type == "DEVICE_REGISTER" then

        return Network.registerDevice(senderID, {
            sender_name = message.sender_name,
            device_type = message.device_type
        })

    -- Heartbeat
    elseif message.type == "DEVICE_HEARTBEAT" then

        local updated = Network.updateHeartbeat(senderID)

        if not updated then
            return Network.registerDevice(senderID, {
                sender_name = message.sender_name,
                device_type = message.device_type
            })
        end

        return true

    -- Device disconnect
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

    rednet.broadcast(
        message,
        Network.DISCOVERY_PROTOCOL
    )

    return true
end

--========================================================
-- START NETWORK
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

        local event, parameter1, parameter2, parameter3 =
            os.pullEvent()

        if event == "rednet_message" then

            Network.processMessage(
                parameter1,
                parameter2,
                parameter3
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
-- STOP NETWORK
--========================================================

function Network.stop()

    Network.running = false

    return true
end

--========================================================
-- GET HEARTBEAT TIMEOUT
--========================================================

function Network.getHeartbeatTimeout()

    return Network.HEARTBEAT_TIMEOUT
end

--========================================================
-- GET NETWORK STATUS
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

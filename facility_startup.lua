
--========================================================
-- EARTH DEFENDERS
-- File: facility_startup.lua
-- Automatic Facility Network Registration
--========================================================

local DEVICE_NAME = os.getComputerLabel()
    or ("FACILITY_" .. os.getComputerID())

local DEVICE_TYPE = "FACILITY"

local DISCOVERY_PROTOCOL = "EDCN_DISCOVERY_V1"
local MAIN_PROTOCOL = "EDCN_MAIN_V1"

local running = true
local networkID = nil

--========================================================
-- OPEN NETWORK
--========================================================

local Config = dofile("network_config.lua")

local success, message = pcall(Config.openWiredNetwork)

if not success then
    error("NETWORK ERROR: " .. tostring(message))
end

if not rednet.isOpen() then
    error("NETWORK ERROR: No modem connection")
end

print("[FACILITY] Network modem connected")

--========================================================
-- DISCOVER MAINFRAME
--========================================================

local function discoverMainframe()

    while running do

        print("[FACILITY] Searching for mainframe...")

        rednet.broadcast({
            type = "DISCOVER_MAINFRAME",
            computer_id = os.getComputerID(),
            sender_name = DEVICE_NAME,
            device_type = DEVICE_TYPE
        }, DISCOVERY_PROTOCOL)

        local senderID, response = rednet.receive(
            DISCOVERY_PROTOCOL,
            5
        )

        if senderID and type(response) == "table" then

            if response.type == "MAINFRAME_DISCOVERY_RESPONSE"
                and response.network_id then

                networkID = response.network_id

                print("[FACILITY] Mainframe discovered")
                print("[FACILITY] Mainframe ID: " .. senderID)

                return true
            end
        end

        sleep(2)
    end

    return false
end

--========================================================
-- REGISTER FACILITY
--========================================================

local function registerFacility()

    if not networkID then
        return false
    end

    rednet.send(
        os.getComputerID(),
        {},
        MAIN_PROTOCOL
    )

    -- Send registration to the discovered mainframe.
    local mainframeID = nil

    rednet.broadcast({
        type = "DEVICE_REGISTER",
        network_id = networkID,
        sender_name = DEVICE_NAME,
        device_type = DEVICE_TYPE
    }, MAIN_PROTOCOL)

    return true
end

--========================================================
-- HEARTBEAT
--========================================================

local function sendHeartbeat()

    while running do

        rednet.broadcast({
            type = "DEVICE_HEARTBEAT",
            network_id = networkID,
            sender_name = DEVICE_NAME,
            device_type = DEVICE_TYPE
        }, MAIN_PROTOCOL)

        sleep(20)
    end
end

--========================================================
-- STARTUP
--========================================================

if discoverMainframe() then

    print("[FACILITY] Registering with Earth Defenders...")

    registerFacility()

    print("[FACILITY] Registration message sent")

    sendHeartbeat()

else

    print("[FACILITY] Mainframe discovery failed")
end

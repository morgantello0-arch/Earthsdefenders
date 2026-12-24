
--========================================================
-- EARTH DEFENDERS
-- File: facility_startup.lua
-- Automatic Facility Registration
--========================================================

local DEVICE_NAME = os.getComputerLabel()
    or ("FACILITY_" .. os.getComputerID())

local DEVICE_TYPE = "FACILITY"

local DISCOVERY_PROTOCOL = "EDCN_DISCOVERY_V1"
local MAIN_PROTOCOL = "EDCN_MAIN_V1"

local Config = dofile("network_config.lua")

local mainframeID = nil
local networkID = nil
local running = true

--========================================================
-- OPEN NETWORK
--========================================================

local ok, result = pcall(Config.openWiredNetwork)

if not ok or result == false then
    error("Could not open network: " .. tostring(result))
end

if not rednet.isOpen() then
    error("No modem connection available")
end

print("[FACILITY] Network connected")

--========================================================
-- DISCOVER MAINFRAME
--========================================================

local function discoverMainframe()

    while running do

        print("[FACILITY] Searching for mainframe...")

        rednet.broadcast({
            type = "DISCOVER_MAINFRAME",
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

                mainframeID = senderID
                networkID = response.network_id

                print("[FACILITY] Mainframe found")
                print("[FACILITY] ID: " .. tostring(mainframeID))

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

    if not mainframeID or not networkID then
        return false
    end

    local sent = rednet.send(mainframeID, {
        type = "DEVICE_REGISTER",
        network_id = networkID,
        sender_name = DEVICE_NAME,
        device_type = DEVICE_TYPE
    }, MAIN_PROTOCOL)

    if sent then
        print("[FACILITY] Registration message sent")
    else
        print("[FACILITY] Registration message failed")
    end

    return sent
end

--========================================================
-- HEARTBEAT
--========================================================

local function sendHeartbeat()

    while running do

        rednet.send(mainframeID, {
            type = "DEVICE_HEARTBEAT",
            network_id = networkID,
            sender_name = DEVICE_NAME,
            device_type = DEVICE_TYPE
        }, MAIN_PROTOCOL)

        sleep(20)
    end
end

--========================================================
-- START
--========================================================

if discoverMainframe() then

    if registerFacility() then

        print("[FACILITY] Successfully registered")

        sendHeartbeat()

    else

        print("[FACILITY] Registration failed")

    end

else

    print("[FACILITY] Mainframe not found")

end

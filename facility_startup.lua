
--========================================================
-- POWER RANGERS: EARTH DEFENDERS
-- File: facility_startup.lua
-- Facility Network Controller
--========================================================

local Config = dofile("network_config.lua")

local DISCOVERY_PROTOCOL = Config.DISCOVERY_PROTOCOL
    or "EDCN_DISCOVERY_V1"

local MAIN_PROTOCOL = Config.MAIN_PROTOCOL
    or "EDCN_MAIN_V1"

local NETWORK_ID = Config.NETWORK_ID

local mainframeID = nil
local computerID = os.getComputerID()

local computerLabel = os.getComputerLabel()

if not computerLabel or computerLabel == "" then
    computerLabel = "FACILITY_" .. computerID
end

local function log(message)
    print("[FACILITY] " .. tostring(message))
end

--========================================================
-- OPEN NETWORK
--========================================================

term.clear()
term.setCursorPos(1, 1)

log("EARTH DEFENDERS FACILITY")
log("Opening network...")

local success, result = pcall(Config.openWiredNetwork)

if not success or result == false then
    error("Could not open wired network: " .. tostring(result))
end

if not rednet.isOpen() then
    error("No modem available.")
end

log("Network opened.")
log("Computer ID: " .. computerID)
log("Network ID: " .. NETWORK_ID)

--========================================================
-- DISCOVER MAINFRAME
--========================================================

local function discoverMainframe()

    for attempt = 1, 10 do

        log("Searching for mainframe...")
        log("Attempt " .. attempt .. " of 10")

        rednet.broadcast({
            type = "DISCOVER_MAINFRAME",
            network_id = NETWORK_ID
        }, DISCOVERY_PROTOCOL)

        local senderID, message =
            rednet.receive(DISCOVERY_PROTOCOL, 5)

        if senderID and type(message) == "table" then

            if message.type == "MAINFRAME_DISCOVERY_RESPONSE"
            and message.network_id == NETWORK_ID then

                mainframeID = senderID

                log("Mainframe discovered!")
                log("Mainframe ID: " .. mainframeID)

                return true
            end
        end

        log("No valid response received.")
    end

    return false
end

if not discoverMainframe() then
    error("Mainframe discovery failed.")
end

--========================================================
-- REGISTER FACILITY
--========================================================

log("Registering facility...")

local sent = rednet.send(mainframeID, {
    type = "DEVICE_REGISTER",
    network_id = NETWORK_ID,
    computer_id = computerID,
    sender_name = computerLabel,
    device_type = "FACILITY"
}, MAIN_PROTOCOL)

if not sent then
    error("Facility registration message could not be sent.")
end

log("Registration message sent.")

--========================================================
-- HEARTBEAT LOOP
--========================================================

log("Facility network active.")
log("Sending heartbeat every 20 seconds.")

while true do

    local success, sent = pcall(
        rednet.send,
        mainframeID,
        {
            type = "DEVICE_HEARTBEAT",
            network_id = NETWORK_ID,
            computer_id = computerID,
            sender_name = computerLabel,
            device_type = "FACILITY"
        },
        MAIN_PROTOCOL
    )

    if success and sent then
        log("Heartbeat sent.")
    else
        log("Heartbeat failed. Reconnecting...")
    end

    sleep(20)
end
